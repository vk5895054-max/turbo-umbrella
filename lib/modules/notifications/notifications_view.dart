import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import '../../core/widgets/portal_widgets.dart';
import 'notifications_controller.dart';

class NotificationsView extends StatelessWidget {
  const NotificationsView({super.key});

  (Color bg, Color fg) _kindColors(String kind) {
    return switch (kind.toLowerCase()) {
      'applicant' => (AppColors.infoSoft, AppColors.info),
      'message' => (const Color(0xFFF3E8FF), const Color(0xFF7E22CE)),
      'post' => (AppColors.warningSoft, AppColors.warning),
      'site' => (AppColors.errorSoft, AppColors.error),
      _ => (const Color(0xFFF3F4F6), AppColors.textSecondary),
    };
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.isRegistered<NotificationsController>()
        ? Get.find<NotificationsController>()
        : Get.put(NotificationsController());

    return Obx(() {
      final list = ctrl.notifications;
      final unread = ctrl.unreadCount;

      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(height: 1, color: AppColors.border),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Notifications',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: AppColors.dark,
                ),
              ),
              Text(
                unread > 0 ? '$unread unread' : "You're all caught up",
                style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
              ),
            ],
          ),
          actions: [
            if (unread > 0)
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: TextButton.icon(
                  onPressed: ctrl.markAllRead,
                  icon: const Icon(Icons.done_all_rounded, size: 16),
                  label: const Text('Mark all', style: TextStyle(fontSize: 12)),
                ),
              ),
          ],
        ),
        body: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: ctrl.loadNotifications,
          child: ListView(
            padding: const EdgeInsets.all(14),
            children: [
              if (ctrl.loading.value && list.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                )
              else if (list.isEmpty)
                const PortalEmptyState(
                  icon: Icons.notifications_none_rounded,
                  title: 'No notifications',
                  subtitle: 'Activity from your sites shows up here.',
                )
              else
                ...list.map((n) {
                  final id = (n['id'] ?? '').toString();
                  final kind = (n['kind'] ?? 'site').toString();
                  final read = n['read'] == true;
                  final mention = n['mention'] == true;
                  final colors = _kindColors(kind);
                  final badge = kind.length >= 2
                      ? kind.substring(0, 2).toUpperCase()
                      : kind.toUpperCase();

                  return InkWell(
                    onTap: () => ctrl.markRead(id),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: read
                              ? AppColors.border
                              : AppColors.primary.withValues(alpha: 0.6),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: colors.$1,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              badge,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: colors.$2,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        (n['title'] ?? 'Notification').toString(),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.dark,
                                        ),
                                      ),
                                    ),
                                    if (mention) ...[
                                      const SizedBox(width: 6),
                                      StatusPill.tone('Mention', 'amber'),
                                    ],
                                    if (!read) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        width: 7,
                                        height: 7,
                                        decoration: const BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  (n['body'] ?? '').toString(),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  (n['time'] ?? '').toString(),
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 16,
                              color: AppColors.textMuted,
                            ),
                            visualDensity: VisualDensity.compact,
                            onPressed: () => ctrl.deleteNotification(id),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              const SizedBox(height: 8),
              SectionCard(
                title: 'Push notifications (FCM)',
                hint: (ctrl.fcmToken != null && ctrl.fcmToken!.isNotEmpty)
                    ? 'Device registered for push alerts'
                    : 'Tap to register device for push alerts',
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: ctrl.init,
                        child: const Text('Initialize FCM', style: TextStyle(fontSize: 12)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => ctrl.subscribeTopic('company_updates'),
                        child: const Text('Subscribe updates', style: TextStyle(fontSize: 12)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}
