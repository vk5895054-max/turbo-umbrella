import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import '../../core/widgets/portal_widgets.dart';
import 'company_manager_tab_view.dart';

/// Team & Role Management card.
/// Admins (settings = full access) can invite members and change roles.
/// Everyone else sees a read-only member list.
class TeamManagementSection extends StatelessWidget {
  const TeamManagementSection({super.key});

  static const _invitableRoles = [
    ManagerRole.viewer,
    ManagerRole.editor,
    ManagerRole.projectManager,
    ManagerRole.hr,
    ManagerRole.accountant,
  ];

  static String _roleLabel(ManagerRole r) {
    switch (r) {
      case ManagerRole.projectManager:
        return 'Project Manager';
      case ManagerRole.hr:
        return 'HR';
      default:
        return r.name.firstUpper;
    }
  }

  @override
  Widget build(BuildContext context) {
    final hub = Get.isRegistered<ManagerHubController>()
        ? Get.find<ManagerHubController>()
        : Get.put(ManagerHubController());

    return Obx(() {
      final canManage = hub.canManage(ManagerModule.settings);
      final members = hub.teamMembers;

      return SectionCard(
        title: canManage ? 'Team & Role Management' : 'Team Members',
        hint: canManage
            ? '${members.length} members · Assign roles per module'
            : '${members.length} members',
        trailing: canManage
            ? TextButton.icon(
                onPressed: () => _showInviteMemberSheet(context, hub),
                icon: const Icon(Icons.person_add_rounded, size: 16),
                label: const Text('Invite'),
                style: TextButton.styleFrom(foregroundColor: AppColors.primary),
              )
            : null,
        child: members.isEmpty
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text('No team members yet',
                      style: TextStyle(color: AppColors.textMuted)),
                ),
              )
            : Column(
                children: members
                    .map((m) => _memberTile(hub, m, canManage))
                    .toList(),
              ),
      );
    });
  }

  Widget _memberTile(
      ManagerHubController hub, ManagerUserRoles member, bool canManage) {
    final isCurrentUser = member.userId == hub.userRoles?.userId;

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
              style: const TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.primary),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        member.userName,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.dark),
                      ),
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
                          style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary),
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  member.email,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: member.roles.map((r) => buildRoleChip(r)).toList(),
                ),
              ],
            ),
          ),
          if (canManage)
            PopupMenuButton<ManagerRole>(
              icon: const Icon(Icons.more_vert_rounded, color: AppColors.textMuted),
              tooltip: 'Set primary role',
              onSelected: (role) => hub.assignPrimaryRole(member.userId, role),
              itemBuilder: (_) => ManagerRole.values
                  .where((r) => r != ManagerRole.viewer)
                  .map((r) => PopupMenuItem(
                        value: r,
                        child: Row(
                          children: [
                            buildRoleChip(r),
                            const SizedBox(width: 8),
                            Text(_roleLabel(r)),
                          ],
                        ),
                      ))
                  .toList(),
            ),
        ],
      ),
    );
  }


  void _showInviteMemberSheet(BuildContext context, ManagerHubController hub) {
    final emailCtrl = TextEditingController();
    ManagerRole selectedRole = ManagerRole.viewer;

    showPortalSheet(
      context,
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
            const Text('Initial Role',
                style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.dark)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _invitableRoles
                  .map((r) => ChoiceChip(
                        label: Text(_roleLabel(r)),
                        selected: selectedRole == r,
                        onSelected: (_) => setState(() => selectedRole = r),
                        selectedColor: AppColors.primarySoft,
                        labelStyle: TextStyle(
                          color: selectedRole == r
                              ? AppColors.primary
                              : AppColors.textSecondary,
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
                  if (email.isEmpty || !email.contains('@')) {
                    Get.snackbar('Invalid email', 'Enter a valid email address',
                        snackPosition: SnackPosition.BOTTOM);
                    return;
                  }
                  Navigator.pop(ctx);
                  // TODO: call the invite API. For now the member is added locally.
                  hub.teamMembers.add(ManagerUserRoles(
                    userId: 'invited-${DateTime.now().millisecondsSinceEpoch}',
                    userName: email.split('@').first,
                    email: email,
                    roles: [selectedRole],
                    primaryRole: selectedRole,
                  ));
                  Get.snackbar('Invited', '$email invited as ${_roleLabel(selectedRole)}',
                      snackPosition: SnackPosition.BOTTOM);
                },
                child: const Text('Send Invite'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget buildRoleChip(ManagerRole role) {
  final config = _roleChipConfig(role);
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

class _RoleChipConfig {
  final String label;
  final Color color;
  final Color bgColor;
  final IconData icon;

  const _RoleChipConfig(this.label, this.color, this.bgColor, this.icon);
}

_RoleChipConfig _roleChipConfig(ManagerRole role) {
  switch (role) {
    case ManagerRole.admin:
      return const _RoleChipConfig('Admin', AppColors.primary,
          AppColors.primarySoft, Icons.admin_panel_settings_rounded);
    case ManagerRole.projectManager:
      return const _RoleChipConfig('Project Mgr', AppColors.success,
          AppColors.successSoft, Icons.construction_rounded);
    case ManagerRole.hr:
      return const _RoleChipConfig('HR', AppColors.warning,
          AppColors.warningSoft, Icons.people_rounded);
    case ManagerRole.accountant:
      return const _RoleChipConfig('Accountant', AppColors.info,
          AppColors.infoSoft, Icons.account_balance_rounded);
    case ManagerRole.editor:
      return const _RoleChipConfig('Editor', Color(0xFF6366F1),
          Color(0xFFE0E7FF), Icons.edit_rounded);
    case ManagerRole.viewer:
      return const _RoleChipConfig('Viewer', AppColors.textMuted,
          Color(0xFFF3F4F6), Icons.visibility_rounded);
  }
}