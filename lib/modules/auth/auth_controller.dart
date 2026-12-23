import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';

import '../../core/api/api_client.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/api_error_parser.dart';
import '../../data/repositories/company_repository.dart';
import '../profile/company_profile_form_view.dart';
import '../tenders/company_home_view.dart';
import 'company_login_view.dart';

class AuthController extends GetxController {
  final CompanyRepository _repo = CompanyRepository();
  static const _storage = FlutterSecureStorage();

  static const String demoAutoLoginPhone = '9988001122';

  // ---- Login state ----
  final loginPhoneCtrl = TextEditingController();
  final loginOtpCtrl = TextEditingController();
  final loginOtpSent = false.obs;
  final loginLoading = false.obs;
  final loginError = RxnString();
  final loginResendSeconds = 0.obs;
  Timer? _loginTimer;
  bool _autoLoginTriggered = false;

  // ---- Password + role login state ----
  final passwordPhoneCtrl = TextEditingController();
  final passwordCtrl = TextEditingController();
  final passwordLoading = false.obs;
  final passwordError = RxnString();
  final selectedRole = RxnString();
  final roleCatalog = <Map<String, dynamic>>[].obs;
  final rolesLoading = false.obs;

  // ---- Signup 2-step state (Phone -> OTP -> account created & logged in) ----
  final signupStep = 0.obs; // 0: Phone, 1: Verify Phone OTP
  final regPhoneCtrl = TextEditingController();
  final regOtpCtrl = TextEditingController();

  final regLoading = false.obs;
  final regVerifyingOtp = false.obs;
  final regError = RxnString();
  final isConflictPhone = false.obs;
  final regResendSeconds = 0.obs;
  Timer? _regTimer;

  @override
  void onInit() {
    super.onInit();
    // Register CompanyRepository with GetX for use in RoleAccess and other controllers
    if (!Get.isRegistered<CompanyRepository>()) {
      Get.put(CompanyRepository());
    }
    loginPhoneCtrl.addListener(() {
      final normalized = normalizePhone(loginPhoneCtrl.text);
      if (normalized != demoAutoLoginPhone) {
        _autoLoginTriggered = false;
        return;
      }
      if (!_autoLoginTriggered && !loginOtpSent.value && !loginLoading.value) {
        _autoLoginTriggered = true;
        sendLoginOtp();
      }
    });
    regOtpCtrl.addListener(() {
      final otp = regOtpCtrl.text.trim();
      if (otp.length == 6 &&
          signupStep.value == 1 &&
          !regLoading.value &&
          !regVerifyingOtp.value) {
        verifySignupOtp();
      }
    });
  }

  @override
  void onClose() {
    _loginTimer?.cancel();
    _regTimer?.cancel();
    loginPhoneCtrl.dispose();
    loginOtpCtrl.dispose();
    passwordPhoneCtrl.dispose();
    passwordCtrl.dispose();
    regPhoneCtrl.dispose();
    regOtpCtrl.dispose();
    super.onClose();
  }

