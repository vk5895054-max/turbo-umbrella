import '../../core/api/api_client.dart';
import '../../core/utils/app_logger.dart';

List<Map<String, dynamic>> _chatList(dynamic payload) {
  dynamic raw = payload;
  if (raw is Map) {
    final d = raw['data'];
    if (d is List) {
      raw = d;
    } else if (d is Map) {
      raw = d['items'] ?? d['messages'] ?? d['conversations'] ?? d['data'];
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

Map<String, dynamic>? _chatMap(dynamic payload) {
  if (payload is Map) {
    final d = payload['data'];
    if (d is Map) return Map<String, dynamic>.from(d);
    return Map<String, dynamic>.from(payload);
  }
  return null;
}

/// Chat API calls mixed into [WorkerRepository].
///
/// Place at: lib/features/repositories/worker_chat_repository.dart
///
/// NOTE: endpoint paths are best guesses. Adjust them to your backend, and
/// add any other chat methods your screens/controllers call.
mixin WorkerChatRepositoryMixin {
  ApiClient get client;
  Future<String?> getCurrentUserId();

  static const _chatTag = 'CHAT_REPO';

  /// GET /chat/conversations
  Future<List<Map<String, dynamic>>> fetchConversations() async {
    try {
      final r = await client.dio.get('/chat/conversations');
      final list = _chatList(r.data);
      AppLog.d(_chatTag, 'fetchConversations count=${list.length}');
      return list;
    } catch (e) {
      AppLog.e(_chatTag, 'fetchConversations failed: $e');
      return [];
    }
  }

  /// POST /chat/conversations  (creates or returns an existing conversation)
  Future<Map<String, dynamic>?> startConversation({
    required String userId,
    String? applicationId,
  }) async {
    try {
      final r = await client.dio.post(
        '/chat/conversations',
        data: {
          'userId': userId,
          // ignore: use_null_aware_elements
          if (applicationId != null) 'applicationId': applicationId,
        },
      );
      return _chatMap(r.data);
    } catch (e) {
      AppLog.e(_chatTag, 'startConversation failed: $e');
      return null;
    }
  }

  /// GET /chat/conversations/:id/messages
  Future<List<Map<String, dynamic>>> fetchMessages(
    String conversationId, {
    int? limit,
    String? before,
  }) async {
    try {
      final r = await client.dio.get(
        '/chat/conversations/$conversationId/messages',
        queryParameters: {
          // ignore: use_null_aware_elements
          if (limit != null) 'limit': limit,
          // ignore: use_null_aware_elements
          if (before != null) 'before': before,
        },
      );
      final list = _chatList(r.data);
      AppLog.d(_chatTag, 'fetchMessages conv=$conversationId count=${list.length}');
      return list;
    } catch (e) {
      AppLog.e(_chatTag, 'fetchMessages failed: $e');
      return [];
    }
  }

  /// POST /chat/conversations/:id/messages
  Future<Map<String, dynamic>?> sendMessage(
    String conversationId,
    String text,
  ) async {
    try {
      AppLog.d(_chatTag, 'sendMessage conv=$conversationId len=${text.length}');
      final r = await client.dio.post(
        '/chat/conversations/$conversationId/messages',
        data: {'text': text},
      );
      return _chatMap(r.data);
    } catch (e) {
      AppLog.e(_chatTag, 'sendMessage failed: $e');
      rethrow;
    }
  }

  /// POST /chat/conversations/:id/read
  Future<void> markConversationRead(String conversationId) async {
    try {
      await client.dio.post('/chat/conversations/$conversationId/read');
    } catch (e) {
      AppLog.e(_chatTag, 'markConversationRead failed: $e');
    }
  }
}