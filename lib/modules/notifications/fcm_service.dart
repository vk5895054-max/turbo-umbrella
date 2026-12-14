import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:companyconstructionandsitemanagement/core/constants/app_colors.dart';
import 'package:companyconstructionandsitemanagement/data/repositories/hiring_repository.dart';

/// FCM Service - handles push notifications
class FcmService {
  final HiringRepository _repo = HiringRepository();
  FirebaseMessaging? get _messaging =>
      Firebase.apps.isEmpty ? null : FirebaseMessaging.instance;

  final String? initialRoute;
  final String? chatId;

  FcmService({this.initialRoute, this.chatId});

  /// Initialize FCM and request permissions
  Future<void> init() async {
    final messaging = _messaging;
    if (messaging == null) return;

    // Request permission for iOS
    await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // Get initial message (terminated state)
    final RemoteMessage? initialMessage =
        await messaging.getInitialMessage();

    if (initialMessage != null) {
      await _handleMessage(initialMessage);
    }

    // Listen for foreground messages
    FirebaseMessaging.onMessage.listen(_onMessage);

    // Listen for messages when app is in background/terminated
    FirebaseMessaging.onMessageOpenedApp.listen(_onMessageOpenedApp);

    // Get token
    final String? token = await messaging.getToken();
    if (token != null) {
      await _saveToken(token);
    }

    // Listen for token refresh
    messaging.onTokenRefresh.listen(_onTokenRefresh);
  }

  /// Save token to backend notification service
  Future<void> _saveToken(String token) async {
    try {
      await _repo.registerDeviceToken(token);
    } catch (e) {
      debugPrint('FCM Token registration failed: $e');
    }
  }

  /// Handle token refresh
  void _onTokenRefresh(String token) {
    _saveToken(token);
    debugPrint('FCM Token refreshed: $token');
  }

  /// Handle foreground message
  void _onMessage(RemoteMessage message) {
    // Parse notification data
    final title = message.notification?.title ?? 'New Notification';
    final body = message.notification?.body ?? '';

    // Show local notification
    _showNotification(title, body);
  }

  /// Show local notification
  void _showNotification(String title, String body) {
    // Note: For full local notification customization,
    // the flutter_local_notifications package would be needed.
    // For now, this uses Firebase messaging's built-in notification display.
    debugPrint('Showing notification: $title - $body');
  }

  /// Handle message when app is opened from terminated/background state
  Future<void> _onMessageOpenedApp(RemoteMessage message) async {
    await _handleMessage(message);
  }

  /// Handle message handling
  Future<void> _handleMessage(RemoteMessage message) async {
    final title = message.notification?.title ?? 'New Notification';
    final body = message.notification?.body ?? '';
    // final data = message.data; // Not used directly, navigation done via Get.snackbar

    // You can navigate to a specific screen based on the notification type
    // For now, show a snackbar
    Get.snackbar(
      'Notification',
      '$title: $body',
      backgroundColor: AppColors.success,
      colorText: Colors.white,
    );
  }

  /// Get current FCM token
  Future<String?> getToken() async {
    return await _messaging?.getToken();
  }

  /// Subscribe to a topic
  Future<void> subscribeToTopic(String topic) async {
    await _messaging?.subscribeToTopic(topic);
  }

  /// Unsubscribe from a topic
  Future<void> unsubscribeFromTopic(String topic) async {
    await _messaging?.unsubscribeFromTopic(topic);
  }
}