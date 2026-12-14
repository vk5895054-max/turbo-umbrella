import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'core/api/api_client.dart';
import 'core/theme/app_theme.dart';
import 'modules/accounts/accounts_controller.dart';
import 'modules/accounts/accounts_view.dart';
import 'modules/auth/auth_controller.dart';
import 'modules/auth/company_login_view.dart';
import 'modules/auth/splash_view.dart';
import 'modules/chat/chat_controller.dart';
import 'modules/hiring/hiring_controller.dart';
import 'modules/hiring/hiring_view.dart';
import 'modules/projects/projects_controller.dart';
import 'modules/projects/projects_view.dart';
import 'modules/settings/settings_controller.dart';
import 'modules/settings/settings_view.dart';
import 'modules/tenders/tender_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint('Firebase initialization failed: $e');
  }
  final authCtrl = Get.put(AuthController(), permanent: true);
  ApiClient.onUnauthorized = () {
    authCtrl.editLoginPhone();
    Get.offAll(() => const CompanyLoginView());
  };
  runApp(const CompanyApp());
}

void _ensureCoreModuleControllers() {
  if (!Get.isRegistered<TenderController>()) Get.put(TenderController());
  if (!Get.isRegistered<ChatController>()) Get.put(ChatController());
  if (!Get.isRegistered<ProjectsController>()) Get.put(ProjectsController());
}

class _ModuleRoutePage extends StatelessWidget {
  final String title;
  final Widget child;

  const _ModuleRoutePage({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: child,
    );
  }
}

class CompanyApp extends StatelessWidget {
  const CompanyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Infyle Company Portal',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.companyTheme,
      home: const SplashView(),
      getPages: [
        GetPage(
          name: '/hiring',
          binding: BindingsBuilder(() {
            _ensureCoreModuleControllers();
            if (!Get.isRegistered<HiringController>()) {
              Get.put(HiringController());
            }
          }),
          page: () => const _ModuleRoutePage(
            title: 'Hiring',
            child: HiringView(),
          ),
        ),
        GetPage(
          name: '/projects',
          binding: BindingsBuilder(_ensureCoreModuleControllers),
          page: () => const _ModuleRoutePage(
            title: 'Projects',
            child: ProjectsView(),
          ),
        ),
        GetPage(
          name: '/accounts',
          binding: BindingsBuilder(() {
            _ensureCoreModuleControllers();
            if (!Get.isRegistered<AccountsController>()) {
              Get.put(AccountsController());
            }
          }),
          page: () => const _ModuleRoutePage(
            title: 'Accounts',
            child: AccountsView(),
          ),
        ),
        GetPage(
          name: '/settings',
          binding: BindingsBuilder(() {
            _ensureCoreModuleControllers();
            if (!Get.isRegistered<SettingsController>()) {
              Get.put(SettingsController());
            }
          }),
          page: () => _ModuleRoutePage(
            title: 'Settings',
            child: SettingsView(
              onNavigateToHiring: () => Get.toNamed('/hiring'),
            ),
          ),
        ),
      ],
    );
  }
}
