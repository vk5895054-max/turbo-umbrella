import 'package:get/get.dart';

import '../../core/utils/api_error_parser.dart';
import '../../data/repositories/company_repository.dart';

/// Loads the real company team and lets the owner/admin create teammate logins
/// (phone + password) with an assigned role, change roles or remove members.
class CompanyTeamController extends GetxController {
  final CompanyRepository _repo = CompanyRepository();

  final loading = false.obs;
  final saving = false.obs;
  final members = <Map<String, dynamic>>[].obs;
  final currentMember = <String, dynamic>{}.obs;
  final roleCatalog = <Map<String, dynamic>>[].obs;
  final error = RxnString();

  bool get canManage {
    final perms = currentMember['permissions'];
    if (perms is List) {
      return perms.map((e) => e.toString()).contains('settings:manage_team');
    }
    final role = currentMember['memberRole']?.toString();
    return role == 'owner' || role == 'admin';
  }

  String get currentRole => currentMember['memberRole']?.toString() ?? '';

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    if (loading.value) return;
    loading.value = true;
    error.value = null;
    try {
      final res = await _repo.getCompanyTeam();
      if (res['currentMember'] is Map) {
        currentMember.assignAll(
          Map<String, dynamic>.from(res['currentMember'] as Map),
        );
      }
      final rawMembers = res['members'];
      members.assignAll(
        rawMembers is List
            ? rawMembers
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList()
            : <Map<String, dynamic>>[],
      );
      if (roleCatalog.isEmpty) {
        try {
          final rolesRes = await _repo.getCompanyRoleCatalog();
          final rawRoles = rolesRes['roles'];
          if (rawRoles is List) {
            roleCatalog.assignAll(
              rawRoles
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList(),
            );
          }
        } catch (_) {
          // Non-fatal: the section can still list and manage members.
        }
      }
    } catch (e) {
      error.value = ApiErrorParser.extractMessage(
        e,
        fallback: 'Unable to load roles and team right now.',
      );
    } finally {
      loading.value = false;
    }
  }

  String roleLabel(String role) {
    for (final r in roleCatalog) {
      if (r['role']?.toString() == role) {
        return r['label']?.toString() ?? role.replaceAll('_', ' ');
      }
    }
    return role.replaceAll('_', ' ');
  }

  /// Creates a teammate login with phone + password and the chosen role.
  /// Returns null on success, or an error message to show in the form.
  Future<String?> createRole({
    required String fullName,
    required String phone,
    required String password,
    required String memberRole,
    String? email,
  }) async {
    if (saving.value) return 'Please wait, saving in progress.';
    saving.value = true;
    try {
      final res = await _repo.inviteCompanyTeammate(
        fullName: fullName,
        phone: phone,
        password: password,
        memberRole: memberRole,
        email: email,
      );
      await load();
      final label = res['roleLabel']?.toString() ?? roleLabel(memberRole);
      Get.snackbar(
        'Role Created',
        '$fullName can now login with phone number and password as $label.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return null;
    } catch (e) {
      return ApiErrorParser.extractMessage(
        e,
        fallback: 'Unable to create this role right now.',
      );
    } finally {
      saving.value = false;
    }
  }

  Future<String?> updateRole(String memberId, String memberRole) async {
    if (saving.value) return 'Please wait, saving in progress.';
    saving.value = true;
    try {
      await _repo.updateCompanyTeamMember(memberId, memberRole: memberRole);
      await load();
      Get.snackbar(
        'Role Updated',
        'Member role changed to ${roleLabel(memberRole)}.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return null;
    } catch (e) {
      final msg = ApiErrorParser.extractMessage(
        e,
        fallback: 'Unable to update this role right now.',
      );
      Get.snackbar('Role not updated', msg, snackPosition: SnackPosition.BOTTOM);
      return msg;
    } finally {
      saving.value = false;
    }
  }

  Future<String?> removeMember(String memberId, String name) async {
    if (saving.value) return 'Please wait, saving in progress.';
    saving.value = true;
    try {
      await _repo.removeCompanyTeamMember(memberId);
      await load();
      Get.snackbar(
        'Member Removed',
        '$name no longer has access to this company.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return null;
    } catch (e) {
      final msg = ApiErrorParser.extractMessage(
        e,
        fallback: 'Unable to remove this member right now.',
      );
      Get.snackbar('Member not removed', msg, snackPosition: SnackPosition.BOTTOM);
      return msg;
    } finally {
      saving.value = false;
    }
  }
}
