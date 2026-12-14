import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/app_logger.dart';
import '../../core/widgets/portal_widgets.dart';
import '../profile/company_profile_form_view.dart';
import '../tenders/tender_controller.dart';

/// Role-based access control for Company Manager Hub
///
/// Defines permissions per module for each role.
/// Modules: Home, Hiring, Projects, Accounts, Settings
///
/// Role hierarchy: Viewer < Editor < Admin
/// Special roles: ProjectManager, HR, Accountant (module-specific admins)

enum ManagerModule { home, hiring, projects, accounts, settings }

enum ManagerRole { viewer, editor, admin, projectManager, hr, accountant }

/// Permission levels for each module
enum PermissionLevel { none, view, edit, full }

extension PermissionLevelX on PermissionLevel {
  bool get canView => index >= PermissionLevel.view.index;
  bool get canEdit => index >= PermissionLevel.edit.index;
  bool get canManage => this == PermissionLevel.full;
}

class ModulePermission {
  final ManagerModule module;
  final PermissionLevel level;

  const ModulePermission(this.module, this.level);

  bool get canView => level.index >= PermissionLevel.view.index;
  bool get canEdit => level.index >= PermissionLevel.edit.index;
  bool get canManage => level == PermissionLevel.full;
}

/// Default permission matrix by role
const Map<ManagerRole, Map<ManagerModule, PermissionLevel>> _rolePermissions = {
  ManagerRole.viewer: {
    ManagerModule.home: PermissionLevel.view,
    ManagerModule.hiring: PermissionLevel.view,
    ManagerModule.projects: PermissionLevel.view,
    ManagerModule.accounts: PermissionLevel.view,
    ManagerModule.settings: PermissionLevel.view,
  },
  ManagerRole.editor: {
    ManagerModule.home: PermissionLevel.edit,
    ManagerModule.hiring: PermissionLevel.edit,
    ManagerModule.projects: PermissionLevel.edit,
    ManagerModule.accounts: PermissionLevel.edit,
    ManagerModule.settings: PermissionLevel.edit,
  },
  ManagerRole.admin: {
    ManagerModule.home: PermissionLevel.full,
    ManagerModule.hiring: PermissionLevel.full,
    ManagerModule.projects: PermissionLevel.full,
    ManagerModule.accounts: PermissionLevel.full,
    ManagerModule.settings: PermissionLevel.full,
  },
  ManagerRole.projectManager: {
    ManagerModule.home: PermissionLevel.view,
    ManagerModule.hiring: PermissionLevel.none,
    ManagerModule.projects: PermissionLevel.full,
    ManagerModule.accounts: PermissionLevel.view,
    ManagerModule.settings: PermissionLevel.none,
  },
  ManagerRole.hr: {
    ManagerModule.home: PermissionLevel.view,
    ManagerModule.hiring: PermissionLevel.full,
    ManagerModule.projects: PermissionLevel.view,
    ManagerModule.accounts: PermissionLevel.view,
    ManagerModule.settings: PermissionLevel.none,
  },
  ManagerRole.accountant: {
    ManagerModule.home: PermissionLevel.view,
    ManagerModule.hiring: PermissionLevel.none,
    ManagerModule.projects: PermissionLevel.view,
    ManagerModule.accounts: PermissionLevel.full,
    ManagerModule.settings: PermissionLevel.view,
  },
};

/// User's assigned roles in the company
class ManagerUserRoles {
  final String userId;
  final String userName;
  final String email;
  final List<ManagerRole> roles;
  final ManagerRole? primaryRole;

  ManagerUserRoles({
    required this.userId,
    required this.userName,
    required this.email,
    required this.roles,
    this.primaryRole,
  });

