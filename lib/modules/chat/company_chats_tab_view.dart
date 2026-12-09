import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import 'chat_controller.dart';
import 'company_chat_detail_view.dart';

class CompanyChatsTabView extends StatelessWidget {
  const CompanyChatsTabView({super.key});

  String _resolvePeerName(Map<String, dynamic> c, String? myId) {
    final p1 = c['participant1'] is Map ? c['participant1'] as Map : null;
    final p2 = c['participant2'] is Map ? c['participant2'] as Map : null;
    if (p1 != null && p2 != null && myId != null) {
      final peer = p1['id']?.toString() == myId ? p2 : p1;
      final name = (peer['fullName'] ?? peer['name'] ?? '').toString().trim();
      if (name.isNotEmpty) return name;
    }
    return (c['peerName'] ?? c['subcontractorName'] ?? c['title'] ?? 'Subcontractor Chat')
        .toString();
  }

  @override
  Widget build(BuildContext context) {
    final chatCtrl = Get.find<ChatController>();

    return Obx(() {
      final all = chatCtrl.conversations;
      final filtered = chatCtrl.filteredConversations;
      final unreadCount = chatCtrl.totalUnread;
      final filterIdx = chatCtrl.filterIndex.value;

      return RefreshIndicator(
        color: AppColors.primary,
        onRefresh: chatCtrl.loadConversations,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Stats bar (mirrors CompanyChatsView)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border, width: 1.2),
                boxShadow: const [
                  BoxShadow(color: Color(0x06000000), blurRadius: 8, offset: Offset(0, 2)),
                ],
              ),
              child: Row(
                children: [
                  _statCol('Conversations', '${all.length}', Icons.chat_bubble_outline_rounded),
                  _divider(),
                  _statCol('Unread', '$unreadCount', Icons.mark_chat_unread_outlined),
                  _divider(),
                  _statCol('Partners', '${all.length}', Icons.people_outline_rounded),
                ],
              ),
            ),

            // Filter Chips
            Row(
              children: [
                _chip(chatCtrl, 'All', 0, all.length, filterIdx == 0),
                const SizedBox(width: 8),
                _chip(
                  chatCtrl,
                  'Unread',
                  1,
                  all.where((c) => ((c['unreadCount'] as num?)?.toInt() ?? 0) > 0).length,
                  filterIdx == 1,
                ),
              ],
            ),
            const SizedBox(height: 14),

            if (chatCtrl.loading.value)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
              )
            else if (filtered.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.08),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.chat_bubble_outline_rounded, size: 42, color: AppColors.primary),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      filterIdx == 1 ? 'No Unread Messages' : 'No Conversations Yet',
                      style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: AppColors.dark),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Discussions with subcontractors regarding your posted tenders and awards will appear here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                    ),
                  ],
                ),
              )
            else
              ...filtered.map((c) {
                final id = (c['id'] ?? c['_id'] ?? '').toString();
                final peerName = _resolvePeerName(c, chatCtrl.currentUserId.value);
                final lastMsg = (c['lastMessage'] ?? c['lastMessageText'] ?? 'Tap to view messages').toString();
                final unread = (c['unreadCount'] as num?)?.toInt() ?? 0;

                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                    onTap: () => Get.to(
                      () => CompanyChatDetailView(
                        conversationId: id,
                        title: peerName,
                      ),
                    ),
                    leading: CircleAvatar(
                      backgroundColor: AppColors.primarySoft,
                      child: Text(
                        peerName.isNotEmpty ? peerName[0].toUpperCase() : 'S',
                        style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800),
                      ),
                    ),
                    title: Text(
                      peerName,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.dark),
                    ),
                    subtitle: Text(
                      lastMsg,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                    ),
                    trailing: unread > 0
                        ? CircleAvatar(
                            radius: 12,
                            backgroundColor: AppColors.primary,
                            child: Text(
                              '$unread',
                              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                            ),
                          )
                        : const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
                    ),
                  ),
                );
              }),
          ],
        ),
      );
    });
  }

  Widget _statCol(String label, String val, IconData icon) {
    return Expanded(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 15, color: AppColors.primary),
              const SizedBox(width: 5),
              Text(val, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: AppColors.dark)),
            ],
          ),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
        ],
      ),
    );
  }

  Widget _divider() => Container(width: 1, height: 28, color: AppColors.border);

  Widget _chip(ChatController ctrl, String label, int idx, int count, bool selected) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => ctrl.filterIndex.value = idx,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7.5),
          decoration: BoxDecoration(
            color: selected ? AppColors.primarySoft : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: selected ? AppColors.primary : AppColors.border),
          ),
          child: Row(
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? AppColors.primary : AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: selected ? AppColors.primary : AppColors.border,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
