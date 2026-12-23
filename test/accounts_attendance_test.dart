import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:companyconstructionandsitemanagement/core/utils/formatters.dart';
import 'package:companyconstructionandsitemanagement/modules/accounts/accounts_controller.dart';
import 'package:companyconstructionandsitemanagement/modules/projects/projects_controller.dart';

/// Regression test: a worker/labour record that belongs to a subcontractor
/// must be grouped under "Sub-contractor staff & labour", never under the
/// company group (e.g. Trisha Devgan under Civil Services).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(channel, (call) async => null);

  test('subcontractor labour is grouped as subcontractor', () async {
    final projCtrl = Get.put(ProjectsController());
    final accCtrl = Get.put(AccountsController());

    // Let the controller's initial load fail/settle before injecting data.
    await Future<void>.delayed(const Duration(milliseconds: 100));

    final today = AppFormatters.todayIso();
    projCtrl.sites.assignAll([
      {'id': 'site-1', 'name': 'Site A'},
    ]);
    projCtrl.labourByCategoryBySite['site-1'] = [
      {
        'id': 'labour-1',
        'date': today,
        'remarks': 'Trisha Devgan',
        'category': 'Civil Services',
        'employer': 'subcontractor',
        'contractor': 'SubCo',
        'dailyWage': 500,
        'headcount': 1,
        'status': 'full',
      },
    ];

    final rows = accCtrl.buildAttendanceReportRows(
      sites: [
        {'id': 'site-1', 'name': 'Site A'},
      ],
      startDate: today,
      endDate: today,
    );

    final trisha = rows.firstWhere((r) => r['name'] == 'Trisha Devgan');
    expect(trisha['employer'], 'subcontractor');
    expect(trisha['contractor'], 'SubCo');

    final companyRows = rows.where((r) => r['employer'] == 'company');
    expect(
      companyRows.any((r) => r['name'] == 'Trisha Devgan'),
      isFalse,
      reason: 'Subcontractor must not appear in the company group',
    );
  });
}
