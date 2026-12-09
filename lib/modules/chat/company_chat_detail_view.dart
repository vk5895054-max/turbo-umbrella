import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import 'chat_controller.dart';

class CompanyChatDetailView extends StatefulWidget {
  final String conversationId;
  final String title;
  final String? subtitle;

  const CompanyChatDetailView({
    super.key,
    required this.conversationId,
    required this.title,
    this.subtitle,
  });

  @override
  State<CompanyChatDetailView> createState() => _CompanyChatDetailViewState();
}

class _CompanyChatDetailViewState extends State<CompanyChatDetailView> {
  final _ctrl = Get.find<ChatController>();

  @override
  void initState() {
    super.initState();
    _ctrl.openConversation(widget.conversationId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (widget.subtitle != null && widget.subtitle!.isNotEmpty)
              Text(
                widget.subtitle!,
                style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: Obx(() {
              if (_ctrl.messagesLoading.value) {
                return const Center(child: CircularProgressIndicator(color: AppColors.primary));
              }
              if (_ctrl.messages.isEmpty) {
                return const Center(
                  child: Text('No messages yet. Say hello!', style: TextStyle(color: AppColors.textMuted)),
                );
              }
              final myId = _ctrl.currentUserId.value;
              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _ctrl.messages.length,
                itemBuilder: (_, i) {
                  final m = _ctrl.messages[i];
                  final senderId = (m['senderId'] ?? m['userId'] ?? '').toString();
                  final isMine = myId != null && senderId == myId;
                  final text = (m['text'] ?? m['content'] ?? m['message'] ?? '').toString();

                  return Align(
                    alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.75),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: isMine ? AppColors.primary : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: isMine ? null : Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        text,
                        style: TextStyle(
                          fontSize: 14,
                          color: isMine ? Colors.white : AppColors.dark,
                        ),
                      ),
                    ),
                  );
                },
              );
            }),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl.messageCtrl,
                      decoration: const InputDecoration(
                        hintText: 'Type a message...',
                        isDense: true,
                      ),
                      onSubmitted: (_) => _ctrl.sendMessage(widget.conversationId),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Obx(
                    () => IconButton(
                      style: IconButton.styleFrom(backgroundColor: AppColors.primary),
                      onPressed: _ctrl.sending.value
                          ? null
                          : () => _ctrl.sendMessage(widget.conversationId),
                      icon: _ctrl.sending.value
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
