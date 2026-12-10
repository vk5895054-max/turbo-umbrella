import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';

import '../constants/api_config.dart';

class ApiClient {
  static String? accessToken;
  static bool isLoggingOut = false;
  static bool _isHandling401 = false;
  static VoidCallback? onUnauthorized;
  static bool get useDummyApi => ApiConfig.useDummyApi;

  static const _storage = FlutterSecureStorage();

  static bool _isPublicAuthPath(String path) {
    return path.startsWith('/auth/login') ||
        path.startsWith('/auth/register') ||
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
  }

  static Future<void> clearSession() async {
    accessToken = null;
    instance.dio.options.headers.remove('Authorization');
    try {
      await _storage.deleteAll();
    } catch (_) {}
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
            }
          }

          if (token == null || token.isEmpty) {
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
  }

  static final ApiClient instance = ApiClient._();
  final Dio dio;
}
