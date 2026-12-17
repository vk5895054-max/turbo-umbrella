import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import '../../core/widgets/portal_widgets.dart';
import '../auth/auth_controller.dart';
import 'company_team_controller.dart';

/// Settings tab section backed by the real company team API.
///
/// Company owners/admins get a "Create Role" button that creates a teammate
/// login with phone number + password and assigns the selected role. Every
/// member is listed with their role and can have their role changed or be
/// removed (permission enforced by the backend).
class CompanyTeamSection extends StatefulWidget {
  const CompanyTeamSection({super.key});

  @override
  State<CompanyTeamSection> createState() => _CompanyTeamSectionState();
}

class _CompanyTeamSectionState extends State<CompanyTeamSection> {
  late final CompanyTeamController _ctrl;

  static const _fallbackRoles = <Map<String, dynamic>>[
    {'role': 'admin', 'label': 'Admin'},
    {'role': 'project_manager', 'label': 'Project Manager'},
    {'role': 'accountant', 'label': 'Accountant'},
    {'role': 'hr_recruiter', 'label': 'HR / Recruiter'},
    {'role': 'site_supervisor', 'label': 'Site Supervisor'},
    {'role': 'viewer', 'label': 'Viewer'},
  ];

  @override
  void initState() {
    super.initState();
    _ctrl = Get.isRegistered<CompanyTeamController>()
        ? Get.find<CompanyTeamController>()
        : Get.put(CompanyTeamController());
    // Refresh whenever the settings tab is opened.
    _ctrl.load();
  }

  List<Map<String, dynamic>> get _assignableRoles {
    final source =
        _ctrl.roleCatalog.isNotEmpty ? _ctrl.roleCatalog : _fallbackRoles;
    return source
        .where((r) => r['role'] != null && r['role'].toString() != 'owner')
        .toList();
  }

  Color _roleColor(String role) {
    switch (role) {
      case 'owner':
        return AppColors.primary;
      case 'admin':
        return const Color(0xFF7C3AED);
      case 'project_manager':
        return AppColors.success;
      case 'accountant':
        return AppColors.info;
      case 'hr_recruiter':
        return AppColors.warning;
      case 'site_supervisor':
        return const Color(0xFF0EA5E9);
      default:
        return AppColors.textMuted;
    }
  }

