import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/api_error_parser.dart';
import '../../data/repositories/company_repository.dart';
import '../tenders/company_home_view.dart';
import '../tenders/tender_controller.dart';

class CompanyProfileController extends GetxController {
  final CompanyRepository _repo = CompanyRepository();

  final nameCtrl = TextEditingController();
  final contactEmailCtrl = TextEditingController();
  final contactPhoneCtrl = TextEditingController();
  final alternatePhoneCtrl = TextEditingController();
  final registrationNumberCtrl = TextEditingController();
  final gstNumberCtrl = TextEditingController();
  final panNumberCtrl = TextEditingController();
  final addressCtrl = TextEditingController();
  final cityCtrl = TextEditingController();
  final stateCtrl = TextEditingController();
  final pincodeCtrl = TextEditingController();
  final yearEstablishedCtrl = TextEditingController();
  final specializationsCtrl = TextEditingController();
  final operationalAreasCtrl = TextEditingController();
  final descriptionCtrl = TextEditingController();

  final businessType = RxnString();
  final teamSizeRange = RxnString();
  final saving = false.obs;
  final error = RxnString();
  final existingProfile = Rxn<Map<String, dynamic>>();

  static const businessTypes = [
    'Private Limited',
    'Public Limited',
    'Proprietorship',
    'Partnership',
    'LLP',
    'Other',
  ];

  static const teamSizes = [
    '1-10',
    '10-50',
    '50-100',
    '100-250',
    '250-500',
    '500+',
  ];

  @override
  void onClose() {
    nameCtrl.dispose();
    contactEmailCtrl.dispose();
    contactPhoneCtrl.dispose();
    alternatePhoneCtrl.dispose();
    registrationNumberCtrl.dispose();
    gstNumberCtrl.dispose();
    panNumberCtrl.dispose();
    addressCtrl.dispose();
    cityCtrl.dispose();
    stateCtrl.dispose();
    pincodeCtrl.dispose();
    yearEstablishedCtrl.dispose();
    specializationsCtrl.dispose();
    operationalAreasCtrl.dispose();
    descriptionCtrl.dispose();
    super.onClose();
  }

  void prefill({
    Map<String, dynamic>? profile,
    String? initialName,
    String? initialPhone,
  }) {
    existingProfile.value = profile;
    final p = profile ?? {};

    nameCtrl.text = p['name']?.toString() ?? initialName ?? '';
    contactEmailCtrl.text = p['contactEmail']?.toString() ?? '';
    contactPhoneCtrl.text = p['contactPhone']?.toString() ?? initialPhone ?? '';
    alternatePhoneCtrl.text = p['alternatePhone']?.toString() ?? '';
    registrationNumberCtrl.text = p['registrationNumber']?.toString() ?? '';
    gstNumberCtrl.text = p['gstNumber']?.toString() ?? '';
    panNumberCtrl.text = p['panNumber']?.toString() ?? '';
    addressCtrl.text = p['address']?.toString() ?? '';
    cityCtrl.text = p['city']?.toString() ?? '';
    stateCtrl.text = p['state']?.toString() ?? '';
    pincodeCtrl.text = p['pincode']?.toString() ?? '';
    yearEstablishedCtrl.text = p['yearEstablished']?.toString() ?? '';

    final specList = p['specializations'] is List
        ? List<String>.from(p['specializations'])
        : <String>[];
    specializationsCtrl.text = specList.join(', ');

    final areaList = p['operationalAreas'] is List
        ? List<String>.from(p['operationalAreas'])
        : <String>[];
    operationalAreasCtrl.text = areaList.join(', ');

    descriptionCtrl.text = p['description']?.toString() ?? '';

    final bType = p['businessType']?.toString();
    businessType.value = businessTypes.firstWhereOrNull(
      (e) => e.toLowerCase() == (bType ?? '').trim().toLowerCase(),
    );
    final tSize = p['teamSizeRange']?.toString();
    teamSizeRange.value = teamSizes.firstWhereOrNull(
      (e) => e.toLowerCase() == (tSize ?? '').trim().toLowerCase(),
    );
  }

  Future<void> submit({
    required GlobalKey<FormState> formKey,
    required bool isInitialSetup,
  }) async {
    if (!formKey.currentState!.validate()) return;
    saving.value = true;
    error.value = null;

    final body = <String, dynamic>{
      'name': nameCtrl.text.trim(),
      'contactEmail': contactEmailCtrl.text.trim(),
      'contactPhone': contactPhoneCtrl.text.trim(),
      if (alternatePhoneCtrl.text.trim().isNotEmpty)
        'alternatePhone': alternatePhoneCtrl.text.trim(),
      if (registrationNumberCtrl.text.trim().isNotEmpty)
        'registrationNumber': registrationNumberCtrl.text.trim(),
      if (gstNumberCtrl.text.trim().isNotEmpty)
        'gstNumber': gstNumberCtrl.text.trim().toUpperCase(),
      if (panNumberCtrl.text.trim().isNotEmpty)
        'panNumber': panNumberCtrl.text.trim().toUpperCase(),
      if (addressCtrl.text.trim().isNotEmpty) 'address': addressCtrl.text.trim(),
      if (cityCtrl.text.trim().isNotEmpty) 'city': cityCtrl.text.trim(),
      if (stateCtrl.text.trim().isNotEmpty) 'state': stateCtrl.text.trim(),
      if (pincodeCtrl.text.trim().isNotEmpty) 'pincode': pincodeCtrl.text.trim(),
      if (businessType.value != null) 'businessType': businessType.value,
      if (yearEstablishedCtrl.text.trim().isNotEmpty)
        'yearEstablished': int.tryParse(yearEstablishedCtrl.text.trim()),
      if (teamSizeRange.value != null) 'teamSizeRange': teamSizeRange.value,
      if (specializationsCtrl.text.trim().isNotEmpty)
        'specializations': specializationsCtrl.text
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList(),
      if (operationalAreasCtrl.text.trim().isNotEmpty)
        'operationalAreas': operationalAreasCtrl.text
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList(),
      if (descriptionCtrl.text.trim().isNotEmpty)
        'description': descriptionCtrl.text.trim(),
    };

    try {
      final existingId = existingProfile.value?['id']?.toString();
      if (existingId != null && existingId.isNotEmpty) {
        await _repo.updateCompanyProfile(existingId, body);
      } else {
        await _repo.createCompanyProfile(body);
      }

      Get.snackbar(
        'Saved',
        existingId != null
            ? 'Company details updated!'
            : 'Company profile created successfully!',
        backgroundColor: AppColors.success,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );

      if (isInitialSetup) {
        Get.offAll(() => const CompanyHomeView());
      } else {
        if (Get.isRegistered<TenderController>()) {
          await Get.find<TenderController>().loadAll();
        }
        Get.back(result: true);
      }
    } catch (e) {
      error.value = ApiErrorParser.extractMessage(
        e,
        fallback: 'Failed to save company details.',
      );
    } finally {
      saving.value = false;
    }
  }
}
