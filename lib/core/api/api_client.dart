import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';

import '../constants/api_config.dart';
import '../../core/utils/app_logger.dart'; // 👈 add

class ApiClient {
  static String? accessToken;
  static bool isLoggingOut = false;
  static bool _isHandling401 = false;
  static VoidCallback? onUnauthorized;
  static bool get useDummyApi => ApiConfig.useDummyApi;

  /// 👇 Turn all logs on/off from anywhere: ApiClient.enableLogs = false;
  static bool get enableLogs => AppLog.enabled;
  static set enableLogs(bool value) => AppLog.enabled = value;

  static const _storage = FlutterSecureStorage();

  static bool _isPublicAuthPath(String path) {
    return path.startsWith('/auth/login') ||
        path.startsWith('/auth/register') ||
        path.startsWith('/auth/company/roles') ||
        path.startsWith('/auth/signup') ||
        path.startsWith('/auth/company/resend-otp') ||
        path.startsWith('/auth/verify-otp') ||
        path.startsWith('/auth/request-otp') ||
        path.startsWith('/auth/forgot-password') ||
        path.startsWith('/auth/reset-password') ||
        path.startsWith('/auth/refresh') ||
        path.startsWith('/health');
  }

  static void setAuthToken(String token) {
    isLoggingOut = false;
    _isHandling401 = false;
    accessToken = token;
    instance.dio.options.headers['Authorization'] = 'Bearer $token';
    AppLog.d('AUTH', 'Auth token set');
  }

  static Future<void> clearSession() async {
    accessToken = null;
    instance.dio.options.headers.remove('Authorization');
    try {
      await _storage.deleteAll();
      AppLog.d('AUTH', 'Session cleared');
    } catch (e) {
      AppLog.e('AUTH', 'Failed to clear storage: $e');
    }
  }

  ApiClient._()
      : dio = Dio(
          BaseOptions(
            baseUrl: ApiConfig.baseUrl,
            connectTimeout: ApiConfig.connectTimeout,
            receiveTimeout: ApiConfig.connectTimeout,
            headers: const {'Content-Type': 'application/json'},
          ),
        ) {
    // Initial value comes from config (see step 3)
    AppLog.enabled = ApiConfig.enableLogs;

    // 1) Auth interceptor
  dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final isPublic = _isPublicAuthPath(options.path);
          if (isPublic) {
            isLoggingOut = false;
            _isHandling401 = false;
            options.headers.remove('Authorization');
            return handler.next(options);
          }

          if (isLoggingOut) {
            AppLog.d('AUTH', 'Rejected ${options.path}: logging out');
            return handler.reject(
              DioException(
                requestOptions: options,
                type: DioExceptionType.cancel,
                error: 'Session logging out',
              ),
            );
          }

          var token = accessToken;
          if (token == null || token.isEmpty) {
            token = await _storage.read(key: 'accessToken');
            if (token != null && token.isNotEmpty) {
              accessToken = token;
              AppLog.d('AUTH', 'Token restored from secure storage');
            }
          }

          if (token == null || token.isEmpty) {
            AppLog.e('AUTH', 'Rejected ${options.path}: no active session token');
            return handler.reject(
              DioException(
                requestOptions: options,
                type: DioExceptionType.cancel,
                error: 'No active session token',
              ),
            );
          }

          options.headers['Authorization'] = 'Bearer $token';
          return handler.next(options);
        },
        onError: (err, handler) async {
          if (err.response?.statusCode == 401 &&
              !_isPublicAuthPath(err.requestOptions.path) &&
              !isLoggingOut &&
              !_isHandling401) {
            _isHandling401 = true;
            AppLog.e('AUTH', '401 Unauthorized on ${err.requestOptions.path} → clearing session');
            await clearSession();
            Get.snackbar(
              'Session Expired',
              'Please sign in again to continue.',
              snackPosition: SnackPosition.BOTTOM,
            );
            onUnauthorized?.call();
          }
          return handler.next(err);
        },
      ),
    );

    // 2) Logger interceptor (added AFTER auth so it sees the final headers)
    dio.interceptors.add(ApiLogInterceptor());
  }

  static final ApiClient instance = ApiClient._();
  final Dio dio;
}