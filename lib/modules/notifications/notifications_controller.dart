import 'package:get/get.dart';

import 'fcm_service.dart';

class NotificationsController extends GetxController {
  final FcmService _fcmService = FcmService();

  // Rx variable for FCM token
  final _fcmToken = RxnString();

  // Rx variable for unread count
  final _unreadCount = 0.obs;

  /// Get current FCM token
  String? get fcmToken => _fcmToken.value;

  /// Get unread count
  int get unreadCount => _unreadCount.value;

  /// Subscribe to topic
  Future<void> subscribeTopic(String topic) async {
    await _fcmService.subscribeToTopic(topic);
  }

  /// Unsubscribe from topic
  Future<void> unsubscribeTopic(String topic) async {
    await _fcmService.unsubscribeFromTopic(topic);
  }

  /// Initialize FCM
  Future<void> init() async {
    await _fcmService.init();
    // Get the token and update the Rx variable
    final token = await _fcmService.getToken();
    _fcmToken.value = token ?? '';
    update();
  }
}