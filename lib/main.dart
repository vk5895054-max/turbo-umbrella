import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'core/api/api_client.dart';
import 'core/theme/app_theme.dart';
import 'modules/auth/auth_controller.dart';
import 'modules/auth/company_login_view.dart';
import 'modules/auth/splash_view.dart';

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
