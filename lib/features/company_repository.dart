import 'package:dio/dio.dart';

import '../../core/api/api_client.dart';
import '../../core/utils/app_logger.dart';

/// Company / subcontractor side API calls.
///
/// Place at: lib/features/repositories/company_repository.dart
///
/// NOTE: endpoint paths below are best guesses. Adjust them to match your
/// backend routes if they differ.
class CompanyRepository {
  CompanyRepository({ApiClient? client}) : _client = client ?? ApiClient.instance;

  final ApiClient _client;
  static const _tag = 'COMPANY_REPO';

  Map<String, dynamic> _asMap(dynamic payload) {
    if (payload is Map) {
      final d = payload['data'];
      if (d is Map) return Map<String, dynamic>.from(d);
      return Map<String, dynamic>.from(payload);
    }
    return <String, dynamic>{};
  }

  List<Map<String, dynamic>> _asList(dynamic payload) {
    dynamic raw = payload;
    if (raw is Map) {
      final d = raw['data'];
      if (d is List) {
        raw = d;
      } else if (d is Map) {
        raw = d['items'] ?? d['data'] ?? d['applications'];
      } else {
        raw = raw['items'];
      }
    }
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return [];
  }

  /// GET /jobs/:jobId/applications
  Future<List<Map<String, dynamic>>> fetchApplicationsForJob(String jobId) async {
    try {
      final r = await _client.dio.get('/jobs/$jobId/applications');
      final list = _asList(r.data);
      AppLog.d(_tag, 'fetchApplicationsForJob jobId=$jobId count=${list.length}');
      return list;
    } catch (e) {
      AppLog.e(_tag, 'fetchApplicationsForJob failed: $e');
      return [];
    }
  }

  /// PATCH /applications/:id/status
  Future<void> updateApplicationStatus(
    String applicationId,
    String status, {
    String? remarks,
  }) async {
    AppLog.d(_tag, 'updateApplicationStatus id=$applicationId status=$status');
    await _client.dio.patch(
      '/applications/$applicationId/status',
      data: {
        'status': status,
        if (remarks != null && remarks.isNotEmpty) 'remarks': remarks,
      },
    );
  }

  /// DELETE /applications/:id  (removes the candidate and notifies them).
  /// Always returns a non-empty map so callers can tell success from cancel.
  Future<Map<String, dynamic>> removeApplication(
    String applicationId, {
    String? reason,
  }) async {
    AppLog.d(_tag, 'removeApplication id=$applicationId reasonLen=${reason?.length ?? 0}');
    try {
      final r = await _client.dio.delete(
        '/applications/$applicationId',
        data: {
          if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
        },
      );
      final m = _asMap(r.data);
      return m.isEmpty ? {'success': true, 'removed': 1} : m;
    } on DioException catch (e) {
      AppLog.e(_tag, 'removeApplication failed: ${e.response?.statusCode} ${e.message}');
      rethrow;
    }
  }

  /// POST /applications/bulk-remove
  Future<Map<String, dynamic>> bulkRemoveApplications(
    List<String> applicationIds, {
    String? reason,
  }) async {
    AppLog.d(_tag, 'bulkRemoveApplications count=${applicationIds.length} reasonLen=${reason?.length ?? 0}');
    try {
      final r = await _client.dio.post(
        '/applications/bulk-remove',
        data: {
          'applicationIds': applicationIds,
          if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
        },
      );
      final m = _asMap(r.data);
      return m.isEmpty
          ? {'success': true, 'removed': applicationIds.length}
          : m;
    } on DioException catch (e) {
      AppLog.e(_tag, 'bulkRemoveApplications failed: ${e.response?.statusCode} ${e.message}');
      rethrow;
    }
  }
}
