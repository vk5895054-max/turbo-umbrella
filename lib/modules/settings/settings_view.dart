import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/portal_widgets.dart';
import '../manager/company_manager_tab_view.dart';
import '../manager/supervisor_management_view.dart';
import '../profile/company_profile_form_view.dart';
import '../projects/projects_controller.dart';
import '../tenders/tender_controller.dart';
import 'settings_controller.dart';

class SettingsView extends StatelessWidget {
  final VoidCallback onNavigateToHiring;

  const SettingsView({
    super.key,
    required this.onNavigateToHiring,
  });

  void _openEditProfileSheet(BuildContext context, SettingsController ctrl, ProjectsController projCtrl) {
    final p = ctrl.profile;
    final nameCtrl = TextEditingController(text: (p['name'] ?? '').toString());
    final roleCtrl = TextEditingController(text: (p['role'] ?? '').toString());
    final compCtrl = TextEditingController(text: (p['company'] ?? '').toString());
    final emailCtrl = TextEditingController(text: (p['email'] ?? '').toString());
    final phoneCtrl = TextEditingController(text: (p['phone'] ?? '').toString());
    var siteId = (p['siteId'] ?? 'skyview-towers').toString();

    showPortalSheet(
      context,
      title: 'Edit profile',
      subtitle: 'Update your account & company details',
      builder: (ctx) => StatefulBuilder(
        builder: (_, setS) => Column(
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Full name', isDense: true)),
            const SizedBox(height: 10),
            TextField(controller: roleCtrl, decoration: const InputDecoration(labelText: 'Role', isDense: true)),
            const SizedBox(height: 10),
            TextField(controller: compCtrl, decoration: const InputDecoration(labelText: 'Company', isDense: true)),
            const SizedBox(height: 10),
            TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'Email', isDense: true)),
            const SizedBox(height: 10),
            TextField(controller: phoneCtrl, decoration: const InputDecoration(labelText: 'Phone', isDense: true)),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: projCtrl.sites.any((s) => s['id'] == siteId) ? siteId : null,
              decoration: const InputDecoration(labelText: 'Primary site', isDense: true),
              items: projCtrl.sites
                  .map((s) => DropdownMenuItem(value: s['id'].toString(), child: Text(s['name'].toString())))
                  .toList(),
              onChanged: (v) => setS(() => siteId = v ?? siteId),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  Navigator.pop(ctx);
                  await ctrl.updateProfile({
                    'name': nameCtrl.text.trim(),
                    'role': roleCtrl.text.trim(),
                    'company': compCtrl.text.trim(),
                    'email': emailCtrl.text.trim(),
                    'phone': phoneCtrl.text.trim(),
                    'siteId': siteId,
                  });
                },
                child: const Text('Save changes'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openSingleFieldSheet(
    BuildContext context,
    SettingsController ctrl, {
    required String title,
    required String label,
    required String initialValue,
    required String fieldKey,
    TextInputType keyboardType = TextInputType.text,
  }) {
    final textCtrl = TextEditingController(text: initialValue);

    showPortalSheet(
      context,
      title: title,
      subtitle: 'Update your account contact details',
      builder: (ctx) => Column(
        children: [
          TextField(
            controller: textCtrl,
            keyboardType: keyboardType,
            decoration: InputDecoration(labelText: label, isDense: true),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () async {
                final val = textCtrl.text.trim();
                if (val.isEmpty) return;
                Navigator.pop(ctx);
                await ctrl.updateProfile({fieldKey: val});
              },
              child: const Text('Save'),
            ),
          ),
        ],
      ),
    );
  }

  void _openChangePasswordSheet(BuildContext context, SettingsController ctrl) {
    final curCtrl = TextEditingController();
    final nextCtrl = TextEditingController();
    final confCtrl = TextEditingController();

    showPortalSheet(
      context,
      title: 'Change password',
      subtitle: 'Use at least 8 characters',
      builder: (ctx) => Column(
        children: [
          TextField(controller: curCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Current password', isDense: true)),
          const SizedBox(height: 10),
          TextField(controller: nextCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'New password', isDense: true)),
          const SizedBox(height: 10),
          TextField(controller: confCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Confirm new password', isDense: true)),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () async {
                if (nextCtrl.text.length < 8 || nextCtrl.text != confCtrl.text) {
                  Get.snackbar('Invalid Password', 'Ensure passwords match and are at least 8 characters.', snackPosition: SnackPosition.BOTTOM);
                  return;
                }
                Navigator.pop(ctx);
                await ctrl.changePassword(curCtrl.text, nextCtrl.text);
              },
              child: const Text('Update password'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.isRegistered<SettingsController>()
        ? Get.find<SettingsController>()
        : Get.put(SettingsController());
    final projCtrl = Get.find<ProjectsController>();
    final tenderCtrl = Get.find<TenderController>();

    return Obx(() {
      final p = ctrl.profile;
      final s = ctrl.settings;
      final name = (p['name'] ?? 'Alex Rivera').toString();
      final company = (p['company'] ?? 'BuildHire Construction').toString();
      final email = (p['email'] ?? 'alex@buildhire.in').toString();
      final phone = (p['phone'] ?? '+91 98200 11223').toString();
      final primarySite = projCtrl.sites.firstWhereOrNull((st) => st['id'] == p['siteId']);

      return Scaffold(
        backgroundColor: AppColors.background,
        body: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            const Text('Settings', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.dark)),
            const Text('Account, company, manager hub and preferences', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
            const SizedBox(height: 12),

            // Profile Card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(AppFormatters.initials(name),
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Colors.white)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 2),
                            StatusPill.tone('Full admin', 'gray'),
                            const SizedBox(height: 2),
                            Text(company, style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _openEditProfileSheet(context, ctrl, projCtrl),
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  Row(
                    children: [
                      const Icon(Icons.mail_outline, size: 15, color: AppColors.textMuted),
                      const SizedBox(width: 8),
                      Text(email, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.phone_outlined, size: 15, color: AppColors.textMuted),
                      const SizedBox(width: 8),
                      Text(phone, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    ],
                  ),
                  if (primarySite != null) ...[
                    const Divider(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('PRIMARY SITE', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: AppColors.textMuted)),
                            Text(primarySite['name'].toString(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text('SITE MANAGER', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: AppColors.textMuted)),
                            Text((primarySite['manager'] ?? '').toString(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Operations & Manager Hub Shortcut (preserves existing features!)
            SectionCard(
              title: 'Company & Manager Operations',
              child: Column(
                children: [
                  Material(
                    color: Colors.transparent,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(backgroundColor: AppColors.successSoft, child: Icon(Icons.engineering_outlined, color: AppColors.success)),
                      title: const Text('Manager Hub', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                      subtitle: const Text('Tender bids, performance & operations', style: TextStyle(fontSize: 11)),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Get.to(
                        () => Scaffold(
                          appBar: AppBar(title: const Text('Manager Hub')),
                          body: CompanyManagerTabView(onNavigateToWork: onNavigateToHiring),
                        ),
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  Material(
                    color: Colors.transparent,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(backgroundColor: AppColors.successSoft, child: Icon(Icons.engineering_outlined, color: AppColors.success)),
                      title: const Text('Supervisor Operations Hub', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                      subtitle: const Text('Attendance, salary payouts & EOD DPR reports', style: TextStyle(fontSize: 11)),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Get.to(() => const SupervisorManagementView()),
                    ),
                  ),
                  const Divider(height: 1),
                  Material(
                    color: Colors.transparent,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(backgroundColor: AppColors.infoSoft, child: Icon(Icons.business_outlined, color: AppColors.info)),
                      title: const Text('Company Business Profile (KYC / GST)', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                      subtitle: const Text('Edit GST, PAN, registration & operational areas', style: TextStyle(fontSize: 11)),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Get.to(
                        () => CompanyProfileFormView(
                          profile: tenderCtrl.profile.value,
                          isInitialSetup: false,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),



            // Account Settings
            SectionCard(
              title: 'Account settings',
              child: Column(
                children: [
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.mail_outline_rounded, size: 20),
                    title: const Text('Change email', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _openSingleFieldSheet(
                      context,
                      ctrl,
                      title: 'Change email',
                      label: 'Email',
                      initialValue: email,
                      fieldKey: 'email',
                      keyboardType: TextInputType.emailAddress,
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.phone_outlined, size: 20),
                    title: const Text('Change phone number', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _openSingleFieldSheet(
                      context,
                      ctrl,
                      title: 'Change phone number',
                      label: 'Phone number',
                      initialValue: phone,
                      fieldKey: 'phone',
                      keyboardType: TextInputType.phone,
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.lock_outline_rounded, size: 20),
                    title: const Text('Change or update password', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _openChangePasswordSheet(context, ctrl),
                  ),
                ],
              ),
            ),

            // Quick Access Roles (matches HTML SettingsScreen)
            SectionCard(
              title: 'Quick access',
              child: Column(
                children: [
                  _roleRow('Viewer', 'gray', 'Can view: Home, Hiring, Projects, Accounts, Settings'),
                  const Divider(height: 12),
                  _roleRow('Editor', 'blue', 'Can edit: Home, Hiring, Projects, Accounts, Settings'),
                  const Divider(height: 12),
                  _roleRow('Admin', 'primary', 'Full access: Home, Hiring, Projects, Accounts, Settings'),
                ],
              ),
            ),

            // Notifications
            SectionCard(
              title: 'Notifications',
              child: Column(
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Urgent alerts', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    subtitle: const Text('Safety, stock and payment issues that need action', style: TextStyle(fontSize: 11)),
                    value: s['urgentAlerts'] == true,
                    onChanged: (_) => ctrl.toggleSetting('urgentAlerts'),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('App notifications', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    subtitle: const Text('Applicants, messages and site activity in the app', style: TextStyle(fontSize: 11)),
                    value: s['appNotifications'] == true,
                    onChanged: (_) => ctrl.toggleSetting('appNotifications'),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('WhatsApp notifications', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    subtitle: const Text('Job and site updates sent on WhatsApp', style: TextStyle(fontSize: 11)),
                    value: s['whatsappNotifications'] == true,
                    onChanged: (_) => ctrl.toggleSetting('whatsappNotifications'),
                  ),
                ],
              ),
            ),

            // App Preferences
            SectionCard(
              title: 'App preferences',
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Language', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      DropdownButton<String>(
                        value: (s['language'] ?? 'English').toString(),
                        items: const ['English', 'हिंदी', 'मराठी']
                            .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) ctrl.updatePreference('language', v);
                        },
                      ),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Theme mode', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      DropdownButton<String>(
                        value: (s['themeMode'] ?? 'system').toString(),
                        items: const [
                          DropdownMenuItem(value: 'system', child: Text('System')),
                          DropdownMenuItem(value: 'light', child: Text('Light')),
                          DropdownMenuItem(value: 'dark', child: Text('Dark')),
                        ],
                        onChanged: (v) {
                          if (v != null) ctrl.updatePreference('themeMode', v);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Support & Legal
            SectionCard(
              title: 'Support & legal',
              child: Column(
                children: [
                  _legalTile(context, 'Help centre', 'Guides, contact and common questions',
                      'Need a hand with attendance, wages, cashbook or hiring? Write to support@buildhire.in and we reply within a working day.'),
                  _legalTile(context, 'About', 'BuildHire · Infyle Company Portal',
                      'BuildHire is a site-management workspace for contractors, hiring, site operations, accounts and reporting.'),
                  _legalTile(context, 'Privacy policy', 'How your data is handled',
                      'Data is stored securely and synced according to your API configuration.'),
                  _legalTile(context, 'Copyright policy', 'Content and branding usage',
                      '© 2026 BuildHire / Infyle Company Portal.'),
                ],
              ),
            ),

            // Danger Zone
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.error.withValues(alpha: 0.4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('DANGER ZONE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.error)),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: ctrl.resetDemoAndReload,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('Reset Demo Data'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                      onPressed: () => Get.defaultDialog(
                        title: 'Delete my account?',
                        middleText: 'This clears your session and restores demo data.',
                        textConfirm: 'Delete account',
                        textCancel: 'Cancel',
                        confirmTextColor: Colors.white,
                        buttonColor: AppColors.error,
                        onConfirm: () {
                          Get.back();
                          ctrl.deleteAccountAndLogout();
                        },
                      ),
                      icon: const Icon(Icons.delete_forever_outlined, size: 18),
                      label: const Text('Delete my account'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      );
    });
  }

  Widget _roleRow(String role, String tone, String desc) {
    return Row(
      children: [
        StatusPill.tone(role, tone),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            desc,
            style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }

  Widget _legalTile(BuildContext context, String title, String subtitle, String body) {
    return Material(
      color: Colors.transparent,
      child: ListTile(
        dense: true,
        contentPadding: EdgeInsets.zero,
        title: Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 10.5)),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => Get.defaultDialog(
          title: title,
          middleText: body,
          textConfirm: 'Close',
          onConfirm: Get.back,
        ),
      ),
    );
  }
}
