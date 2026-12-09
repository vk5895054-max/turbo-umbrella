import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../core/api/api_client.dart';

class CompanyRepository {
  CompanyRepository({ApiClient? client}) : _client = client ?? ApiClient.instance;
  final ApiClient _client;
  static const _storage = FlutterSecureStorage();

  Map<String, dynamic> _unwrapMap(dynamic data) {
    final raw = Map<String, dynamic>.from(data is Map ? data : {});
    if (raw['data'] is Map) {
      final inner = Map<String, dynamic>.from(raw['data'] as Map);
      return {...raw, ...inner};
    }
    return raw;
  }

  List<Map<String, dynamic>> _unwrapList(dynamic data) {
    dynamic list = data;
    if (data is Map) {
      list = data['data'] ?? data['items'] ?? data['results'] ?? [];
      if (list is Map && list['data'] is List) {
        list = list['data'];
      }
    }
    if (list is List) {
      return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return [];
  }

  // ===================== AUTH: SIGNUP (PHONE + OTP -> PASSWORD -> DETAILS) =====================

  Future<Map<String, dynamic>> sendCompanySignupOtp({
    required String name,
    required String phone,
  }) async {
    final r = await _client.dio.post('/auth/signup/company/send-otp', data: {
      'name': name,
      'phone': phone,
      'requirePassword': true,
      'role': 'company',
    });
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> verifyCompanySignupOtp({
    required String phone,
    required String otp,
  }) async {
    final r = await _client.dio.post('/auth/signup/company/verify-otp', data: {
      'phone': phone,
      'otp': otp,
    });
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> setCompanySignupPassword({
    required String signupToken,
    required String password,
    required String confirmPassword,
  }) async {
    final r = await _client.dio.post('/auth/signup/company/set-password', data: {
      'signupToken': signupToken,
      'password': password,
      'confirmPassword': confirmPassword,
    });
    return _unwrapMap(r.data);
  }

  // ===================== AUTH: LOGIN (PHONE + OTP) =====================

  Future<Map<String, dynamic>> sendCompanyLoginOtp({
    required String phone,
  }) async {
    final r = await _client.dio.post('/auth/login/company/send-otp', data: {
      'phone': phone,
    });
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> verifyCompanyLoginOtp({
    required String phone,
    required String otp,
  }) async {
    final r = await _client.dio.post('/auth/login/company/verify-otp', data: {
      'phone': phone,
      'otp': otp,
    });
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> resendCompanyOtp({
    required String phone,
    String purpose = 'login',
  }) async {
    final r = await _client.dio.post('/auth/company/resend-otp', data: {
      'phone': phone,
      'purpose': purpose,
    });
    return _unwrapMap(r.data);
  }

  Future<void> logout() async {
    try {
      await _client.dio.post('/auth/logout', data: {});
    } catch (_) {}
  }

  Future<void> persistSession({
    required String accessToken,
    String? refreshToken,
    Map<String, dynamic>? user,
    String? phone,
    String? companyName,
    bool profileComplete = false,
  }) async {
    ApiClient.setAuthToken(accessToken);
    await _storage.write(key: 'accessToken', value: accessToken);
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await _storage.write(key: 'refreshToken', value: refreshToken);
    }
    await _storage.write(key: 'role', value: 'company');
    if (phone != null && phone.isNotEmpty) {
      await _storage.write(key: 'phone', value: phone);
    }
    if (user != null && user['id'] != null) {
      await _storage.write(key: 'userId', value: user['id'].toString());
    }
    if (companyName != null && companyName.isNotEmpty) {
      await _storage.write(key: 'companyName', value: companyName);
    }
    await _storage.write(
      key: 'profileCompleted',
      value: profileComplete ? 'true' : 'false',
    );
  }

  // ===================== COMPANY PROFILE =====================

  Future<List<Map<String, dynamic>>> getMyProfiles() async {
    final r = await _client.dio.get('/companies/my-profiles');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> createCompanyProfile(Map<String, dynamic> body) async {
    final r = await _client.dio.post('/companies', data: body);
    await _storage.write(key: 'profileCompleted', value: 'true');
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateCompanyProfile(
    String id,
    Map<String, dynamic> body,
  ) async {
    final r = await _client.dio.patch('/companies/$id', data: body);
    await _storage.write(key: 'profileCompleted', value: 'true');
    return _unwrapMap(r.data);
  }

  // ===================== TENDERS (COMPANY POST-ONLY WORK PACKAGES) =====================

  Future<List<Map<String, dynamic>>> getMyTenders({String? status}) async {
    final r = await _client.dio.get(
      '/tenders/mine',
      queryParameters: {
        'limit': 50,
        if (status != null && status.isNotEmpty && status != 'all') 'status': status,
      },
    );
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> createTender(Map<String, dynamic> body) async {
    final r = await _client.dio.post('/tenders', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateTender(
    String id,
    Map<String, dynamic> body,
  ) async {
    final r = await _client.dio.patch('/tenders/$id', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> closeTender(String id) async {
    final r = await _client.dio.post('/tenders/$id/close');
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> cancelTender(String id) async {
    final r = await _client.dio.post('/tenders/$id/cancel');
    return _unwrapMap(r.data);
  }

  // ===================== TENDER BIDS / SUBCONTRACTOR APPLICATIONS =====================

  Future<List<Map<String, dynamic>>> getTenderApplications(
    String tenderId, {
    String? status,
  }) async {
    final r = await _client.dio.get(
      '/tenders/$tenderId/applications',
      queryParameters: {
        if (status != null && status.isNotEmpty && status != 'all') 'status': status,
      },
    );
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> updateTenderApplicationStatus({
    required String applicationId,
    required String status, // shortlisted | rejected
    String? reviewRemarks,
  }) async {
    final r = await _client.dio.patch(
      '/tenders/applications/$applicationId/status',
      data: {
        'status': status,
        if (reviewRemarks != null && reviewRemarks.trim().isNotEmpty)
          'reviewRemarks': reviewRemarks.trim(),
      },
    );
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> awardTender({
    required String tenderId,
    required String applicationId,
  }) async {
    final r = await _client.dio.post(
      '/tenders/$tenderId/award',
      data: {'applicationId': applicationId},
    );
    return _unwrapMap(r.data);
  }

  // ===================== HOME COMMUNITY FEED POSTS =====================

  Future<List<Map<String, dynamic>>> getFeedPosts({int page = 1, int limit = 30}) async {
    final r = await _client.dio.get(
      '/posts',
      queryParameters: {'page': page, 'limit': limit},
    );
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> createFeedPost(Map<String, dynamic> body) async {
    final r = await _client.dio.post('/posts', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateFeedPost(String id, Map<String, dynamic> body) async {
    final r = await _client.dio.patch('/posts/$id', data: body);
    return _unwrapMap(r.data);
  }

  Future<void> deleteFeedPost(String id) async {
    await _client.dio.delete('/posts/$id');
  }

  Future<Map<String, dynamic>> togglePostLike(String id) async {
    final r = await _client.dio.post('/posts/$id/like');
    return _unwrapMap(r.data);
  }

  Future<List<Map<String, dynamic>>> getPostComments(String postId) async {
    final r = await _client.dio.get('/posts/$postId/comments');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> addPostComment(String postId, String text) async {
    final r = await _client.dio.post('/posts/$postId/comments', data: {'text': text});
    return _unwrapMap(r.data);
  }

  // ===================== CHAT / CONVERSATIONS =====================

  Future<List<Map<String, dynamic>>> getConversations() async {
    final r = await _client.dio.get('/conversations');
    return _unwrapList(r.data);
  }

  Future<List<Map<String, dynamic>>> getMessages(String conversationId) async {
    final r = await _client.dio.get('/conversations/$conversationId/messages');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> sendMessage(String conversationId, String text) async {
    final r = await _client.dio.post(
      '/conversations/$conversationId/messages',
      data: {'text': text},
    );
    return _unwrapMap(r.data);
  }

  Future<void> markConversationRead(String conversationId) async {
    try {
      await _client.dio.patch('/conversations/$conversationId/read');
    } catch (_) {}
  }
}
