import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import '../../core/api/api_client.dart';

class HiringRepository {
  HiringRepository({ApiClient? client}) : _client = client ?? ApiClient.instance;
  final ApiClient _client;

  Map<String, dynamic> _unwrapMap(dynamic data) {
    final raw = Map<String, dynamic>.from(data is Map ? data : {});
    if (raw['data'] is Map) {
      return {...raw, ...Map<String, dynamic>.from(raw['data'] as Map)};
    }
    return raw;
  }

  List<Map<String, dynamic>> _unwrapList(dynamic data) {
    // The API wraps responses as { success, message, data: ... } and list
    // endpoints can nest another envelope, e.g. { data: { data: { items } } }.
    // Peel envelopes until the actual list is found.
    dynamic current = data;
    for (var depth = 0; depth < 4; depth++) {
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

  // ===================== JOBS CRUD =====================

  Future<List<Map<String, dynamic>>> getJobs({String? status}) async {
    final r = await _client.dio.get('/jobs', queryParameters: {
      if (status != null && status.isNotEmpty && status != 'all') 'status': status,
    });
    return _unwrapList(r.data);
  }

  Future<Map<String, int>> getJobStatusCounts() async {
    try {
      final r = await _client.dio.get('/jobs/status-counts');
      final data = _unwrapMap(r.data);
      return {
        'active': (data['active'] as num?)?.toInt() ?? 0,
        'closed': (data['closed'] as num?)?.toInt() ?? 0,
        'draft': (data['draft'] as num?)?.toInt() ?? 0,
        'total': (data['total'] as num?)?.toInt() ?? 0,
      };
    } catch (_) {
      return {'active': 0, 'closed': 0, 'draft': 0, 'total': 0};
    }
  }

  Future<Map<String, dynamic>> createJob(Map<String, dynamic> body) async {
    final r = await _client.dio.post('/jobs', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateJob(String id, Map<String, dynamic> body) async {
    final r = await _client.dio.patch('/jobs/$id', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> deleteJob(String id) async {
    final r = await _client.dio.delete('/jobs/$id');
    return _unwrapMap(r.data);
  }

  // ===================== JOB APPLICANTS CRUD =====================

  Future<List<Map<String, dynamic>>> getJobApplicants(String jobId) async {
    final r = await _client.dio.get('/jobs/$jobId/applicants');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> createJobApplicant(
    String jobId,
    Map<String, dynamic> body,
  ) async {
    final r = await _client.dio.post('/jobs/$jobId/applicants', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateJobApplicantStatus({
    required String jobId,
    required String applicantId,
    required String status,
  }) async {
    final r = await _client.dio.patch(
      '/jobs/$jobId/applicants/$applicantId/status',
      data: {'status': status},
    );
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> deleteJobApplicant(String jobId, String applicantId) async {
    final r = await _client.dio.delete('/jobs/$jobId/applicants/$applicantId');
    return _unwrapMap(r.data);
  }

  // ===================== WORK POSTS / SUBCONTRACT CRUD =====================

  Future<List<Map<String, dynamic>>> getWorkPosts() async {
    final r = await _client.dio.get('/work-posts');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> createWorkPost(Map<String, dynamic> body) async {
    final r = await _client.dio.post('/work-posts', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateWorkPost(String id, Map<String, dynamic> body) async {
    final r = await _client.dio.patch('/work-posts/$id', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> deleteWorkPost(String id) async {
    final r = await _client.dio.delete('/work-posts/$id');
    return _unwrapMap(r.data);
  }

  // ===================== WORK APPLICATIONS CRUD =====================

  Future<List<Map<String, dynamic>>> getWorkApplications({String? postId}) async {
    final r = await _client.dio.get(
      postId != null ? '/work-posts/$postId/applications' : '/work-applications',
    );
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> updateWorkApplicationStatus({
    required String applicationId,
    required String status,
  }) async {
    final r = await _client.dio.patch(
      '/work-applications/$applicationId/status',
      data: {'status': status},
    );
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> deleteWorkApplication(String applicationId) async {
    final r = await _client.dio.delete('/work-applications/$applicationId');
    return _unwrapMap(r.data);
  }

  // ===================== APPLICANT CHATS CRUD =====================

  Future<List<Map<String, dynamic>>> getApplicantChatMessages(
    String chatKey, {
    String? seedMessage,
  }) async {
    final r = await _client.dio.get(
      '/applicant-chats/$chatKey/messages',
      queryParameters: {
        if (seedMessage != null && seedMessage.isNotEmpty) 'seedMessage': seedMessage,
      },
    );
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> sendApplicantChatMessage(
    String chatKey,
    String text,
  ) async {
    final r = await _client.dio.post(
      '/applicant-chats/$chatKey/messages',
      data: {'text': text},
    );
    return _unwrapMap(r.data);
  }

  // ===================== FEED & COMPANIES =====================

  Future<List<Map<String, dynamic>>> getFeedPosts() async {
    final r = await _client.dio.get('/feed');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> createFeedPost(Map<String, dynamic> body) async {
    final r = await _client.dio.post('/posts', data: body);
    return _unwrapMap(r.data);
  }

  Future<List<Map<String, dynamic>>> getFollowingCompanies() async {
    final r = await _client.dio.get('/companies/following');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> getSuggestedCompanies() async {
    final r = await _client.dio.get('/companies/suggested');
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> toggleFollowCompany(String companyName) async {
    final r = await _client.dio.post(
      '/companies/follow',
      data: {'companyName': companyName},
    );
    return _unwrapMap(r.data);
  }

  // ===================== NOTIFICATIONS & FCM DEVICE REGISTRATION =====================

  Future<List<Map<String, dynamic>>> getNotifications() async {
    final r = await _client.dio.get('/notifications');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> markNotificationRead(String id) async {
    final r = await _client.dio.patch('/notifications/$id/read', data: {'read': true});
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> markAllNotificationsRead() async {
    final r = await _client.dio.patch('/notifications/read-all');
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> deleteNotification(String id) async {
    final r = await _client.dio.delete('/notifications/$id');
    return _unwrapMap(r.data);
  }

  Future<void> registerDeviceToken(String token) async {
    final platform = kIsWeb
        ? 'web'
        : Platform.isIOS
            ? 'ios'
            : 'android';
    await _client.dio.post('/notifications/register-device', data: {
      'token': token,
      'platform': platform,
    });
  }

  /// Fetch candidate documents/resume for review sheet
  Future<List<Map<String, dynamic>>> fetchDocumentsForUser(String userId) async {
    try {
      final r = await _client.dio.get('/users/$userId/documents');
      return _unwrapList(r.data);
    } catch (_) {
      return [];
    }
  }

  /// Calls external AI service to generate job description
  Future<String?> generateJobDescription(Map<String, String> params) async {
    try {
      final uri = Uri.parse('http://129.121.134.247:5025/generate-job').replace(queryParameters: params);
      final r = await _client.dio.getUri(uri);
      if (r.statusCode == 200 && r.data != null) {
        return r.data['description']?.toString();
      }
    } catch (_) {}
    return null;
  }
}
