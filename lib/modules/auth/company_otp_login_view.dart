import 'package:flutter/material.dart';

import 'company_login_view.dart';

/// OTP sign in now lives in [CompanyLoginView]. This wrapper keeps existing
/// routes and imports of CompanyOtpLoginView working.
class CompanyOtpLoginView extends StatelessWidget {
  const CompanyOtpLoginView({super.key});

  @override
  Widget build(BuildContext context) => const CompanyLoginView();
}