  factory ManagerUserRoles.fromJson(Map<String, dynamic> json) {
    final roleStrings = (json['roles'] as List? ?? [])
        .map((e) => e.toString())
        .toList();
    final roles = roleStrings
        .map((r) => ManagerRole.values.firstWhere(
              (e) => e.name == r,
              orElse: () => ManagerRole.viewer,
            ))
        .toList();

    ManagerRole? primary;
    if (json['primaryRole'] != null) {
      primary = ManagerRole.values.firstWhere(
        (e) => e.name == json['primaryRole'],
        orElse: () => roles.firstOrNull ?? ManagerRole.viewer,
      );
    }

    return ManagerUserRoles(
      userId: json['userId']?.toString() ?? json['id']?.toString() ?? '',
      userName: json['name']?.toString() ?? json['userName']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      roles: roles,
      primaryRole: primary,
    );
  }

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'userName': userName,
        'email': email,
        'roles': roles.map((e) => e.name).toList(),
        'primaryRole': primaryRole?.name,
      };

  PermissionLevel getPermission(ManagerModule module) {
    // Check primary role first
    if (primaryRole != null) {
      final perm = _rolePermissions[primaryRole]?[module];
      if (perm != null) return perm;
    }
    // Check all roles, return highest permission
    PermissionLevel maxPerm = PermissionLevel.none;
    for (final role in roles) {
      final perm = _rolePermissions[role]?[module] ?? PermissionLevel.none;
      if (perm.index > maxPerm.index) maxPerm = perm;
    }
    return maxPerm;
  }

  bool canView(ManagerModule module) => getPermission(module).canView;
  bool canEdit(ManagerModule module) => getPermission(module).canEdit;
  bool canManage(ManagerModule module) => getPermission(module).canManage;

  bool get isAdmin => roles.contains(ManagerRole.admin);
  bool get isProjectManager => roles.contains(ManagerRole.projectManager);
  bool get isHR => roles.contains(ManagerRole.hr);
  bool get isAccountant => roles.contains(ManagerRole.accountant);
}

/// Controller for Manager Hub with RBAC
class ManagerHubController extends GetxController {
  final TenderController _tenderCtrl = Get.find<TenderController>();

  // Current user's roles
  final _userRoles = Rxn<ManagerUserRoles>();

  // Company team members with roles
  final teamMembers = <ManagerUserRoles>[].obs;

  // Loading state
  final loading = false.obs;

  ManagerUserRoles? get userRoles => _userRoles.value;

  @override
  void onInit() {
    super.onInit();
    _loadCurrentUserRoles();
    _loadTeamMembers();
  }

  Future<void> _loadCurrentUserRoles() async {
    try {
      loading.value = true;
      // In real app, fetch from API /company/team or /users/profile
      // For now, default to admin for company owner
      final profile = _tenderCtrl.profile.value;
      if (profile != null) {
        _userRoles.value = ManagerUserRoles(
          userId: profile['id']?.toString() ?? profile['userId']?.toString() ?? '',
          userName: profile['name']?.toString() ?? 'Company Owner',
          email: profile['email']?.toString() ?? '',
          roles: [ManagerRole.admin],
          primaryRole: ManagerRole.admin,
        );
      }
    } catch (e) {
      AppLog.e('MANAGER_HUB', 'Failed to load user roles: $e');
    } finally {
      loading.value = false;
    }
  }

  Future<void> _loadTeamMembers() async {
    try {
      // Fetch from API: /company/team
      // For now, use dummy data
      teamMembers.value = [
        ManagerUserRoles(
          userId: 'user-1',
          userName: 'Rajesh Kumar',
          email: 'rajesh@company.com',
          roles: [ManagerRole.projectManager],
          primaryRole: ManagerRole.projectManager,
        ),
        ManagerUserRoles(
          userId: 'user-2',
          userName: 'Priya Sharma',
          email: 'priya@company.com',
          roles: [ManagerRole.hr],
          primaryRole: ManagerRole.hr,
        ),
        ManagerUserRoles(
          userId: 'user-3',
          userName: 'Amit Patel',
          email: 'amit@company.com',
          roles: [ManagerRole.accountant],
          primaryRole: ManagerRole.accountant,
        ),
        ManagerUserRoles(
          userId: 'user-4',
          userName: 'Sneha Reddy',
          email: 'sneha@company.com',
          roles: [ManagerRole.editor],
          primaryRole: ManagerRole.editor,
        ),
      ];
    } catch (e) {
      AppLog.e('MANAGER_HUB', 'Failed to load team members: $e');
    }
  }

  /// Check if current user can access a module
  bool canAccess(ManagerModule module, {bool edit = false}) {
    if (userRoles == null) return false;
    return edit ? userRoles!.canEdit(module) : userRoles!.canView(module);
  }

  /// Check if current user can manage a module (full access)
  bool canManage(ManagerModule module) => userRoles?.canManage(module) ?? false;

