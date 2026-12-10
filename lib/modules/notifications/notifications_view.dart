import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:companyconstructionandsitemanagement/core/constants/app_colors.dart';

import 'package:companyconstructionandsitemanagement/modules/notifications/notifications_controller.dart';

class NotificationsView extends GetView<NotificationsController> {
  const NotificationsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        centerTitle: true,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.notifications,
              size: 64,
              color: AppColors.primary,
            ),
            const SizedBox(height: 16),
            const Text(
              'Push Notifications',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.dark,
              ),
            ),
            const SizedBox(height: 8),
            Obx(
              () => Text(
                controller.fcmToken != null && controller.fcmToken!.isNotEmpty
                    ? 'FCM Token: Loaded'
                    : 'FCM Token: Loading...',
                style: const TextStyle(fontSize: 14, color: AppColors.textMuted),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: controller.init,
              child: const Text('Initialize FCM'),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => controller.subscribeTopic('company_updates'),
              child: const Text('Subscribe to Topic'),
            ),
          ],
        ),
      ),
    );
  }
}