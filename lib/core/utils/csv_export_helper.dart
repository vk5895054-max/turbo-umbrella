import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../constants/app_colors.dart';

class CsvExportHelper {
  CsvExportHelper._();

  static const MethodChannel _channel = MethodChannel(
    'com.example.companyconstructionandsitemanagement/export',
  );

  static String _safeFileName(String raw) {
    final cleaned = raw.trim().replaceAll(RegExp(r'[^a-zA-Z0-9._-]+'), '_');
    return cleaned.toLowerCase().endsWith('.csv') ? cleaned : '$cleaned.csv';
  }

  /// Adds a UTF-8 BOM so Excel / Google Sheets renders currency symbols (₹) cleanly.
  static String _withUtf8Bom(String csvContent) =>
      csvContent.startsWith('\uFEFF') ? csvContent : '\uFEFF$csvContent';

  static Future<File?> _writeToDir(Directory? dir, String safeName, String content) async {
    if (dir == null) return null;
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    final file = File('${dir.path}${Platform.pathSeparator}$safeName');
    await file.writeAsString(_withUtf8Bom(content), flush: true);
    return file;
  }

  static Future<String?> _desktopWriteToDownloads(String safeName, String csvContent) async {
    if (kIsWeb) return null;
    try {
      final dlDir = await getDownloadsDirectory();
      final f = await _writeToDir(dlDir, safeName, csvContent);
      if (f != null) return f.path;
    } catch (_) {}

    final candidates = <String>[
      if (Platform.isWindows && Platform.environment['USERPROFILE'] != null)
        '${Platform.environment['USERPROFILE']}\\Downloads',
      if ((Platform.isMacOS || Platform.isLinux) && Platform.environment['HOME'] != null)
        '${Platform.environment['HOME']}/Downloads',
    ];
    for (final dirPath in candidates) {
      try {
        final dir = Directory(dirPath);
        if (!await dir.exists()) continue;
        final file = File('${dir.path}${Platform.pathSeparator}$safeName');
        await file.writeAsString(_withUtf8Bom(csvContent), flush: true);
        return file.path;
      } catch (_) {}
    }
    return null;
  }

  static Future<void> downloadCsv({
    required String fileName,
    required String csvContent,
  }) async {
    final safeName = _safeFileName(fileName);
    final bomCsv = _withUtf8Bom(csvContent);

    if (!kIsWeb && Platform.isAndroid) {
      try {
        final savedLocation = await _channel.invokeMethod<String>('saveCsv', {
          'fileName': safeName,
          'content': bomCsv,
        });
        if (savedLocation != null && savedLocation.isNotEmpty) {
          Get.snackbar(
            'CSV Downloaded',
            'Saved to $savedLocation',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: AppColors.dark,
            colorText: Colors.white,
          );
          return;
        }
      } on PlatformException catch (e) {
        if (e.code == 'CANCELLED') return;
        Get.snackbar(
          'Download failed',
          e.message ?? 'Could not save $safeName to Downloads.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: AppColors.errorSoft,
          colorText: AppColors.error,
        );
        return;
      } on MissingPluginException {
        Get.snackbar(
          'Rebuild required',
          'Stop the app and run flutter run once so Android Downloads export is enabled.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: AppColors.errorSoft,
          colorText: AppColors.error,
        );
        return;
      }
    }

    final savedPath = await _desktopWriteToDownloads(safeName, csvContent);
    if (savedPath != null) {
      Get.snackbar(
        'CSV Downloaded',
        'Saved to $savedPath',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.dark,
        colorText: Colors.white,
      );
    } else {
      Get.snackbar(
        'Download failed',
        'Could not access the Downloads folder on this device.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.errorSoft,
        colorText: AppColors.error,
      );
    }
  }

  static Future<void> shareSummary({
    required String title,
    required String summaryText,
  }) async {
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: '$title\n\n$summaryText',
          subject: title,
          title: title,
        ),
      );
      return;
    } catch (_) {}

    if (!kIsWeb && Platform.isAndroid) {
      try {
        await _channel.invokeMethod('share', {
          'title': title,
          'text': '$title\n\n$summaryText',
        });
        return;
      } catch (_) {}
    }

    Get.snackbar(
      'Share unavailable',
      'Run flutter pub get and rebuild the app (flutter run) to share.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: AppColors.errorSoft,
      colorText: AppColors.error,
    );
  }

  static Future<void> shareCsvWithDetails({
    required String title,
    required String summaryText,
    required String fileName,
    required String csvContent,
  }) async {
    final safeName = _safeFileName(fileName);
    final bomCsv = _withUtf8Bom(csvContent);

    try {
      final tempDir = await getTemporaryDirectory();
      final exportDir = Directory('${tempDir.path}${Platform.pathSeparator}exports');
      final file = await _writeToDir(exportDir, safeName, csvContent);
      if (file != null) {
        await SharePlus.instance.share(
          ShareParams(
            files: [
              XFile(
                file.path,
                mimeType: 'text/csv',
                name: safeName,
              ),
            ],
            fileNameOverrides: [safeName],
            text: '$title\n\n$summaryText',
            subject: title,
            title: title,
          ),
        );
        return;
      }
    } catch (_) {}

    if (!kIsWeb && Platform.isAndroid) {
      try {
        await _channel.invokeMethod('share', {
          'title': title,
          'text': '$title\n\n$summaryText',
          'fileName': safeName,
          'csvContent': bomCsv,
        });
        return;
      } catch (_) {}
    }

    Get.snackbar(
      'Share unavailable',
      'Run flutter pub get and rebuild the app (flutter run) to attach and share CSV.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: AppColors.errorSoft,
      colorText: AppColors.error,
    );
  }
}