  Map<String, dynamic>? _findRole(
    List<Map<String, dynamic>> roles,
    String key,
  ) {
    for (final r in roles) {
      if (r['role']?.toString() == key) return r;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final loading = _ctrl.loading.value;
      final members = _ctrl.members;
      final canManage = _ctrl.canManage;
      final error = _ctrl.error.value;

      return SectionCard(
        title: 'Roles & Team',
        hint: canManage
            ? '${members.length} member${members.length == 1 ? '' : 's'} · Create logins with phone + password'
            : '${members.length} member${members.length == 1 ? '' : 's'}${error == null ? '' : ' · Only owner/admin can create roles'}',
        trailing: canManage
            ? ElevatedButton.icon(
                onPressed: () => _openCreateRoleSheet(context),
                icon: const Icon(Icons.person_add_alt_1_rounded, size: 16),
                label: const Text('Create Role'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  textStyle: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              )
            : null,
        child: loading && members.isEmpty
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 22),
                child: Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.2),
                  ),
                ),
              )
            : error != null && members.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Column(
                      children: [
                        Text(
                          error,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton(
                          onPressed: _ctrl.load,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  )
                : members.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        child: Center(
                          child: Column(
                            children: [
                              const Icon(
                                Icons.groups_outlined,
                                size: 34,
                                color: AppColors.textMuted,
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'No team members yet',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              if (canManage) ...[
                                const SizedBox(height: 4),
                                const Text(
                                  'Tap "Create Role" to add a teammate login.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      )
                    : Column(
                        children: members
                            .map((m) => _memberTile(context, m, canManage))
                            .toList(),
                      ),
      );
    });
  }

  Widget _memberTile(
    BuildContext context,
    Map<String, dynamic> m,
    bool canManage,
  ) {
    final user = m['user'] is Map
        ? Map<String, dynamic>.from(m['user'] as Map)
        : const <String, dynamic>{};
    final name = (user['fullName'] ?? 'Team member').toString();
    final phone = (user['phone'] ?? '').toString();
    final email = (user['email'] ?? '').toString();
    final roleKey = (m['memberRole'] ?? 'viewer').toString();
    final roleLabel = (m['roleLabel'] ?? _ctrl.roleLabel(roleKey)).toString();
    final disabled = m['status']?.toString() == 'disabled';
    final memberId = m['id']?.toString() ?? '';
    final isCurrentUser =
        memberId.isNotEmpty &&
        m['userId']?.toString() == _ctrl.currentMember['userId']?.toString();
    final color = _roleColor(roleKey);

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
            backgroundColor: color.withValues(alpha: 0.14),
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : '?',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: color,
              ),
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
                        name,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.dark,
                        ),
                      ),
                    ),
                    if (isCurrentUser) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'You',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (phone.isNotEmpty || email.isNotEmpty)
                  Text(
                    [
                      if (phone.isNotEmpty) '+91 $phone',
                      if (email.isNotEmpty) email,
                    ].join(' · '),
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        roleLabel,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: color,
                        ),
                      ),
                    ),
                    if (disabled)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.errorSoft,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'Disabled',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.error,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (canManage && roleKey != 'owner' && memberId.isNotEmpty)
            PopupMenuButton<String>(
              icon: const Icon(
                Icons.more_vert_rounded,
                color: AppColors.textMuted,
              ),
              tooltip: 'Manage role',
              enabled: !_ctrl.saving.value,
              onSelected: (value) {
                if (value == '__remove__') {
                  _confirmRemove(context, memberId, name);
                } else {
                  _ctrl.updateRole(memberId, value);
                }
              },
              itemBuilder: (_) {
                final roles = _assignableRoles;
                return [
                  ...roles.map((r) {
                    final key = r['role'].toString();
                    final label = (r['label'] ?? key).toString();
                    final selected = key == roleKey;
                    return PopupMenuItem<String>(
                      value: key,
                      child: Row(
                        children: [
                          Icon(
                            selected
                                ? Icons.check_circle_rounded
                                : Icons.person_outline_rounded,
                            size: 16,
                            color: selected
                                ? AppColors.primary
                                : AppColors.textMuted,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            label,
                            style: TextStyle(
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  const PopupMenuDivider(),
                  const PopupMenuItem<String>(
                    value: '__remove__',
                    child: Row(
                      children: [
                        Icon(
                          Icons.person_remove_outlined,
                          size: 16,
                          color: AppColors.error,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Remove from team',
                          style: TextStyle(
                            color: AppColors.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ];
              },
            ),
        ],
      ),
    );
  }

  void _confirmRemove(BuildContext context, String memberId, String name) {
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Remove team member?'),
        content: Text(
          '$name will lose access to this company. You can create a new role for them later.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogCtx);
              _ctrl.removeMember(memberId, name);
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }

  void _openCreateRoleSheet(BuildContext context) {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    var obscure = true;
    var busy = false;
    String? formError;

    final roles = _assignableRoles;
    var selectedRole = roles.any((r) => r['role'] == 'viewer')
        ? 'viewer'
        : (roles.isNotEmpty ? roles.first['role'].toString() : 'viewer');

    showPortalSheet(
      context,
      title: 'Create Role',
      subtitle: 'Add a teammate who signs in with phone number + password',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final selectedRoleData = _findRole(roles, selectedRole);
          final resources = selectedRoleData?['resources'];

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: nameCtrl,
                enabled: !busy,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Full name *',
                  hintText: 'e.g. Priya Sharma',
                  prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneCtrl,
                enabled: !busy,
                keyboardType: TextInputType.phone,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(10),
                ],
                decoration: const InputDecoration(
                  labelText: 'Mobile number *',
                  hintText: '9876543210',
                  prefixText: '+91 ',
                  prefixIcon: Icon(Icons.phone_android_rounded, size: 20),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: emailCtrl,
                enabled: !busy,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email (optional)',
                  hintText: 'name@company.com',
                  prefixIcon: Icon(Icons.email_outlined, size: 20),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: passCtrl,
                enabled: !busy,
                obscureText: obscure,
                decoration: InputDecoration(
                  labelText: 'Login password *',
                  hintText: 'At least 6 characters',
                  prefixIcon: const Icon(
                    Icons.lock_outline_rounded,
                    size: 20,
                  ),
                  suffixIcon: IconButton(
                    onPressed: () =>
                        setSheetState(() => obscure = !obscure),
                    icon: Icon(
                      obscure
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 20,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Role *',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.dark,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: roles.map((r) {
                  final key = r['role'].toString();
                  final label = (r['label'] ?? key).toString();
                  final selected = key == selectedRole;
                  final color = _roleColor(key);
                  return ChoiceChip(
                    label: Text(label),
                    selected: selected,
                    onSelected: busy
                        ? null
                        : (_) => setSheetState(() {
                              selectedRole = key;
                              formError = null;
                            }),
                    selectedColor: color.withValues(alpha: 0.16),
                    labelStyle: TextStyle(
                      color: selected ? color : AppColors.textSecondary,
                      fontWeight:
                          selected ? FontWeight.w700 : FontWeight.w600,
                      fontSize: 12.5,
                    ),
                  );
                }).toList(),
              ),
              if (resources is List && resources.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Resources for ${selectedRoleData?['label'] ?? selectedRole}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: resources
                            .whereType<Map>()
                            .map(
                              (res) => Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Text(
                                  (res['label'] ?? '').toString(),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ),
                ),
              ],
              if (formError != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.errorSoft,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.error.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    formError!,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF991B1B),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: busy
                      ? null
                      : () async {
                          final name = nameCtrl.text.trim();
                          final phoneErr =
                              AuthController.validateIndianPhone(
                            phoneCtrl.text,
                          );
                          final phone = AuthController.normalizePhone(
                            phoneCtrl.text,
                          );
                          final email = emailCtrl.text.trim();
                          final password = passCtrl.text;

                          String? err;
                          if (name.length < 2) {
                            err = 'Enter the teammate full name.';
                          } else if (phoneErr != null) {
                            err = phoneErr;
                          } else if (email.isNotEmpty &&
                              !email.contains('@')) {
                            err = 'Enter a valid email or leave it blank.';
                          } else if (password.length < 6) {
                            err = 'Password must be at least 6 characters.';
                          }
                          if (err != null) {
                            setSheetState(() => formError = err);
                            return;
                          }

                          setSheetState(() {
                            busy = true;
                            formError = null;
                          });
                          final apiErr = await _ctrl.createRole(
                            fullName: name,
                            phone: phone,
                            password: password,
                            memberRole: selectedRole,
                            email: email.isEmpty ? null : email,
                          );
                          if (!ctx.mounted) return;
                          if (apiErr == null) {
                            Navigator.pop(ctx);
                          } else {
                            setSheetState(() {
                              busy = false;
                              formError = apiErr;
                            });
                          }
                        },
                  icon: busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_rounded, size: 18),
                  label: Text(busy ? 'Creating role...' : 'Create Role'),
                ),
              ),
              const SizedBox(height: 8),
              const Center(
                child: Text(
                  'The teammate signs in from the login screen with this phone number and password.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
