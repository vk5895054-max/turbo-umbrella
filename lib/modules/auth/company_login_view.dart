import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import 'auth_controller.dart';
import 'company_register_view.dart';

class CompanyLoginView extends StatelessWidget {
  const CompanyLoginView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AuthController>();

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
                final otpSent = controller.loginOtpSent.value;
                final loading = controller.loginLoading.value;
                final err = controller.loginError.value;
                final resendSec = controller.loginResendSeconds.value;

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
                    const Text(
                      'Company Sign In',
                      style: TextStyle(
                        fontSize: 27,
                        fontWeight: FontWeight.w800,
                        color: AppColors.dark,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      otpSent
                          ? 'Enter the 6-digit SMS code sent to +91 ${AuthController.normalizePhone(controller.loginPhoneCtrl.text)}.'
                          : 'Sign in with your registered mobile number to post tenders and award subcontractors.',
                      style: const TextStyle(
                        fontSize: 14.5,
                        color: AppColors.textMuted,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 24),

                    if (err != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: AppColors.errorSoft,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.error.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                err,
                                style: const TextStyle(
                                  color: Color(0xFF991B1B),
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const Text(
                      'Registered Mobile Number *',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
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
                      const Text(
                        '6-Digit OTP *',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: controller.loginOtpCtrl,
                        autofocus: true,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(6),
                        ],
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 6,
                        ),
                        textAlign: TextAlign.center,
                        decoration: const InputDecoration(hintText: '------'),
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

                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: loading
                            ? null
                            : (otpSent
                                ? controller.verifyLoginOtp
                                : controller.sendLoginOtp),
                        child: loading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(otpSent ? 'Verify & Sign In' : 'Send OTP'),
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
                            style: TextStyle(color: AppColors.textMuted, fontSize: 15),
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
}
