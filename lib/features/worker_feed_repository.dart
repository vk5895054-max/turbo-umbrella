import '../../core/api/api_client.dart';
import '../../core/utils/app_logger.dart';

List<Map<String, dynamic>> _feedList(dynamic payload) {
  dynamic raw = payload;
  if (raw is Map) {
    final d = raw['data'];
    if (d is List) {
      raw = d;
    } else if (d is Map) {
      raw = d['items'] ?? d['posts'] ?? d['comments'] ?? d['data'];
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

Map<String, dynamic>? _feedMap(dynamic payload) {
  if (payload is Map) {
    final d = payload['data'];
    if (d is Map) return Map<String, dynamic>.from(d);
    return Map<String, dynamic>.from(payload);
  }
  return null;
}

/// Community feed API calls mixed into [WorkerRepository].
///
/// Place at: lib/features/repositories/worker_feed_repository.dart
///
/// NOTE: endpoint paths are best guesses. Adjust them to your backend, and
/// add any other feed methods your screens/controllers call.
mixin WorkerFeedRepositoryMixin {
  ApiClient get client;
  Future<String?> getCurrentUserId();

  static const _feedTag = 'FEED_REPO';

  /// GET /feed
  Future<List<Map<String, dynamic>>> fetchFeed({int page = 1, int limit = 20}) async {
    try {
      final r = await client.dio.get(
        '/feed',
        queryParameters: {'page': page, 'limit': limit},
      );
      final list = _feedList(r.data);
      AppLog.d(_feedTag, 'fetchFeed page=$page count=${list.length}');
      return list;
    } catch (e) {
      AppLog.e(_feedTag, 'fetchFeed failed: $e');
      return [];
    }
  }

  /// POST /feed
  Future<Map<String, dynamic>?> createPost({
    required String content,
    List<String>? imageUrls,
  }) async {
    try {
      AppLog.d(_feedTag, 'createPost len=${content.length} images=${imageUrls?.length ?? 0}');
      final r = await client.dio.post(
        '/feed',
        data: {
          'content': content,
          if (imageUrls != null && imageUrls.isNotEmpty) 'images': imageUrls,
        },
      );
      return _feedMap(r.data);
    } catch (e) {
      AppLog.e(_feedTag, 'createPost failed: $e');
      rethrow;
    }
  }

  /// POST /feed/:id/like  (toggles like)
  Future<void> toggleLikePost(String postId) async {
    try {
      await client.dio.post('/feed/$postId/like');
    } catch (e) {
      AppLog.e(_feedTag, 'toggleLikePost failed: $e');
      rethrow;
    }
  }

  /// GET /feed/:id/comments
  Future<List<Map<String, dynamic>>> fetchComments(String postId) async {
    try {
      final r = await client.dio.get('/feed/$postId/comments');
      return _feedList(r.data);
    } catch (e) {
      AppLog.e(_feedTag, 'fetchComments failed: $e');
      return [];
    }
  }

  /// POST /feed/:id/comments
  Future<Map<String, dynamic>?> addComment(String postId, String text) async {
    try {
      final r = await client.dio.post(
        '/feed/$postId/comments',
        data: {'text': text},
      );
      return _feedMap(r.data);
    } catch (e) {
      AppLog.e(_feedTag, 'addComment failed: $e');
      rethrow;
    }
  }

  /// DELETE /feed/:id
  Future<bool> deletePost(String postId) async {
    try {
      await client.dio.delete('/feed/$postId');
      return true;
    } catch (e) {
      AppLog.e(_feedTag, 'deletePost failed: $e');
      return false;
    }
  }
}
