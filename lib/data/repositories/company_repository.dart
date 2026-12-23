import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../core/api/api_client.dart';

class CompanyRepository {
  CompanyRepository({ApiClient? client})
    : _client = client ?? ApiClient.instance;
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
    dynamic current = data;
    // The API wraps every response as { success, message, data: ... } and
    // list endpoints additionally return { items, total, page, ... }.
    // Peel those envelopes until the actual list is found.
    for (var depth = 0; depth < 3; depth++) {
      if (current is List) {
        return current
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      if (current is Map) {
        current = current['data'] ?? current['items'] ?? current['results'];
        continue;
      }
      return [];
    }
    return [];
  }

  // ===================== AUTH: SIGNUP (PHONE + OTP -> PASSWORD -> DETAILS) =====================

  Future<Map<String, dynamic>> sendCompanySignupOtp({
    required String phone,
    String? name,
  }) async {
    final r = await _client.dio.post(
      '/auth/signup/company/send-otp',
      data: {
        'phone': phone,
        'role': 'company',
        if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
      },
    );
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> verifyCompanySignupOtp({
    required String phone,
    required String otp,
  }) async {
    final r = await _client.dio.post(
      '/auth/signup/company/verify-otp',
      data: {'phone': phone, 'otp': otp},
    );
    return _unwrapMap(r.data);
  }

  // ===================== AUTH: LOGIN (PHONE + OTP) =====================

  Future<Map<String, dynamic>> sendCompanyLoginOtp({
    required String phone,
  }) async {
    final r = await _client.dio.post(
      '/auth/login/company/send-otp',
      data: {'phone': phone},
    );
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> verifyCompanyLoginOtp({
    required String phone,
    required String otp,
  }) async {
    final r = await _client.dio.post(
      '/auth/login/company/verify-otp',
      data: {'phone': phone, 'otp': otp},
    );
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> resendCompanyOtp({
    required String phone,
    String purpose = 'login',
  }) async {
    final r = await _client.dio.post(
      '/auth/company/resend-otp',
      data: {'phone': phone, 'purpose': purpose},
    );
    return _unwrapMap(r.data);
  }

  // ===================== AUTH: LOGIN (PHONE + PASSWORD, ROLE BASED) =====================

  Future<Map<String, dynamic>> companyPasswordLogin({
    required String phone,
    required String password,
    String? role,
  }) async {
    final r = await _client.dio.post(
      '/auth/login/company/password',
      data: {
        'phone': phone,
        'password': password,
        if (role != null && role.isNotEmpty) 'role': role,
      },
    );
    return _unwrapMap(r.data);
  }

  /// Lightweight public role list (role, label, resource names) used by the
  /// "Login as Role" grid. No token required.
  Future<Map<String, dynamic>> getCompanyRolesList() async {
    final r = await _client.dio.get('/auth/company/roles/list');
    return _unwrapMap(r.data);
  }

  /// Public catalog of company team roles and the resources each role can
  /// access (used by the "Login as Role" grid / team role pickers).
  Future<Map<String, dynamic>> getCompanyRoleCatalog() async {
    final r = await _client.dio.get('/auth/company/roles');
    return _unwrapMap(r.data);
  }

  // ===================== COMPANY TEAM & ROLES =====================

  /// GET /company/team — current member, team members and role catalog.
  Future<Map<String, dynamic>> getCompanyTeam() async {
    final r = await _client.dio.get('/company/team');
    return _unwrapMap(r.data);
  }

  /// GET /company/team/project-managers — every project manager of the company
  /// with the projects (whole-project) and sites they are assigned/managing.
  Future<Map<String, dynamic>> getProjectManagerAssignments() async {
    final r = await _client.dio.get('/company/team/project-managers');
    return _unwrapMap(r.data);
  }

  /// POST /company/team/invite — create a teammate login (phone + password)
  /// with an assigned role. When [password] is provided the backend creates
  /// the account and active membership immediately.
  Future<Map<String, dynamic>> inviteCompanyTeammate({
    required String fullName,
    required String phone,
    required String password,
    required String memberRole,
    String? email,
    List<String>? assignedSiteIds,
  }) async {
    final r = await _client.dio.post(
      '/company/team/invite',
      data: {
        'fullName': fullName,
        'phone': phone,
        'password': password,
        'memberRole': memberRole,
        if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
        if (assignedSiteIds != null && assignedSiteIds.isNotEmpty)
          'assignedSiteIds': assignedSiteIds,
      },
    );
    return _unwrapMap(r.data);
  }

  /// PATCH /company/team/:memberId — update role / status / site assignment.
  Future<Map<String, dynamic>> updateCompanyTeamMember(
    String memberId, {
    String? memberRole,
    String? status,
    List<String>? assignedSiteIds,
  }) async {
    final r = await _client.dio.patch(
      '/company/team/$memberId',
      data: {
        'memberRole': ?memberRole,
        'status': ?status,
        'assignedSiteIds': ?assignedSiteIds,
      },
    );
    return _unwrapMap(r.data);
  }

  /// DELETE /company/team/:memberId — remove a teammate from the company.
  Future<Map<String, dynamic>> removeCompanyTeamMember(String memberId) async {
    final r = await _client.dio.delete('/company/team/$memberId');
    return _unwrapMap(r.data);
  }

  Future<void> logout() async {
    try {
      await _client.dio.post('/auth/logout', data: {});
    } catch (_) {}
    await _storage.delete(key: 'teamRole');
    await _storage.delete(key: 'userName');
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

    // Save teamRole for role-based tab access
    final teamRole =
        user?['teamRole']?.toString() ?? user?['memberRole']?.toString();
    if (teamRole != null && teamRole.isNotEmpty) {
      await _storage.write(key: 'teamRole', value: teamRole);
    } else {
      // Clear any previous member's role (e.g. owner signs in after a PM).
      await _storage.delete(key: 'teamRole');
    }

    // Save the signed-in member's name for the app-bar "Name + role chip".
    final memberName = (user?['fullName'] ?? user?['name'])?.toString().trim();
    if (memberName != null && memberName.isNotEmpty) {
      await _storage.write(key: 'userName', value: memberName);
    } else {
      await _storage.delete(key: 'userName');
    }
  }

  // ===================== COMPANY PROFILE =====================

  Future<List<Map<String, dynamic>>> getMyProfiles() async {
    final r = await _client.dio.get('/companies/my-profiles');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> createCompanyProfile(
    Map<String, dynamic> body,
  ) async {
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
        if (status != null && status.isNotEmpty && status != 'all')
          'status': status,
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
        if (status != null && status.isNotEmpty && status != 'all')
          'status': status,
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

  Future<List<Map<String, dynamic>>> getFeedPosts({
    int page = 1,
    int limit = 30,
  }) async {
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

  Future<Map<String, dynamic>> updateFeedPost(
    String id,
    Map<String, dynamic> body,
  ) async {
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

  Future<Map<String, dynamic>> addPostComment(
    String postId,
    String text,
  ) async {
    final r = await _client.dio.post(
      '/posts/$postId/comments',
      data: {'text': text},
    );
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

  Future<Map<String, dynamic>> sendMessage(
    String conversationId,
    String text,
  ) async {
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