  /// Get permission level for a module
  PermissionLevel getModulePermission(ManagerModule module) =>
      userRoles?.getPermission(module) ?? PermissionLevel.none;

  /// Update a team member's roles
  Future<void> updateMemberRoles(String userId, List<ManagerRole> newRoles) async {
    try {
      final idx = teamMembers.indexWhere((m) => m.userId == userId);
      if (idx != -1) {
        final old = teamMembers[idx];
        teamMembers[idx] = ManagerUserRoles(
          userId: old.userId,
          userName: old.userName,
          email: old.email,
          roles: newRoles,
          primaryRole: newRoles.isNotEmpty ? newRoles.first : null,
        );
        // TODO: Call API to update roles on backend
        // await _api.updateUserRoles(userId, newRoles.map((e) => e.name).toList());
      }
    } catch (e) {
      AppLog.e('MANAGER_HUB', 'Failed to update member roles: $e');
    }
  }

  /// Assign primary role to member
  Future<void> assignPrimaryRole(String userId, ManagerRole role) async {
    try {
      final idx = teamMembers.indexWhere((m) => m.userId == userId);
      if (idx != -1) {
        final old = teamMembers[idx];
        if (!old.roles.contains(role)) {
          final newRoles = [role, ...old.roles.where((r) => r != role)];
          teamMembers[idx] = ManagerUserRoles(
            userId: old.userId,
            userName: old.userName,
            email: old.email,
            roles: newRoles,
            primaryRole: role,
          );
        } else {
          teamMembers[idx] = ManagerUserRoles(
            userId: old.userId,
            userName: old.userName,
            email: old.email,
            roles: old.roles,
            primaryRole: role,
          );
        }
        // TODO: Call API
      }
    } catch (e) {
      AppLog.e('MANAGER_HUB', 'Failed to assign primary role: $e');
    }
  }

  /// Remove member from company
  Future<void> removeMember(String userId) async {
    teamMembers.removeWhere((m) => m.userId == userId);
    // TODO: Call API
  }

  // Quick stats
  int get totalTenders => _tenderCtrl.tenders.length;
  int get openTenders => _tenderCtrl.countByFilter('open');
  int get awardedTenders => _tenderCtrl.countByFilter('awarded');
  int get totalBids => _tenderCtrl.totalBidsCount;
  int get awardRate => totalTenders > 0 ? ((awardedTenders / totalTenders) * 100).round() : 0;
}

/// Main Manager Hub View with Role-Based Access Control
class CompanyManagerTabView extends StatelessWidget {
  final VoidCallback onNavigateToWork;

  const CompanyManagerTabView({super.key, required this.onNavigateToWork});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.put(ManagerHubController());

