import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Simple global logger. Flip [enabled] to true/false to turn all logs on/off.
class AppLog {
  /// Master switch. Logs only print in debug mode, even if this is true.
  static bool enabled = true;

  static void d(String tag, String message) {
    if (!enabled || !kDebugMode) return;
    debugPrint('[$tag] $message');
  }

  static void e(String tag, String message) {
    if (!enabled || !kDebugMode) return;
    debugPrint('❌ [$tag] $message');
  }
}

/// Dio interceptor that logs requests, responses and errors.
class ApiLogInterceptor extends Interceptor {
  static const _tag = 'API';
  static const _timerKey = '_log_start_ms';

  static const _sensitiveKeys = {
    'password',
    'newpassword',
    'oldpassword',
    'confirmpassword',
    'otp',
    'token',
    'accesstoken',
    'refreshtoken',
    'authorization',
  };

  static const _encoder = JsonEncoder.withIndent('  ');

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (AppLog.enabled && kDebugMode) {
      options.extra[_timerKey] = DateTime.now().millisecondsSinceEpoch;

      final buf = StringBuffer()
        ..writeln('──────────── REQUEST ────────────')
        ..writeln('${options.method} ${options.uri}')
        // ..writeln('Headers: ${_pretty(_maskMap(options.headers))}');
        ..writeln('Headers: ${options.headers}');

      if (options.queryParameters.isNotEmpty) {
        buf.writeln('Query: ${_pretty(_mask(options.queryParameters))}');
      }
      if (options.data != null) {
        buf.writeln('Body: ${_formatBody(options.data)}');
      }
      buf.write('─────────────────────────────────────');
      AppLog.d(_tag, buf.toString());
    }
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (AppLog.enabled && kDebugMode) {
      final buf = StringBuffer()
        ..writeln('──────────── RESPONSE ───────────')
        ..writeln(
            '${response.statusCode} ${response.requestOptions.method} ${response.requestOptions.uri}')
        ..writeln('Time: ${_elapsed(response.requestOptions)}')
        ..writeln('Data: ${_formatBody(response.data)}')
        ..write('─────────────────────────────────────');
      AppLog.d(_tag, buf.toString());
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (AppLog.enabled && kDebugMode) {
      final buf = StringBuffer()
        ..writeln('──────────── ERROR ──────────────')
        ..writeln(
            '${err.response?.statusCode ?? '-'} ${err.requestOptions.method} ${err.requestOptions.uri}')
        ..writeln('Type: ${err.type}')
        ..writeln('Message: ${err.message ?? err.error}')
        ..writeln('Time: ${_elapsed(err.requestOptions)}');
      if (err.response?.data != null) {
        buf.writeln('Data: ${_formatBody(err.response?.data)}');
      }
      buf.write('─────────────────────────────────────');
      AppLog.e(_tag, buf.toString());
    }
    handler.next(err);
  }

  // ───────── helpers ─────────

  String _elapsed(RequestOptions o) {
    final start = o.extra[_timerKey] as int?;
    if (start == null) return '-';
    return '${DateTime.now().millisecondsSinceEpoch - start} ms';
  }

  String _formatBody(dynamic data) {
    if (data == null) return 'null';
    if (data is FormData) {
      final fields = {for (final f in data.fields) f.key: f.value};
      final files = data.files
          .map((f) => '${f.key}: ${f.value.filename} (${f.value.length} bytes)')
          .toList();
      return _pretty({'fields': _mask(fields), 'files': files});
    }
    return _pretty(_mask(data));
  }

  String _pretty(dynamic data) {
    try {
      return _encoder.convert(data);
    } catch (_) {
      return data.toString();
    }
  }

  Map<String, dynamic> _maskMap(Map<String, dynamic> map) =>
      Map<String, dynamic>.from(_mask(map) as Map);

  dynamic _mask(dynamic data) {
    if (data is Map) {
      return data.map((k, v) {
        final key = k.toString();
        if (_sensitiveKeys.contains(key.toLowerCase())) {
          return MapEntry(key, '***');
        }
        return MapEntry(key, _mask(v));
      });
    }
    if (data is List) return data.map(_mask).toList();
    return data;
  }
}