import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import '../tenders/company_home_view.dart';
import 'company_profile_controller.dart';

class CompanyProfileFormView extends StatefulWidget {
  final Map<String, dynamic>? profile;
  final bool isInitialSetup;
  final String? initialPhone;
  final String? initialName;

  const CompanyProfileFormView({
    super.key,
    this.profile,
    this.isInitialSetup = false,
    this.initialPhone,
    this.initialName,
  });

  @override
  State<CompanyProfileFormView> createState() => _CompanyProfileFormViewState();
}

class _CompanyProfileFormViewState extends State<CompanyProfileFormView> {
  final _formKey = GlobalKey<FormState>();
  late final CompanyProfileController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.put(CompanyProfileController());
    controller.prefill(
      profile: widget.profile,
      initialName: widget.initialName,
      initialPhone: widget.initialPhone,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.profile != null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          isEdit ? 'Edit Company Details' : 'Company Details',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
        actions: [
          if (widget.isInitialSetup)
            TextButton(
              onPressed: () => Get.offAll(() => const CompanyHomeView()),
              child: const Text(
                'Skip',
                style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              child: Obx(() {
                final err = controller.error.value;
                final saving = controller.saving.value;

                return Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isEdit
                            ? 'Update Company Credentials'
                            : 'Complete Company Profile',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.dark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Verified company profiles can publish tenders and review subcontractor bids.',
                        style: TextStyle(fontSize: 13.5, color: AppColors.textMuted),
                      ),
                      const SizedBox(height: 18),

                      if (err != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: AppColors.errorSoft,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.error),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.error_outline, color: AppColors.error),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  err,
                                  style: const TextStyle(color: Color(0xFF991B1B), fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      _section('Basic Information'),
                      TextFormField(
                        controller: controller.nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Company Name *',
                          hintText: 'e.g. Apex Builders Pvt Ltd',
                        ),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Company name is required' : null,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: controller.contactEmailCtrl,
                              keyboardType: TextInputType.emailAddress,
                              decoration: const InputDecoration(
                                labelText: 'Official Email *',
                                hintText: 'projects@company.com',
                              ),
                              validator: (v) => (v == null || !v.contains('@'))
                                  ? 'Valid email required'
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: controller.contactPhoneCtrl,
                              keyboardType: TextInputType.phone,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(10),
                              ],
                              decoration: const InputDecoration(
                                labelText: 'Contact Phone *',
                                hintText: '9876543210',
                              ),
                              validator: (v) => (v == null || v.trim().length < 10)
                                  ? 'Valid 10-digit phone required'
                                  : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: controller.alternatePhoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Alternate Phone',
                          hintText: 'Optional landline or backup phone',
                        ),
                      ),

                      const SizedBox(height: 20),
                      _section('Legal & Tax Registration'),
                      TextFormField(
                        controller: controller.registrationNumberCtrl,
                        decoration: const InputDecoration(
                          labelText: 'CIN / Registration No.',
                          hintText: 'U45200PB2021PTC053912',
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: controller.gstNumberCtrl,
                              decoration: const InputDecoration(
                                labelText: 'GST Number',
                                hintText: '29AABCA1234F1Z5',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: controller.panNumberCtrl,
                              decoration: const InputDecoration(
                                labelText: 'PAN Number',
                                hintText: 'AABCA1234F',
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),
                      _section('Office Address'),
                      TextFormField(
                        controller: controller.addressCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Street / Office Address',
                          hintText: 'Plot 14, Industrial Area',
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: controller.cityCtrl,
                              decoration: const InputDecoration(labelText: 'City', hintText: 'Bengaluru'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: controller.stateCtrl,
                              decoration: const InputDecoration(labelText: 'State', hintText: 'Karnataka'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: controller.pincodeCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(labelText: 'Pincode', hintText: '560001'),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),
                      _section('Operations & Profile'),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: controller.businessType.value,
                              decoration: const InputDecoration(labelText: 'Business Type'),
                              items: CompanyProfileController.businessTypes
                                  .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                                  .toList(),
                              onChanged: (v) => controller.businessType.value = v,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: controller.teamSizeRange.value,
                              decoration: const InputDecoration(labelText: 'Team Size'),
                              items: CompanyProfileController.teamSizes
                                  .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                                  .toList(),
                              onChanged: (v) => controller.teamSizeRange.value = v,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: controller.yearEstablishedCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Year Established', hintText: '2016'),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: controller.specializationsCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Specializations (comma separated)',
                          hintText: 'Commercial Buildings, Civil Infra, Industrial',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: controller.operationalAreasCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Operational Cities (comma separated)',
                          hintText: 'Bengaluru, Chennai, Hyderabad',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: controller.descriptionCtrl,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'About Company',
                          hintText: 'Brief summary of active projects and construction capabilities...',
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: saving
                              ? null
                              : () => controller.submit(
                                    formKey: _formKey,
                                    isInitialSetup: widget.isInitialSetup,
                                  ),
                          child: saving
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                                )
                              : Text(isEdit ? 'Save Company Details' : 'Save & Enter Portal'),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }

  Widget _section(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w800,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}
