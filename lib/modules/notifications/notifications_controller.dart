import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../data/repositories/hiring_repository.dart';
import 'fcm_service.dart';

class NotificationsController extends GetxController {
  final HiringRepository _repo = HiringRepository();
  final FcmService _fcmService = FcmService();

  final loading = false.obs;
  final notifications = <Map<String, dynamic>>[].obs;
  final _fcmToken = RxnString();

  String? get fcmToken => _fcmToken.value;

  int get unreadCount =>
      notifications.where((n) => n['read'] != true).length;

  @override
  void onInit() {
    super.onInit();
    loadNotifications();
  }

  Future<void> loadNotifications() async {
    loading.value = true;
    try {
      final list = await _repo.getNotifications();
      // The API uses `isRead`; normalise to `read` for the badge and list UI.
      notifications.assignAll(list
          .map((n) => {
                ...n,
                'read': n['isRead'] == true || n['read'] == true,
              })
          .toList());
    } catch (e) {
      debugPrint('Error loading notifications: $e');
    } finally {
      loading.value = false;
    }
  }

  Future<void> markRead(String id) async {
    final idx = notifications.indexWhere((n) => n['id'].toString() == id);
    if (idx != -1 && notifications[idx]['read'] != true) {
      notifications[idx] = {...notifications[idx], 'read': true};
    }
    try {
      await _repo.markNotificationRead(id);
    } catch (e) {
      debugPrint('Error marking notification read: $e');
    }
  }

  Future<void> markAllRead() async {
    for (var i = 0; i < notifications.length; i++) {
      if (notifications[i]['read'] != true) {
        notifications[i] = {...notifications[i], 'read': true};
      }
    }
    try {
      await _repo.markAllNotificationsRead();
    } catch (e) {
      debugPrint('Error marking all notifications read: $e');
    }
    Get.snackbar(
      'Notifications',
      'All notifications marked read',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  Future<void> deleteNotification(String id) async {
    notifications.removeWhere((n) => n['id'].toString() == id);
    try {
      await _repo.deleteNotification(id);
    } catch (e) {
      debugPrint('Error deleting notification: $e');
    }
  }

  Future<void> subscribeTopic(String topic) async {
    try {
      await _fcmService.subscribeToTopic(topic);
      Get.snackbar(
        'Topic Subscribed',
        'Subscribed to $topic',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      debugPrint('Error subscribing topic: $e');
    }
  }

  Future<void> unsubscribeTopic(String topic) async {
    try {
      await _fcmService.unsubscribeFromTopic(topic);
    } catch (e) {
      debugPrint('Error unsubscribing topic: $e');
    }
  }

  Future<void> init() async {
    try {
      await _fcmService.init();
      final token = await _fcmService.getToken();
      _fcmToken.value = token ?? '';
    } catch (e) {
      debugPrint('Error initializing FCM: $e');
    }
  }
}
