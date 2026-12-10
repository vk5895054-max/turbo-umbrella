import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../data/repositories/site_operations_repository.dart';
import '../auth/auth_controller.dart';
import '../projects/projects_controller.dart';

class SettingsController extends GetxController {
  final SiteOperationsRepository _repo = SiteOperationsRepository();

  final loading = false.obs;
  final profile = <String, dynamic>{}.obs;
  final settings = <String, dynamic>{
    'urgentAlerts': true,
    'appNotifications': true,
    'whatsappNotifications': false,
    'language': 'English',
    'themeMode': 'system',
  }.obs;
  final teamBySite = <String, List<Map<String, dynamic>>>{}.obs;

  @override
  void onInit() {
    super.onInit();
    loadSettings();
  }

  Future<void> loadSettings() async {
    loading.value = true;
    try {
      final res = await _repo.getUserSettingsProfile();
      if (res['profile'] is Map) {
        profile.assignAll(Map<String, dynamic>.from(res['profile'] as Map));
      }
      if (res['settings'] is Map) {
        settings.assignAll(Map<String, dynamic>.from(res['settings'] as Map));
      }
      if (res['team'] is Map) {
        final rawTeam = res['team'] as Map;
        final mapped = <String, List<Map<String, dynamic>>>{};
        rawTeam.forEach((k, v) {
          if (v is List) {
            mapped[k.toString()] =
                v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
          }
        });
        teamBySite.assignAll(mapped);
      }
    } catch (e) {
      debugPrint('Error loading settings: $e');
    } finally {
      loading.value = false;
    }
  }

  Future<void> updateProfile(Map<String, dynamic> body) async {
    final res = await _repo.updateUserProfile(body);
    if (res['data'] is Map) {
      profile.assignAll(Map<String, dynamic>.from(res['data'] as Map));
    } else {
      profile.addAll(body);
    }
    Get.snackbar('Profile Updated', 'User profile saved.', snackPosition: SnackPosition.BOTTOM);
  }

  Future<void> toggleSetting(String key) async {
    final next = !(settings[key] == true);
    settings[key] = next;
    await _repo.updateAppSettings({key: next});
  }

  Future<void> updatePreference(String key, String value) async {
    settings[key] = value;
    await _repo.updateAppSettings({key: value});
    if (key == 'themeMode') {
      if (value == 'dark') {
        Get.changeThemeMode(ThemeMode.dark);
      } else if (value == 'light') {
        Get.changeThemeMode(ThemeMode.light);
      } else {
        Get.changeThemeMode(ThemeMode.system);
      }
    }
  }

  Future<void> changePassword(String currentPass, String newPass) async {
    await _repo.changePassword(currentPassword: currentPass, newPassword: newPass);
    Get.snackbar('Password Updated', 'Password updated successfully.', snackPosition: SnackPosition.BOTTOM);
  }

  Future<void> resetDemoAndReload() async {
    await _repo.resetDemoData();
    await loadSettings();
    if (Get.isRegistered<ProjectsController>()) {
      await Get.find<ProjectsController>().loadAll();
    }
    Get.snackbar('Demo Data Reset', 'All demo data restored.', snackPosition: SnackPosition.BOTTOM);
  }

  Future<void> deleteAccountAndLogout() async {
    await _repo.deleteAccount();
    if (Get.isRegistered<AuthController>()) {
      await Get.find<AuthController>().logout();
    }
  }
}
