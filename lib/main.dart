import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'core/api/api_client.dart';
import 'core/theme/app_theme.dart';
import 'modules/auth/auth_controller.dart';
import 'modules/auth/company_login_view.dart';
import 'modules/auth/splash_view.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final authCtrl = Get.put(AuthController(), permanent: true);
  ApiClient.onUnauthorized = () {
    authCtrl.editLoginPhone();
    Get.offAll(() => const CompanyLoginView());
  };
  runApp(const CompanyApp());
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
    );
  }
}
