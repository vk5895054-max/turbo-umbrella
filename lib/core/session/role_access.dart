import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';

import '../../data/repositories/company_repository.dart';

/// Application tabs available in the bottom navigation.
enum AppTab {
  home,
  hiring,
  jobSeeker,
  projects,
  accounts,
  cashbook,
  attendance,
  inventory,
  fleet,
  subcontractor,
  chats,
  settings,
}

/// Role-based access control for UI tabs.
///
/// Determines which bottom navigation tabs are visible based on the user's
/// `teamRole`. Persists the role in secure storage and refreshes it from
/// the backend on app start/resume.
class RoleAccess extends GetxController {
  static const _storage = FlutterSecureStorage();
  static const _key = 'teamRole';
  static const _nameKey = 'userName';

  final RxString role = ''.obs;

  /// Display name of the signed-in team member (owner, HR, PM, ...).
  final RxString userName = ''.obs;

  // Restricted roles only get the tabs that belong to their module.
  static const Map<String, List<AppTab>> _restrictedTabs = {
    'project_manager': [AppTab.projects, AppTab.settings],
    'hr_recruiter': [
      AppTab.jobSeeker,
      AppTab.subcontractor,
      AppTab.chats,
      AppTab.settings,
    ],
    'accountant': [
      AppTab.cashbook,
      AppTab.attendance,
      AppTab.inventory,
      AppTab.fleet,
      AppTab.settings,
    ],
  };

  // Order must match the full tabs list for owners/admins.
  static const List<AppTab> _allTabs = [
    AppTab.home,
    AppTab.hiring,
    AppTab.projects,
    AppTab.accounts,
    AppTab.settings,
  ];

  /// The list of tabs allowed for the current role.
  ///
  /// - `project_manager`: Projects + Settings
  /// - `hr_recruiter`: Job Seeker + Subcontractor + Chats + Settings
  /// - `accountant`: Cashbook + Attendance + Inventory + Fleet + Settings
  /// - All other roles get all 5 tabs.
  List<AppTab> get tabs => _restrictedTabs[role.value] ?? _allTabs;

  /// Whether the current role is restricted to its own tab set.
  bool get isRestricted => _restrictedTabs.containsKey(role.value);

  /// The primary (first) tab for the current role.
  AppTab get primaryTab => tabs.first;

  /// Human-readable label for the current role.
  String get label {
    switch (role.value) {
      case 'project_manager':
        return 'Project Manager';
      case 'hr_recruiter':
        return 'HR / Recruiter';
      case 'accountant':
        return 'Accountant';
      case 'owner':
        return 'Owner';
      case 'admin':
        return 'Admin';
      case 'site_supervisor':
        return 'Site Supervisor';
      case 'viewer':
        return 'Viewer';
      default:
        return 'Full admin';
    }
  }

  /// Short role label shown in the app-bar chip for each team role.
  String get chipLabel {
    switch (role.value) {
      case 'owner':
        return 'Company Owner';
      case 'admin':
        return 'Admin';
      case 'project_manager':
        return 'Project Manager';
      case 'accountant':
        return 'Accountant';
      case 'hr_recruiter':
        return 'HR (Human Resources)';
      case 'site_supervisor':
        return 'Site Supervisor';
      case 'viewer':
        return 'Viewer';
      default:
        return 'Full admin';
    }
  }

  /// Save the role to secure storage.
  Future<void> save(String? newRole) async {
    final r = (newRole ?? '').trim();
    role.value = r;
    if (r.isEmpty) {
      await _storage.delete(key: _key);
    } else {
      await _storage.write(key: _key, value: r);
    }
  }

  /// Save the signed-in member's display name to secure storage.
  Future<void> saveName(String? newName) async {
    final n = (newName ?? '').trim();
    userName.value = n;
    if (n.isEmpty) {
      await _storage.delete(key: _nameKey);
    } else {
      await _storage.write(key: _nameKey, value: n);
    }
  }

  /// Load the role and member name from secure storage.
  Future<void> load() async {
    final saved = await _storage.read(key: _key);
    role.value = saved ?? '';
    final savedName = await _storage.read(key: _nameKey);
    if (savedName != null && savedName.trim().isNotEmpty) {
      userName.value = savedName.trim();
    }
  }

  /// Clear the stored role and member name (used on logout).
  Future<void> clear() async {
    role.value = '';
    userName.value = '';
    await _storage.delete(key: _key);
    await _storage.delete(key: _nameKey);
  }

  /// Refresh the role and member name from the backend via `/company/team`.
  ///
  /// If the refresh fails, the previously saved role/name is kept.
  Future<void> refreshRole(CompanyRepository repo) async {
    try {
      final res = await repo.getCompanyTeam();
      final current = res['currentMember'] is Map
          ? Map<String, dynamic>.from(res['currentMember'] as Map)
          : null;
      final memberRole = current?['memberRole']?.toString();
      if (memberRole != null && memberRole.isNotEmpty) {
        await save(memberRole);
      }

      // Resolve this member's display name from the team list so the app bar
      // can show "Name + role chip" even for sessions saved before the name
      // was persisted at login.
      final currentUserId = current?['userId']?.toString();
      final currentMemberId = current?['memberId']?.toString();
      String? name;
      final members = res['members'];
      if (members is List) {
        for (final m in members) {
          if (m is! Map) continue;
          final matchesUser =
              currentUserId != null && m['userId']?.toString() == currentUserId;
          final matchesMember =
              currentMemberId != null && m['id']?.toString() == currentMemberId;
          if (matchesUser || matchesMember) {
            final u = m['user'];
            if (u is Map) {
              name = (u['fullName'] ?? u['name'])?.toString();
            }
            break;
          }
        }
      }
      if ((name == null || name.trim().isEmpty) && current?['user'] is Map) {
        final u = Map<String, dynamic>.from(current!['user'] as Map);
        name = (u['fullName'] ?? u['name'])?.toString();
      }
      if (name != null && name.trim().isNotEmpty) {
        await saveName(name);
      }
    } catch (_) {
      // Keep the saved role/name on failure.
    }
  }

  @override
  void onInit() {
    super.onInit();
    load();
  }
}
