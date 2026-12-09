import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/api_error_parser.dart';
import '../../data/repositories/company_repository.dart';

class ChatController extends GetxController {
  final CompanyRepository _repo = CompanyRepository();
  static const _storage = FlutterSecureStorage();

  final loading = true.obs;
  final conversations = <Map<String, dynamic>>[].obs;
  final filterIndex = 0.obs; // 0: All, 1: Unread
  final currentUserId = RxnString();

  final messagesLoading = false.obs;
  final sending = false.obs;
  final messages = <Map<String, dynamic>>[].obs;
  final messageCtrl = TextEditingController();

  @override
  void onInit() {
    super.onInit();
    _initAndLoad();
  }

  @override
  void onClose() {
    messageCtrl.dispose();
    super.onClose();
  }

  Future<void> _initAndLoad() async {
    currentUserId.value = await _storage.read(key: 'userId');
    await loadConversations();
  }

  Future<void> loadConversations() async {
    loading.value = true;
    try {
      final list = await _repo.getConversations();
      conversations.assignAll(list);
    } catch (_) {
      conversations.clear();
    } finally {
      loading.value = false;
    }
  }

  List<Map<String, dynamic>> get filteredConversations {
    if (filterIndex.value == 1) {
      return conversations
          .where((c) => ((c['unreadCount'] as num?)?.toInt() ?? 0) > 0)
          .toList();
    }
    return conversations;
  }

  int get totalUnread => conversations.fold<int>(
        0,
        (s, c) => s + ((c['unreadCount'] as num?)?.toInt() ?? 0),
      );

  Future<void> openConversation(String conversationId) async {
    messagesLoading.value = true;
    messages.clear();
    try {
      final msgs = await _repo.getMessages(conversationId);
      messages.assignAll(msgs);
      await _repo.markConversationRead(conversationId);
      loadConversations();
    } catch (e) {
      Get.snackbar(
        'Error',
        ApiErrorParser.extractMessage(e, fallback: 'Unable to load messages.'),
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      messagesLoading.value = false;
    }
  }

  Future<void> sendMessage(String conversationId) async {
    final text = messageCtrl.text.trim();
    if (text.isEmpty || sending.value) return;
    sending.value = true;
    try {
      await _repo.sendMessage(conversationId, text);
      messageCtrl.clear();
      final msgs = await _repo.getMessages(conversationId);
      messages.assignAll(msgs);
      loadConversations();
    } catch (e) {
      Get.snackbar(
        'Error',
        ApiErrorParser.extractMessage(e, fallback: 'Failed to send message.'),
        backgroundColor: AppColors.error,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      sending.value = false;
    }
  }
}
