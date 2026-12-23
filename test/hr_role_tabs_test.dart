import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:companyconstructionandsitemanagement/modules/chat/chat_controller.dart';
import 'package:companyconstructionandsitemanagement/modules/hiring/hiring_controller.dart';
import 'package:companyconstructionandsitemanagement/modules/hiring/hiring_view.dart';
import 'package:companyconstructionandsitemanagement/modules/projects/projects_controller.dart';
import 'package:companyconstructionandsitemanagement/modules/tenders/tender_controller.dart';

/// Regression test for the HR bottom-navigation tabs:
/// `HiringView(lockedTab: 1)` (Subcontractor) and `HiringView(lockedTab: 2)`
/// (Chats) must build without GetX "improper use" Obx errors.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(channel, (call) async => null);

  testWidgets('HR locked tabs build without Obx errors', (tester) async {
    Get.put(HiringController());
    Get.put(TenderController());
    Get.put(ChatController());

    for (final lockedTab in [0, 1, 2, null]) {
      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            body: HiringView(key: ValueKey(lockedTab), lockedTab: lockedTab),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        tester.takeException(),
        isNull,
        reason: 'HiringView(lockedTab: $lockedTab) threw during build',
      );

      // The search bar must be available on every tab and filter safely.
      expect(
        find.byType(TextField),
        findsWidgets,
        reason: 'HiringView(lockedTab: $lockedTab) is missing its search bar',
      );
      await tester.enterText(find.byType(TextField).first, 'mason');
      await tester.pump();
      expect(
        tester.takeException(),
        isNull,
        reason: 'HiringView(lockedTab: $lockedTab) threw while searching',
      );
    }
  });

  testWidgets('Post work sheet opens with saved sites', (tester) async {
    Get.put(HiringController());
    Get.put(TenderController());
    Get.put(ChatController());
    final projectsCtrl = Get.put(ProjectsController());

    await tester.pumpWidget(
      const GetMaterialApp(home: Scaffold(body: HiringView(lockedTab: 1))),
    );
    await tester.pump(const Duration(milliseconds: 100));

    // Assign after the controller's initial load settles (no session in tests).
    projectsCtrl.sites.assignAll([
      {
        'id': 'site-1',
        'name': 'Block C',
        'projectId': 'proj-1',
        'projectName': 'Skyline Residency',
        'location': 'SV Road',
        'city': 'Mumbai',
        'state': 'Maharashtra',
      },
    ]);
    projectsCtrl.projects.assignAll([
      {'id': 'proj-1', 'name': 'Skyline Residency'},
    ]);

    await tester.tap(find.text('POST WORK'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(tester.takeException(), isNull);
    expect(find.byType(DropdownButtonFormField<String>), findsWidgets);

    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Block C').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);

    expect(find.text('Skyline Residency'), findsWidgets);
    expect(find.text('Mumbai'), findsWidgets);
    expect(find.text('Maharashtra'), findsWidgets);
  });

  testWidgets('Post work sheet opens without errors', (tester) async {
    Get.put(HiringController());
    Get.put(TenderController());
    Get.put(ChatController());

    await tester.pumpWidget(
      const GetMaterialApp(home: Scaffold(body: HiringView(lockedTab: 1))),
    );
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.text('POST WORK'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(tester.takeException(), isNull);
    expect(find.text('Post subcontract work'), findsOneWidget);
    expect(find.text('Title'), findsOneWidget);
    expect(find.text('Description'), findsOneWidget);
    expect(find.text('Site'), findsOneWidget);
    expect(find.text('Project name'), findsOneWidget);
    expect(find.text('Site location'), findsOneWidget);
    expect(find.text('City'), findsOneWidget);
    expect(find.text('State'), findsOneWidget);
    expect(find.text('Site address'), findsOneWidget);
    expect(find.text('Trade requirements'), findsOneWidget);
  });
}
