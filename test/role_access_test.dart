import 'package:flutter_test/flutter_test.dart';

import 'package:companyconstructionandsitemanagement/core/session/role_access.dart';

void main() {
  test(
    'accountant gets Cashbook, Attendance, Inventory, Fleet and Settings',
    () {
      final access = RoleAccess()..role.value = 'accountant';

      expect(access.tabs, [
        AppTab.cashbook,
        AppTab.attendance,
        AppTab.inventory,
        AppTab.fleet,
        AppTab.settings,
      ]);
      expect(access.primaryTab, AppTab.cashbook);
      expect(access.isRestricted, isTrue);
      expect(access.label, 'Accountant');
      expect(access.chipLabel, 'Accountant');
    },
  );

  test('HR gets Job Seeker, Subcontractor, Chats and Settings tabs', () {
    final access = RoleAccess()..role.value = 'hr_recruiter';

    expect(access.tabs, [
      AppTab.jobSeeker,
      AppTab.subcontractor,
      AppTab.chats,
      AppTab.settings,
    ]);
    expect(access.primaryTab, AppTab.jobSeeker);
  });

  test('project manager keeps Projects and Settings', () {
    final access = RoleAccess()..role.value = 'project_manager';

    expect(access.tabs, [AppTab.projects, AppTab.settings]);
  });
}
