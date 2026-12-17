import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import 'auth_controller.dart';
import 'company_register_view.dart';

/// AWS-style company sign in.
///
/// Default: the company owner signs in with phone number + OTP.
/// "Login as Role": team members use phone + password. The backend
/// derives their role from the account.
class CompanyLoginView extends StatefulWidget {
  const CompanyLoginView({super.key});

  @override
  State<CompanyLoginView> createState() => _CompanyLoginViewState();
}

class _CompanyLoginViewState extends State<CompanyLoginView> {
  final AuthController controller = Get.find<AuthController>();

  bool _roleMode = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    controller.passwordError.value = null;
    controller.selectRole(null);
  }

  void _setRoleMode(bool value) {
    FocusScope.of(context).unfocus();
    controller.passwordError.value = null;
    setState(() => _roleMode = value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 250,
            child: ShaderMask(
              shaderCallback: (rect) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.black, Colors.black, Colors.transparent],
                stops: [0.0, 0.72, 1.0],
              ).createShader(rect),
              blendMode: BlendMode.dstIn,
              child: Opacity(
                opacity: 0.85,
                child: Image.asset(
                  'assets/company_bg.jpg',
                  fit: BoxFit.cover,
                  alignment: Alignment.topRight,
                ),
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Obx(() {
                final passwordLoading = controller.passwordLoading.value;
                final passwordError = controller.passwordError.value;
                final otpSent = controller.loginOtpSent.value;
                final otpLoading = controller.loginLoading.value;
                final otpError = controller.loginError.value;
                final resendSec = controller.loginResendSeconds.value;

                final loading = _roleMode ? passwordLoading : otpLoading;
                final error = _roleMode ? passwordError : otpError;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 28),
                    Image.asset(
                      'assets/logo_company.png',
                      width: 64,
                      height: 64,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(height: 18),
                    Text(
                      _roleMode ? 'Sign in as Role' : 'Company Sign In',
                      style: const TextStyle(
                        fontSize: 27,
                        fontWeight: FontWeight.w800,
                        color: AppColors.dark,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _roleMode
                          ? 'Use the phone number and password your company gave you.'
                          : otpSent
                              ? 'Enter the 6-digit SMS code sent to +91 ${AuthController.normalizePhone(controller.loginPhoneCtrl.text)}.'
                              : 'Company owners sign in with their registered mobile number.',
                      style: const TextStyle(
                        fontSize: 14.5,
                        color: AppColors.textMuted,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 20),

                    if (error != null && error.isNotEmpty)
                      _ErrorBanner(message: error),

                    if (_roleMode)
                      ..._roleFields(loading)
                    else
                      ..._ownerFields(otpSent, loading, resendSec),

                    const SizedBox(height: 22),
                    _primaryButton(otpSent, loading),

                    const SizedBox(height: 20),
                    const Row(
                      children: [
                        Expanded(child: Divider()),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            'or',
                            style: TextStyle(color: AppColors.textMuted),
                          ),
                        ),
                        Expanded(child: Divider()),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed:
                            loading ? null : () => _setRoleMode(!_roleMode),
                        icon: Icon(
                          _roleMode
                              ? Icons.sms_outlined
                              : Icons.badge_outlined,
                          size: 19,
                        ),
                        label: Text(
                          _roleMode
                              ? 'Sign in as Owner with OTP'
                              : 'Login as Role',
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),
                    Center(
                      child: TextButton(
                        onPressed: () {
                          controller.resetSignupState();
                          Get.to(() => const CompanyRegisterView());
                        },
                        child: const Text.rich(
                          TextSpan(
                            text: 'New Company? ',
                            style: TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 15,
                            ),
                            children: [
                              TextSpan(
                                text: 'Register Account',
                                style: TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _ownerFields(bool otpSent, bool loading, int resendSec) {
    return [
      const _FieldLabel('Registered Mobile Number *'),
      TextField(
        controller: controller.loginPhoneCtrl,
        enabled: !otpSent && !loading,
        keyboardType: TextInputType.phone,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(10),
        ],
        decoration: InputDecoration(
          hintText: '9876543210',
          prefixIcon: const Icon(
            Icons.phone_android_rounded,
            color: AppColors.textMuted,
            size: 20,
          ),
          prefixText: '+91 ',
          prefixStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
            fontSize: 15,
          ),
          suffixIcon: otpSent
              ? TextButton(
                  onPressed: loading ? null : controller.editLoginPhone,
                  child: const Text(
                    'Edit',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              : null,
        ),
      ),
      if (otpSent) ...[
        const SizedBox(height: 18),
        const _FieldLabel('6-Digit OTP *'),
        _OtpBoxes(
          controller: controller.loginOtpCtrl,
          enabled: !loading,
          onSubmitted: controller.verifyLoginOtp,
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              resendSec > 0
                  ? 'Resend in 00:${resendSec.toString().padLeft(2, '0')}'
                  : 'Did not receive OTP?',
              style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
            TextButton(
              onPressed: (resendSec == 0 && !loading)
                  ? controller.resendLoginOtp
                  : null,
              child: Text(
                'Resend OTP',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: resendSec == 0
                      ? AppColors.primary
                      : AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
      ],
    ];
  }

  List<Widget> _roleFields(bool loading) {
    return [
      const _FieldLabel('Registered Mobile Number *'),
      TextField(
        controller: controller.passwordPhoneCtrl,
        enabled: !loading,
        keyboardType: TextInputType.phone,
        textInputAction: TextInputAction.next,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(10),
        ],
        decoration: const InputDecoration(
          hintText: '9876543210',
          prefixIcon: Icon(
            Icons.phone_android_rounded,
            color: AppColors.textMuted,
            size: 20,
          ),
          prefixText: '+91 ',
          prefixStyle: TextStyle(
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
            fontSize: 15,
          ),
        ),
      ),
      const SizedBox(height: 18),
      const _FieldLabel('Password *'),
      TextField(
        controller: controller.passwordCtrl,
        enabled: !loading,
        obscureText: _obscurePassword,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) {
          if (!loading) controller.loginWithPassword();
        },
        decoration: InputDecoration(
          hintText: 'Enter your password',
          prefixIcon: const Icon(
            Icons.lock_outline_rounded,
            color: AppColors.textMuted,
            size: 20,
          ),
          suffixIcon: IconButton(
            onPressed: () =>
                setState(() => _obscurePassword = !_obscurePassword),
            icon: Icon(
              _obscurePassword
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              color: AppColors.textMuted,
              size: 20,
            ),
          ),
        ),
      ),
    ];
  }

  Widget _primaryButton(bool otpSent, bool loading) {
    final VoidCallback action;
    final String label;

    if (_roleMode) {
      action = controller.loginWithPassword;
      label = 'Sign In';
    } else {
      action = otpSent
          ? controller.verifyLoginOtp
          : controller.sendLoginOtp;
      label = otpSent ? 'Verify & Sign In' : 'Send OTP';
    }

    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: loading ? null : action,
        child: loading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: Colors.white,
                ),
              )
            : Text(label),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}

/// Six OTP boxes driven by one invisible TextField, so typing, backspace,
/// paste and SMS autofill work without juggling six controllers.
class _OtpBoxes extends StatefulWidget {
  const _OtpBoxes({
    required this.controller,
    required this.enabled,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final bool enabled;
  final VoidCallback onSubmitted;

  @override
  State<_OtpBoxes> createState() => _OtpBoxesState();
}

class _OtpBoxesState extends State<_OtpBoxes> {
  static const int _length = 6;
  final FocusNode _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: Stack(
        children: [
          AnimatedBuilder(
            animation: Listenable.merge([widget.controller, _focus]),
            builder: (context, _) {
              final code = widget.controller.text;
              return Row(
                children: List.generate(_length, (i) {
                  final active = _focus.hasFocus &&
                      i == code.length.clamp(0, _length - 1);
                  return Expanded(
                    child: Container(
                      margin: EdgeInsets.only(left: i == 0 ? 0 : 8),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: active
                              ? AppColors.primary
                              : AppColors.textMuted.withValues(alpha: 0.35),
                          width: active ? 1.8 : 1,
                        ),
                      ),
                      child: Text(
                        i < code.length ? code[i] : '',
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                          color: AppColors.dark,
                        ),
                      ),
                    ),
                  );
                }),
              );
            },
          ),
          Positioned.fill(
            child: Opacity(
              opacity: 0,
              alwaysIncludeSemantics: true,
              child: TextField(
                controller: widget.controller,
                focusNode: _focus,
                enabled: widget.enabled,
                autofocus: true,
                expands: true,
                maxLines: null,
                showCursor: false,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(_length),
                ],
                onSubmitted: (_) => widget.onSubmitted(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.errorSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppColors.error,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Color(0xFF991B1B),
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}