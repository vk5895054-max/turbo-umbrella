import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import 'auth_controller.dart';
import 'company_login_view.dart';

class CompanyRegisterView extends StatelessWidget {
  const CompanyRegisterView({super.key});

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
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
                        onPressed: () {
                          if (controller.signupStep.value > 0) {
                            controller.signupStep.value--;
                            controller.regError.value = null;
                          } else {
                            Get.back();
                          }
                        },
                      ),
                      const SizedBox(width: 4),
                      Obx(
                        () => Text(
                          switch (controller.signupStep.value) {
                            0 => 'Company Registration',
                            1 => 'Verify Phone Number',
                            _ => 'Company Registration',
                          },
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                    child: Obx(() {
                      final step = controller.signupStep.value;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Image.asset(
                            'assets/logo_company.png',
                            width: 58,
                            height: 58,
                            fit: BoxFit.contain,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            switch (step) {
                              0 => 'Create Company Account',
                              1 => 'Verify Your Phone',
                              _ => 'Company Sign Up',
                            },
                            style: const TextStyle(
                              fontSize: 25,
                              fontWeight: FontWeight.w800,
                              color: AppColors.dark,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            switch (step) {
                              0 => 'Sign up with your mobile number and verify the OTP to create your company account.',
                              1 => 'Enter the 6-digit SMS code sent to your mobile number.',
                              _ => '',
                            },
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.textMuted,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 20),

                          _stepProgress(step),
                          const SizedBox(height: 18),

                          if (controller.regError.value != null) ...[
                            _errorBanner(controller),
                            const SizedBox(height: 16),
                          ],

                          if (step == 0) _step1PhoneInfo(controller),
                          if (step == 1) _step2Otp(controller),
                        ],
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepProgress(int current) {
    return Row(
      children: [
        _stepCircle(0, current, 'Mobile Number', Icons.phone_android_rounded),
        _stepLine(0, current),
        _stepCircle(1, current, 'Verify Phone', Icons.sms_outlined),
      ],
    );
  }

  Widget _stepCircle(int idx, int current, String title, IconData icon) {
    final done = current > idx;
    final active = current == idx;
    final bg = done
        ? AppColors.success
        : (active ? AppColors.primary : const Color(0xFFF1F5F9));
    final fg = (done || active) ? Colors.white : const Color(0xFF94A3B8);

    return Expanded(
      child: Column(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
            child: Icon(done ? Icons.check_rounded : icon, color: fg, size: 18),
          ),
          const SizedBox(height: 6),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: active || done ? FontWeight.w700 : FontWeight.w500,
              color: done
                  ? AppColors.success
                  : (active ? AppColors.primary : AppColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepLine(int idx, int current) {
    return Container(
      width: 20,
      height: 2,
      margin: const EdgeInsets.only(bottom: 18),
      color: current > idx ? AppColors.success : AppColors.border,
    );
  }

  Widget _errorBanner(AuthController controller) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.errorSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  controller.regError.value!,
                  style: const TextStyle(
                    color: Color(0xFF991B1B),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          if (controller.isConflictPhone.value) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                onPressed: () => Get.offAll(() => const CompanyLoginView()),
                icon: const Icon(Icons.login_rounded, size: 16),
                label: const Text('Go to Login'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _step1PhoneInfo(AuthController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Mobile Number *',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller.regPhoneCtrl,
          keyboardType: TextInputType.phone,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(10),
          ],
          decoration: const InputDecoration(
            hintText: '9876543210',
            prefixIcon: Icon(Icons.phone_android_rounded, color: AppColors.textMuted, size: 20),
            prefixText: '+91 ',
            prefixStyle: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.primarySoft,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.primaryBorder),
          ),
          child: const Row(
            children: [
              Icon(Icons.info_outline_rounded, color: AppColors.primary, size: 18),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'We will send a 6-digit SMS verification code to this phone number (valid for 10 minutes).',
                  style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary, height: 1.3),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: controller.regLoading.value
                ? null
                : () => controller.sendSignupOtp(isResend: false),
            child: controller.regLoading.value
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                  )
                : const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Send Verification Code'),
                      SizedBox(width: 8),
                      Icon(Icons.arrow_forward_rounded, size: 18),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 18),
        Center(
          child: TextButton(
            onPressed: () => Get.offAll(() => const CompanyLoginView()),
            child: const Text.rich(
              TextSpan(
                text: 'Already registered? ',
                style: TextStyle(color: AppColors.textMuted, fontSize: 15),
                children: [
                  TextSpan(
                    text: 'Sign In',
                    style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _step2Otp(AuthController controller) {
    final phone = AuthController.normalizePhone(controller.regPhoneCtrl.text);
    final sec = controller.regResendSeconds.value;
    final loading = controller.regLoading.value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.phone_android_rounded, color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Verification code sent to',
                      style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                    ),
                    Text(
                      '+91 $phone',
                      style: const TextStyle(
                        fontSize: 15,
                        color: AppColors.dark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () {
                  controller.signupStep.value = 0;
                  controller.regError.value = null;
                },
                child: const Text('Edit', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const Center(
          child: Text(
            'Enter 6-Digit Code',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: controller.regOtpCtrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: 8, color: AppColors.primary),
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
          decoration: const InputDecoration(hintText: '------'),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              sec > 0 ? 'Resend in 00:${sec.toString().padLeft(2, '0')}' : 'Code expired?',
              style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
            TextButton(
              onPressed: (sec == 0 && !loading)
                  ? () => controller.sendSignupOtp(isResend: true)
                  : null,
              child: Text(
                'Resend OTP',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: sec == 0 ? AppColors.primary : AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: loading ? null : controller.verifySignupOtp,
            child: loading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                  )
                : const Text('Verify Phone & Continue'),
          ),
        ),
      ],
    );
  }

}