  static String normalizePhone(String raw) {
    var digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 12 && digits.startsWith('91')) {
      digits = digits.substring(2);
    } else if (digits.length == 11 && digits.startsWith('0')) {
      digits = digits.substring(1);
    }
    return digits;
  }

  static String? validateIndianPhone(String? value) {
    final digits = normalizePhone(value ?? '');
    if (digits.isEmpty) return 'Mobile number is required';
    if (digits.length != 10) return 'Enter a valid 10-digit mobile number';
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(digits)) {
      return 'Mobile number must start with 6, 7, 8, or 9';
    }
    return null;
  }

  void _startLoginTimer([int sec = 60]) {
    _loginTimer?.cancel();
    loginResendSeconds.value = sec;
    _loginTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (loginResendSeconds.value <= 1) {
        t.cancel();
        loginResendSeconds.value = 0;
      } else {
        loginResendSeconds.value--;
      }
    });
  }

  void _startRegTimer([int sec = 60]) {
    _regTimer?.cancel();
    regResendSeconds.value = sec;
    _regTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (regResendSeconds.value <= 1) {
        t.cancel();
        regResendSeconds.value = 0;
      } else {
        regResendSeconds.value--;
      }
    });
  }

  // ===================== SESSION CHECK =====================

  Future<void> checkStartupSession() async {
    await Future.delayed(const Duration(milliseconds: 600));
    final token = await _storage.read(key: 'accessToken');
    if (token == null || token.isEmpty) {
      Get.offAll(() => const CompanyLoginView());
      return;
    }

    ApiClient.setAuthToken(token);
    try {
      final profiles = await _repo.getMyProfiles();
      if (profiles.isNotEmpty) {
        Get.offAll(() => const CompanyHomeView());
      } else {
        // Invited teammates (company role or subcontractor) don't own a
        // profile even though their onboarding is already complete.
        final completed = await _storage.read(key: 'profileCompleted');
        if (completed == 'true') {
          Get.offAll(() => const CompanyHomeView());
          return;
        }
        final savedPhone = await _storage.read(key: 'phone');
        final savedName = await _storage.read(key: 'companyName');
        Get.offAll(
          () => CompanyProfileFormView(
            isInitialSetup: true,
            initialPhone: savedPhone,
            initialName: savedName,
          ),
        );
      }
    } catch (_) {
      final completed = await _storage.read(key: 'profileCompleted');
      if (ApiClient.accessToken == null) {
        Get.offAll(() => const CompanyLoginView());
      } else if (completed == 'true') {
        Get.offAll(() => const CompanyHomeView());
      } else {
        final savedPhone = await _storage.read(key: 'phone');
        final savedName = await _storage.read(key: 'companyName');
        Get.offAll(
          () => CompanyProfileFormView(
            isInitialSetup: true,
            initialPhone: savedPhone,
            initialName: savedName,
          ),
        );
      }
    }
  }

  // ===================== LOGIN ACTIONS =====================

  Future<void> sendLoginOtp() async {
    final phoneErr = validateIndianPhone(loginPhoneCtrl.text);
    if (phoneErr != null) {
      loginError.value = phoneErr;
      return;
    }

    loginLoading.value = true;
    loginError.value = null;
    final phone = normalizePhone(loginPhoneCtrl.text);

    try {
      final res = await _repo.sendCompanyLoginOtp(phone: phone);
      final waitSec = (res['resendAvailableInSeconds'] as num?)?.toInt() ?? 60;
      final responseOtp = res['otp']?.toString().trim() ?? '';
      loginOtpSent.value = true;
      loginOtpCtrl.clear();
      _startLoginTimer(waitSec);
      if (responseOtp.length == 6 &&
          (phone == demoAutoLoginPhone || res['autoLogin'] == true)) {
        loginOtpCtrl.text = responseOtp;
        loginLoading.value = false;
        await verifyLoginOtp();
        return;
      }
      Get.snackbar(
        'OTP Sent',
        res['message']?.toString() ?? 'Verification code sent to +91 $phone',
        backgroundColor: AppColors.success,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      loginError.value = ApiErrorParser.extractMessage(
        e,
        fallback: 'Unable to send OTP. Please verify your registered phone number.',
      );
    } finally {
      loginLoading.value = false;
    }
  }

  Future<void> resendLoginOtp() async {
    if (loginLoading.value || loginResendSeconds.value > 0) return;
    loginLoading.value = true;
    loginError.value = null;
    final phone = normalizePhone(loginPhoneCtrl.text);
    try {
      final res = await _repo.resendCompanyOtp(phone: phone, purpose: 'login');
      final waitSec = (res['resendAvailableInSeconds'] as num?)?.toInt() ?? 60;
      final responseOtp = res['otp']?.toString().trim() ?? '';
      _startLoginTimer(waitSec);
      if (responseOtp.length == 6 &&
          (phone == demoAutoLoginPhone || res['autoLogin'] == true)) {
        loginOtpCtrl.text = responseOtp;
        loginLoading.value = false;
        await verifyLoginOtp();
        return;
      }
      Get.snackbar(
        'OTP Resent',
        res['message']?.toString() ?? 'OTP resent to +91 $phone',
        backgroundColor: AppColors.success,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      loginError.value = ApiErrorParser.extractMessage(e);
    } finally {
      loginLoading.value = false;
    }
  }

  Future<void> verifyLoginOtp() async {
    final otp = loginOtpCtrl.text.trim();
    if (otp.length != 6) {
      loginError.value = 'Please enter the 6-digit SMS OTP.';
      return;
    }

    loginLoading.value = true;
    loginError.value = null;
    final phone = normalizePhone(loginPhoneCtrl.text);

    try {
      final data = await _repo.verifyCompanyLoginOtp(phone: phone, otp: otp);
      final token = data['accessToken']?.toString() ?? '';
      if (token.isEmpty) {
        throw Exception('Login failed: access token not received.');
      }

      final refreshToken = data['refreshToken']?.toString();
      final user = data['user'] is Map ? Map<String, dynamic>.from(data['user']) : null;
      final company = data['company'] is Map ? Map<String, dynamic>.from(data['company']) : null;

      // The backend resolves a company context for owners and invited team
      // members (including subcontractors). When that context exists there is
      // nothing left to onboard - go straight to the home screen.
      final companyId = (company?['id'] ?? user?['companyId'])?.toString();
      final role = user?['role']?.toString();
      final hasCompanyContext =
          (companyId != null && companyId.isNotEmpty) || role == 'subcontractor';
      final isProfileComplete =
          data['isProfileComplete'] == true || company != null || hasCompanyContext;

      await _repo.persistSession(
        accessToken: token,
        refreshToken: refreshToken,
        user: user,
        phone: phone,
        companyName: company?['name']?.toString() ?? user?['fullName']?.toString(),
        profileComplete: isProfileComplete,
      );

      _loginTimer?.cancel();

      if (isProfileComplete) {
        Get.offAll(() => const CompanyHomeView());
      } else {
        Get.offAll(
          () => CompanyProfileFormView(
            isInitialSetup: true,
            initialPhone: phone,
            initialName: user?['fullName']?.toString(),
          ),
        );
      }
    } catch (e) {
      loginError.value = ApiErrorParser.extractMessage(
        e,
        fallback: 'Invalid or expired OTP.',
      );
    } finally {
      loginLoading.value = false;
    }
  }

  void editLoginPhone() {
    _loginTimer?.cancel();
    _autoLoginTriggered = false;
    loginOtpSent.value = false;
    loginOtpCtrl.clear();
    loginError.value = null;
    loginResendSeconds.value = 0;
  }

  // ===================== PASSWORD + ROLE LOGIN ACTIONS =====================

  Future<void> loadCompanyRoles() async {
    if (rolesLoading.value) return;
    rolesLoading.value = true;
    try {
      final res = await _repo.getCompanyRolesList();
      final rawRoles = res['roles'];
      final parsed = rawRoles is List
          ? rawRoles.whereType<Map>().map((e) {
              final map = Map<String, dynamic>.from(e);
              final rawResources = map['resources'];
              map['resources'] = rawResources is List
                  ? rawResources
                      .map((r) => r is Map
                          ? Map<String, dynamic>.from(r)
                          : <String, dynamic>{'label': r.toString()})
                      .toList()
                  : <Map<String, dynamic>>[];
              return map;
            }).toList()
          : <Map<String, dynamic>>[];
      roleCatalog.assignAll(parsed);
    } catch (e) {
      passwordError.value = ApiErrorParser.extractMessage(
        e,
        fallback: 'Unable to load roles right now.',
      );
    } finally {
      rolesLoading.value = false;
    }
  }

  void selectRole(String? role) {
    selectedRole.value =
        (role == null || role.trim().isEmpty) ? null : role.trim();
    passwordError.value = null;
  }

  Future<void> loginWithPassword() async {
    final phoneErr = validateIndianPhone(passwordPhoneCtrl.text);
    if (phoneErr != null) {
      passwordError.value = phoneErr;
      return;
    }
    if (passwordCtrl.text.trim().length < 6) {
      passwordError.value = 'Enter your password (at least 6 characters).';
      return;
    }

    passwordLoading.value = true;
    passwordError.value = null;
    final phone = normalizePhone(passwordPhoneCtrl.text);

    try {
      final data = await _repo.companyPasswordLogin(
        phone: phone,
        password: passwordCtrl.text,
        role: selectedRole.value,
      );
      final token = data['accessToken']?.toString() ?? '';
      if (token.isEmpty) {
        throw Exception('Login failed: access token not received.');
      }

      final refreshToken = data['refreshToken']?.toString();
      final user = data['user'] is Map
          ? Map<String, dynamic>.from(data['user'])
          : null;
      final company = data['company'] is Map
          ? Map<String, dynamic>.from(data['company'])
          : null;

      await _repo.persistSession(
        accessToken: token,
        refreshToken: refreshToken,
        user: user,
        phone: phone,
        companyName: company?['name']?.toString() ??
            user?['companyName']?.toString() ??
            user?['fullName']?.toString(),
        profileComplete: true,
      );

      passwordCtrl.clear();
      selectedRole.value = null;
      passwordError.value = null;
      Get.offAll(() => const CompanyHomeView());
    } catch (e) {
      passwordError.value = ApiErrorParser.extractMessage(
        e,
        fallback: 'Unable to sign in. Check your phone number and password.',
      );
    } finally {
      passwordLoading.value = false;
    }
  }

  // ===================== SIGNUP ACTIONS =====================

  void resetSignupState() {
    _regTimer?.cancel();
    signupStep.value = 0;
    regError.value = null;
    isConflictPhone.value = false;
    regOtpCtrl.clear();
  }

  Future<void> sendSignupOtp({bool isResend = false}) async {
    if (!isResend) {
      final phoneErr = validateIndianPhone(regPhoneCtrl.text);
      if (phoneErr != null) {
        regError.value = phoneErr;
        return;
      }
    }

    regLoading.value = true;
    regError.value = null;
    isConflictPhone.value = false;
    final phone = normalizePhone(regPhoneCtrl.text);

    try {
      final res = isResend
          ? await _repo.resendCompanyOtp(phone: phone, purpose: 'signup')
          : await _repo.sendCompanySignupOtp(phone: phone);

      final cooldown = (res['resendAvailableInSeconds'] as num?)?.toInt() ?? 60;
      signupStep.value = 1;
      regOtpCtrl.clear();
      _startRegTimer(cooldown);
      Get.snackbar(
        'OTP Sent',
        res['message']?.toString() ?? 'OTP sent to +91 $phone',
        backgroundColor: AppColors.success,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      final msg = ApiErrorParser.extractMessage(
        e,
        fallback: 'Failed to send verification code.',
      );
      regError.value = msg;
      isConflictPhone.value = msg.toLowerCase().contains('already registered') ||
          msg.toLowerCase().contains('conflict') ||
          msg.toLowerCase().contains('login');
    } finally {
      regLoading.value = false;
    }
  }

  Future<void> verifySignupOtp() async {
    if (regLoading.value || regVerifyingOtp.value) return;
    final otp = regOtpCtrl.text.trim();
    if (otp.length != 6) {
      regError.value = 'Please enter the complete 6-digit verification code.';
      return;
    }

    regVerifyingOtp.value = true;
    regLoading.value = true;
    regError.value = null;
    final phone = normalizePhone(regPhoneCtrl.text);

    try {
      final res = await _repo.verifyCompanySignupOtp(phone: phone, otp: otp);
      final token = res['accessToken']?.toString() ?? '';
      final verified = res['verified'] == true || res['phoneVerified'] == true;
      if (!verified) {
        regError.value = res['message']?.toString() ?? 'Invalid or expired OTP.';
        return;
      }
      if (token.isEmpty) {
        throw Exception('Account created, but no session token was received.');
      }

      final refreshToken = res['refreshToken']?.toString();
      final user = res['user'] is Map ? Map<String, dynamic>.from(res['user']) : null;
      final company = res['company'] is Map ? Map<String, dynamic>.from(res['company']) : null;
      final companyId = (company?['id'] ?? user?['companyId'])?.toString();
      final isProfileComplete =
          res['isProfileComplete'] == true ||
          (companyId != null && companyId.isNotEmpty);

      await _repo.persistSession(
        accessToken: token,
        refreshToken: refreshToken,
        user: user,
        phone: phone,
        companyName: company?['name']?.toString() ?? user?['fullName']?.toString(),
        profileComplete: isProfileComplete,
      );

      _regTimer?.cancel();
      resetSignupState();

      if (isProfileComplete) {
        Get.offAll(() => const CompanyHomeView());
      } else {
        Get.snackbar(
          'Account Created',
          'Complete your company profile details.',
          backgroundColor: AppColors.success,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
        );
        Get.offAll(
          () => CompanyProfileFormView(
            isInitialSetup: true,
            initialPhone: phone,
            initialName: user?['fullName']?.toString(),
          ),
        );
      }
    } catch (e) {
      regError.value = ApiErrorParser.extractMessage(
        e,
        fallback: 'Invalid or expired OTP.',
      );
    } finally {
      regVerifyingOtp.value = false;
      regLoading.value = false;
    }
  }

  // ===================== LOGOUT =====================

  Future<void> logout() async {
    ApiClient.isLoggingOut = true;
    await _repo.logout();
    await ApiClient.clearSession();
    editLoginPhone();
    resetSignupState();
    Get.offAll(() => const CompanyLoginView());
  }
}
