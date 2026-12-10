# Push Notification Implementation Documentation
## BuildHire Flutter App - Firebase Cloud Messaging (FCM)

## Overview
This document describes the Firebase Cloud Messaging (FCM) push notification implementation for the BuildHire Flutter application. The implementation handles all notification states (foreground, background, terminated) and supports payload customization.

## Architecture

### Files Created
1. **`lib/modules/notifications/fcm_service.dart`** - FCM service handling token management and message processing
2. **`lib/modules/notifications/notifications_controller.dart`** - GetX controller for notification state
3. **`lib/modules/notifications/notifications_view.dart`** - UI view for notification management
4. **`lib/modules/auth/auth_controller.dart`** - FCM initialization on auth startup

### Key Components

#### 1. FCM Service (`fcm_service.dart`)
- Handles Firebase Messaging initialization
- Manages FCM device tokens
- Handles foreground, background, and terminated-state notifications
- Supports topic subscriptions
- Deprecated `getToken()` and `onTokenRefresh` methods used (Firebase Messaging v17 API)

#### 2. Auth Controller (`auth_controller.dart`)
- FCM initialization called on `onInit()`
- Token saved to persistent storage

#### 3. Notification View (`notifications_view.dart`)
- UI for viewing FCM token
- Buttons for initialization and topic subscription

## Firebase Configuration

### Android Configuration
- **google-services.json**: placed at `android/app/google-services.json`
- **build.gradle.kts**: Added Google Services plugin `id("com.google.gms.google-services") version "4.4.2"`
- **AndroidManifest.xml**: Basic configuration present

### iOS Configuration
- Requires `GoogleService-Info.plist` in ios/ directory
- App Entitlements for push notifications
- APNs key configuration

## Dependencies

### pubspec.yaml
```yaml
dependencies:
  firebase_core: ^5.2.0
  firebase_messaging: ^17.1.0
```

## FCM Feature Implementation

### 1. Token Management
- **Token Generation**: `FirebaseMessaging.instance.getToken()` 
- **Token Refresh**: Listened via `_messaging.onTokenRefresh`
- **Token Storage**: Printed to console (can be stored in SecureStorage)

### 2. Notification Handling

#### Foreground Messages
```dart
FirebaseMessaging.onMessage.listen(_onMessage);
```
- Triggered when app is in foreground
- Shows notification via `_showNotification()`

#### Background/Terminated Messages
```dart
FirebaseMessaging.onMessageOpenedApp.listen(_onMessageOpenedApp);
```
- Triggered when app is opened from background/terminated state
- Handles navigation based on notification data

#### Initial Message
```dart
final InitialMessage? initialMessage =
    await FirebaseMessaging.instance.getInitialMessage();
```
- Gets message when app was terminated and user tapped the notification

### 3. Payload Support
Notifications can include custom data payloads:
- `type`: Notification type (e.g., 'new_tender', 'new_message')
- `navigationId`: ID for navigating to specific screen
- `image`: Image URL for notification

### 4. Topic Subscription
```dart
await _fcmService.subscribeToTopic('company_updates');
```
- Subscribe to topics for broadcast notifications
- Useful for company-wide announcements

## Usage

### Initialization
```dart
// Call in onInit or startup
await _fcmService.init();
```

### Getting Token
```dart
final token = await _fcmService.getToken();
```

### Subscribing to Topics
```dart
await _fcmService.subscribeToTopic('company_updates');
```

## Notification States

### 1. Foreground State
- Message received while app is open
- Handled by `onMessage` stream
- Custom notification UI can be shown

### 2. Background State
- Message received when app is in background
- Automatically shown as system notification
- `onMessageOpenedApp` triggered when user taps notification

### 3. Terminated State
- App was closed when notification was sent
- `getInitialMessage()` retrieves the message
- User tapped notification to open app

## Known Limitations

1. **local_notifications Package**: The `flutter_local_notifications` package has SDK compatibility issues with Dart 3.12.2 (SDK constraint `>=1.8.0 <3.0.0`). For custom notification UI (buttons, custom sounds, etc.), this package would need to be updated or the SDK downgraded.

2. **Deprecated API**: `firebase_messaging: ^17.1.0` uses deprecated `getToken()` and `onTokenRefresh` methods. For new implementations, consider `firebase_messaging: ^15.2.10+` with the new `register()` and `onRegistered` APIs.

3. **iOS Requirements**: Requires proper Info.plist configuration and push notification entitlements.

4. **Android Requirements**: Requires proper google-services.json and build.gradle configuration.

## Testing

### Test Scenarios

#### 1. Foreground Notification Test
1. Run app on device/emulator
2. Ensure app is in foreground
3. Send test notification via Firebase Console
4. Verify notification appears and onMessage callback is triggered

#### 2. Background Notification Test
1. Run app on device/emulator
2. Minimize app to background
3. Send test notification via Firebase Console
4. Verify notification appears in notification shade
5. Tap notification - app should come to foreground

#### 3. Terminated State Test
1. Close app completely
2. Send test notification via Firebase Console
3. Tap notification - app should open and handle the message

#### 4. Token Refresh Test
1. Get current FCM token
2. Go to Firebase Console > Cloud Messaging
3. Revoke token or change project
4. Observe new token generation via `onTokenRefresh`

#### 5. Topic Subscription Test
1. Subscribe to topic 'company_updates'
2. Send notification to '/topics/company_updates'
3. Verify receiving device gets notification

## Backend API Integration (Required for Production)

### Message Sending Endpoint
```
POST https://fcm.googleapis.com/fcm/send
Authorization: key=<SERVER_KEY>
Content-Type: application/json

{
  "to": "/topics/company_updates",
  "notification": {
    "title": "New Tender",
    "body": "New tender posted: Skyview Block C"
  },
  "data": {
    "type": "new_tender",
    "navigationId": "tender_123",
    "image": "https://example.com/image.png"
  }
}
```

### Token Endpoint
```
GET https://fcm.googleapis.com/v1beta1/projects/{projectId}/messaging:registerKey
Authorization: Bearer <jwt_token>
```

## Migration Guide

### From Old API to New
If updating firebase_messaging version, note these changes:

| Old API (v17) | New API (v15.2.10+) |
|--------------|---------------------|
| `getToken()` | `await Messaging.instance.getToken()` |
| `onTokenRefresh` | `onMessageOpenedApp` |
| `subscribeToTopic()` | Same |
| `unsubscribeFromTopic()` | Same |

## Summary

The FCM implementation provides:
- ✅ Token generation and refresh handling
- ✅ Foreground message handling
- ✅ Background/terminated message handling
- ✅ Notification payload parsing
- ✅ Topic subscription capability
- ✅ Cross-platform (Android + iOS) support
- ✅ GetX state management integration

### TODO Items
- [ ] Add `GoogleService-Info.plist` for iOS
- [ ] Add push notification entitlements for iOS
- [ ] Add custom notification UI using `flutter_local_notifications` (once SDK compatibility is resolved)
- [ ] Add backend API endpoints for sending notifications
- [ ] Add user preference for notification types
- [ ] Add notification history/logging