    return Obx(() {
      if (ctrl.loading.value) {
        return const Center(child: CircularProgressIndicator());
      }

      return RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          await ctrl._loadCurrentUserRoles();
          await ctrl._loadTeamMembers();
          await ctrl._tenderCtrl.loadAll();
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildHeader(ctrl),
            const SizedBox(height: 16),
            _buildModuleAccessCards(ctrl),
            const SizedBox(height: 24),
            _buildTenderPerformance(ctrl),
            const SizedBox(height: 16),
            _buildTeamManagement(ctrl),
            const SizedBox(height: 16),
            _buildCompanyProfile(ctrl),
          ],
        ),
      );
    });
  }

  Widget _buildHeader(ManagerHubController ctrl) {
    final user = ctrl.userRoles;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    'Manager Hub',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.dark,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (user != null) ...[
                    _roleChip(user.primaryRole ?? user.roles.first),
                  ],
                ],
              ),
              const SizedBox(height: 2),
              Text(
                user != null
                    ? '${user.userName} · ${user.email}'
                    : 'Tenders, hiring, projects, accounts & settings',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13.5, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.successSoft,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.bolt_rounded, size: 13, color: AppColors.success),
              SizedBox(width: 3),
              Text(
                'Live',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppColors.success),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _roleChip(ManagerRole role) => _buildRoleChip(role);

  /// Module Access Cards - Only shows modules user has access to
  Widget _buildModuleAccessCards(ManagerHubController ctrl) {
    final modules = [
      _ModuleConfig(
        module: ManagerModule.hiring,
        title: 'Hiring',
        subtitle: 'Jobs, applicants, interviews',
        icon: Icons.work_rounded,
        color: const Color(0xFF079455),
        badgeColor: const Color(0xFF079455),
        onTap: () => Get.toNamed('/hiring'),
      ),
      _ModuleConfig(
        module: ManagerModule.projects,
        title: 'Projects',
        subtitle: 'Sites, attendance, inventory',
        icon: Icons.construction_rounded,
        color: const Color(0xFF175CD3),
        badgeColor: const Color(0xFF175CD3),
        onTap: () => Get.toNamed('/projects'),
      ),
      _ModuleConfig(
        module: ManagerModule.accounts,
        title: 'Accounts',
        subtitle: 'Cashbook, payments, bills',
        icon: Icons.account_balance_rounded,
        color: const Color(0xFFF79009),
        badgeColor: const Color(0xFFF79009),
        onTap: () => Get.toNamed('/accounts'),
      ),
      _ModuleConfig(
        module: ManagerModule.settings,
        title: 'Settings',
        subtitle: 'Team, roles, integrations',
        icon: Icons.settings_rounded,
        color: AppColors.primary,
        badgeColor: AppColors.primary,
        onTap: () => Get.toNamed('/settings'),
      ),
    ];

    // Filter modules by user permission
    final accessibleModules = modules.where((m) => ctrl.canAccess(m.module)).toList();

    if (accessibleModules.isEmpty) {
      return _buildNoAccessCard();
    }

    return LayoutBuilder(
      builder: (_, constraints) {
        final cardWidth = constraints.maxWidth < 340
            ? constraints.maxWidth
            : (constraints.maxWidth - 12) / 2;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: accessibleModules.map((m) {
            final perm = ctrl.getModulePermission(m.module);
            final isReadOnly = perm == PermissionLevel.view;
            return SizedBox(
              width: cardWidth,
              child: _moduleCard(m, isReadOnly: isReadOnly, onTap: m.onTap),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildNoAccessCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        children: [
          Icon(Icons.lock_outline_rounded, size: 48, color: AppColors.textMuted),
          SizedBox(height: 12),
          Text(
            'No Module Access',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.dark),
          ),
          SizedBox(height: 4),
          Text(
            'Contact your administrator to get access to modules.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _moduleCard(_ModuleConfig config, {required bool isReadOnly, required VoidCallback onTap}) {
    final dark = Color.lerp(config.color, Colors.black, 0.45)!;
    final mid = Color.lerp(config.color, Colors.black, 0.2)!;

    return Container(
      height: 146,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: dark.withValues(alpha: 0.22),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: isReadOnly ? null : onTap,
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: isReadOnly
                          ? [dark.withValues(alpha: 0.5), mid.withValues(alpha: 0.5), config.color.withValues(alpha: 0.5)]
                          : [dark, mid, config.color],
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (rect) => const LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [Color(0x00000000), Color(0x55000000), Color(0xFF000000)],
                  ).createShader(rect),
                  child: Image.asset(
                    'assets/manager/companyProj.png',
                    fit: BoxFit.cover,
                    alignment: Alignment.centerRight,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: isReadOnly ? 0.15 : 0.22),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isReadOnly) ...[
                                Icon(Icons.lock_rounded, size: 10, color: Colors.white70),
                                const SizedBox(width: 3),
                              ],
                              Text(
                                isReadOnly ? 'View Only' : 'Full Access',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            _moduleShortName(config.module),
                            style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      config.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      config.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                    if (isReadOnly) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Request edit access from Admin',
                        style: const TextStyle(color: Colors.white70, fontSize: 10.5),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _moduleShortName(ManagerModule module) {
    switch (module) {
      case ManagerModule.hiring:
        return 'HR';
      case ManagerModule.projects:
        return 'PM';
      case ManagerModule.accounts:
        return 'FIN';
      case ManagerModule.settings:
        return 'SYS';
      case ManagerModule.home:
        return 'HOME';
    }
  }

  /// Tender Performance Section
  Widget _buildTenderPerformance(ManagerHubController ctrl) {
    if (!ctrl.canAccess(ManagerModule.projects)) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Tender Performance',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.dark),
            ),
            Text('Realtime insights', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          ],
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (_, constraints) {
            final cardWidth = constraints.maxWidth < 340
                ? constraints.maxWidth
                : (constraints.maxWidth - 12) / 2;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: cardWidth,
                  child: _metricCard(
                    label: 'Award Rate',
                    value: '${ctrl.awardRate}%',
                    subtext: '${ctrl.awardedTenders} awarded',
                    icon: Icons.check_circle_rounded,
                    color: AppColors.success,
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: _metricCard(
                    label: 'Open Packages',
                    value: '${ctrl.openTenders}',
                    subtext: '${ctrl.totalTenders - ctrl.openTenders} closed',
                    icon: Icons.work_history_rounded,
                    color: AppColors.primary,
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: _metricCard(
                    label: 'Total Bids',
                    value: '${ctrl.totalBids}',
                    subtext: 'From contractors',
                    icon: Icons.assignment_rounded,
                    color: const Color(0xFF6366F1),
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: _metricCard(
                    label: 'Active Tenders',
                    value: '${ctrl.totalTenders}',
                    subtext: 'All packages',
                    icon: Icons.folder_rounded,
                    color: const Color(0xFFF79009),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  /// Team Management Section - Role Assignment
  Widget _buildTeamManagement(ManagerHubController ctrl) {
    if (!ctrl.canManage(ManagerModule.settings)) {
      return _buildTeamViewOnly(ctrl);
    }

    return SectionCard(
      title: 'Team & Role Management',
      hint: '${ctrl.teamMembers.length} members · Assign roles per module',
      trailing: TextButton.icon(
        onPressed: () => _showInviteMemberSheet(ctrl),
        icon: const Icon(Icons.person_add_rounded, size: 16),
        label: const Text('Invite'),
        style: TextButton.styleFrom(foregroundColor: AppColors.primary),
      ),
      child: Obx(() {
        if (ctrl.teamMembers.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: Text('No team members yet', style: TextStyle(color: AppColors.textMuted))),
          );
        }
        return Column(
          children: ctrl.teamMembers.map((member) => _buildTeamMemberTile(ctrl, member)).toList(),
        );
      }),
    );
  }

  Widget _buildTeamViewOnly(ManagerHubController ctrl) {
    return SectionCard(
      title: 'Team Members',
      hint: '${ctrl.teamMembers.length} members',
      child: Obx(() {
        if (ctrl.teamMembers.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: Text('No team members', style: TextStyle(color: AppColors.textMuted))),
          );
        }
        return Column(
          children: ctrl.teamMembers.map((member) => _buildTeamMemberTileViewOnly(member)).toList(),
        );
      }),
    );
  }

  Widget _buildTeamMemberTile(ManagerHubController ctrl, ManagerUserRoles member) {
    final isCurrentUser = member.userId == ctrl.userRoles?.userId;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.primarySoft,
            child: Text(
              member.userName.isNotEmpty ? member.userName[0].toUpperCase() : '?',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.primary),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      member.userName,
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.dark),
                    ),
                    if (isCurrentUser) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'You',
                          style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: AppColors.primary),
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  member.email,
                  style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: member.roles.map((r) => _roleChip(r)).toList(),
                ),
              ],
            ),
          ),
          PopupMenuButton<ManagerRole>(
            icon: const Icon(Icons.more_vert_rounded, color: AppColors.textMuted),
            onSelected: (role) => ctrl.assignPrimaryRole(member.userId, role),
            itemBuilder: (_) => ManagerRole.values
                .where((r) => r != ManagerRole.viewer) // Viewer not assignable as primary
                .map((r) => PopupMenuItem(
                      value: r,
                      child: Row(
                        children: [
                          _roleChip(r),
                          const SizedBox(width: 8),
                          Text(r.name.firstUpper),
                        ],
                      ),
                    ))
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildTeamMemberTileViewOnly(ManagerUserRoles member) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.primarySoft,
            child: Text(
              member.userName.isNotEmpty ? member.userName[0].toUpperCase() : '?',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.primary),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.userName,
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.dark),
                ),
                Text(member.email, style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: member.roles.map((r) => _roleChip(r)).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showInviteMemberSheet(ManagerHubController ctrl) {
    final emailCtrl = TextEditingController();
    ManagerRole selectedRole = ManagerRole.viewer;

    showPortalSheet(
      Get.context!,
      title: 'Invite Team Member',
      subtitle: 'Assign initial role (can change later)',
      builder: (ctx) => StatefulBuilder(
        builder: (_, setState) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email Address',
                hintText: 'colleague@company.com',
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Initial Role', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.dark)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [ManagerRole.viewer, ManagerRole.editor, ManagerRole.projectManager, ManagerRole.hr, ManagerRole.accountant]
                  .map((r) => ChoiceChip(
                        label: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _roleChip(r),
                            const SizedBox(width: 6),
                            Text(r.name.firstUpper),
                          ],
                        ),
                        selected: selectedRole == r,
                        onSelected: (_) => setState(() => selectedRole = r),
                        selectedColor: AppColors.primarySoft,
                        labelStyle: TextStyle(
                          color: selectedRole == r ? AppColors.primary : AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  final email = emailCtrl.text.trim();
                  if (email.isEmpty || !email.contains('@')) return;
                  Navigator.pop(ctx);
                  // TODO: Call API to invite user
                  // For now add locally
                  ctrl.teamMembers.add(ManagerUserRoles(
                    userId: 'invited-${DateTime.now().millisecondsSinceEpoch}',
                    userName: email.split('@').first,
                    email: email,
                    roles: [selectedRole],
                    primaryRole: selectedRole,
                  ));
                  Get.snackbar('Invited', '$email invited as ${selectedRole.name.firstUpper}', snackPosition: SnackPosition.BOTTOM);
                },
                child: const Text('Send Invite'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Company Profile Section
  Widget _buildCompanyProfile(ManagerHubController ctrl) {
    final profile = ctrl._tenderCtrl.profile.value;

    return SectionCard(
      title: 'Company Profile',
      hint: 'Verification status & details',
      trailing: TextButton(
        onPressed: () => Get.to(() => CompanyProfileFormView(profile: profile, isInitialSetup: false)),
        child: const Text('Edit', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.successSoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.verified_user_rounded, color: AppColors.success, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile?['name']?.toString() ?? 'Company Profile',
                  style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: AppColors.dark),
                ),
                const SizedBox(height: 2),
                Text(
                  'Auto-approved for tender creation, hiring & subcontractor management',
                  style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                ),
                if (profile != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'GSTIN: ${profile['gstin']?.toString() ?? 'Not set'} · PAN: ${profile['pan']?.toString() ?? 'Not set'}',
                    style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _metricCard({
    required String label,
    required String value,
    required String subtext,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: color)),
          const SizedBox(height: 2),
          Text(subtext, style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
        ],
      ),
    );
  }
}

// Helper classes
class _RoleChipConfig {
  final String label;
  final Color color;
  final Color bgColor;
  final IconData icon;

  _RoleChipConfig(this.label, this.color, this.bgColor, this.icon);
}

class _ModuleConfig {
  final ManagerModule module;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color badgeColor;
  final VoidCallback onTap;

  _ModuleConfig({
    required this.module,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.badgeColor,
    required this.onTap,
  });
}

extension StringExtension on String {
  String get firstUpper => isEmpty ? this : '${this[0].toUpperCase()}${substring(1)}';
}

/// Top-level role chip builder to avoid scoping issues in closures
Widget _buildRoleChip(ManagerRole role) {
  final config = _buildRoleChipConfig(role);
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: config.bgColor,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(config.icon, size: 12, color: config.color),
        const SizedBox(width: 4),
        Text(
          config.label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: config.color,
          ),
        ),
      ],
    ),
  );
}

_RoleChipConfig _buildRoleChipConfig(ManagerRole role) {
  switch (role) {
    case ManagerRole.admin:
      return _RoleChipConfig('Admin', AppColors.primary, AppColors.primarySoft, Icons.admin_panel_settings_rounded);
    case ManagerRole.projectManager:
      return _RoleChipConfig('Project Mgr', AppColors.success, AppColors.successSoft, Icons.construction_rounded);
    case ManagerRole.hr:
      return _RoleChipConfig('HR', AppColors.warning, AppColors.warningSoft, Icons.people_rounded);
    case ManagerRole.accountant:
      return _RoleChipConfig('Accountant', AppColors.info, AppColors.infoSoft, Icons.account_balance_rounded);
    case ManagerRole.editor:
      return _RoleChipConfig('Editor', const Color(0xFF6366F1), const Color(0xFFE0E7FF), Icons.edit_rounded);
    case ManagerRole.viewer:
      return _RoleChipConfig('Viewer', AppColors.textMuted, const Color(0xFFF3F4F6), Icons.visibility_rounded);
  }
}