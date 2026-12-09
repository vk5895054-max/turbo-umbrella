import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/api_error_parser.dart';
import '../../data/repositories/company_repository.dart';

class TenderController extends GetxController {
  final CompanyRepository _repo = CompanyRepository();

  final loading = true.obs;
  final profile = Rxn<Map<String, dynamic>>();
  final tenders = <Map<String, dynamic>>[].obs;

  final searchQuery = ''.obs;
  final statusFilter = 'all'.obs; // all | open | awarded | closed
  final searchCtrl = TextEditingController();

  // Applications for a selected tender
  final appsLoading = false.obs;
  final tenderApps = <Map<String, dynamic>>[].obs;
  final appFilter = 'all'.obs; // all | pending | shortlisted | accepted | rejected

  bool get isVerified =>
      (profile.value?['verificationStatus'] ?? 'pending').toString().toLowerCase() ==
      'verified';

  @override
  void onInit() {
    super.onInit();
    loadAll();
  }

  @override
  void onClose() {
    searchCtrl.dispose();
    super.onClose();
  }

  Future<void> loadAll() async {
    loading.value = true;
    try {
      final results = await Future.wait([
        _repo.getMyProfiles().catchError((_) => <Map<String, dynamic>>[]),
        _repo.getMyTenders().catchError((_) => <Map<String, dynamic>>[]),
      ]);
      final profiles = results[0];
      profile.value = profiles.isNotEmpty ? profiles.first : null;
      tenders.assignAll(results[1]);
    } catch (e) {
      Get.snackbar(
        'Error',
        ApiErrorParser.extractMessage(e, fallback: 'Failed to load company tenders.'),
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      loading.value = false;
    }
  }

  List<Map<String, dynamic>> get filteredTenders {
    final q = searchQuery.value.trim().toLowerCase();
    final filter = statusFilter.value;

    return tenders.where((t) {
      final st = (t['status'] ?? 'open').toString().toLowerCase();
      if (filter == 'open' && st != 'open' && st != 'applications_received') {
        return false;
      }
      if (filter == 'awarded' && st != 'awarded' && st != 'in_progress') {
        return false;
      }
      if (filter == 'closed' && st != 'closed' && st != 'cancelled' && st != 'completed') {
        return false;
      }
      if (q.isEmpty) return true;

      final title = (t['title'] ?? '').toString().toLowerCase();
      final site = t['site'] is Map ? t['site'] as Map : {};
      final city = (site['city'] ?? '').toString().toLowerCase();
      final state = (site['state'] ?? '').toString().toLowerCase();
      final siteName = (site['name'] ?? '').toString().toLowerCase();
      final roles = t['roles'] is List
          ? (t['roles'] as List)
              .map((r) => r is Map ? (r['trade'] ?? '') : r.toString())
              .join(' ')
              .toLowerCase()
          : '';
      return title.contains(q) ||
          city.contains(q) ||
          state.contains(q) ||
          siteName.contains(q) ||
          roles.contains(q);
    }).toList();
  }

  int countByFilter(String filter) {
    if (filter == 'all') return tenders.length;
    return tenders.where((t) {
      final st = (t['status'] ?? 'open').toString().toLowerCase();
      return switch (filter) {
        'open' => st == 'open' || st == 'applications_received',
        'awarded' => st == 'awarded' || st == 'in_progress',
        'closed' => st == 'closed' || st == 'cancelled' || st == 'completed',
        _ => true,
      };
    }).length;
  }

  int get totalBidsCount => tenders.fold<int>(
        0,
        (sum, t) => sum + ((t['applicationCount'] as num?)?.toInt() ?? 0),
      );

  Future<bool> saveTender({
    String? tenderId,
    required Map<String, dynamic> payload,
  }) async {
    try {
      if (tenderId != null && tenderId.isNotEmpty) {
        await _repo.updateTender(tenderId, payload);
        Get.snackbar(
          'Updated',
          'Tender post updated successfully!',
          backgroundColor: AppColors.success,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
        );
      } else {
        await _repo.createTender(payload);
        Get.snackbar(
          'Published',
          'Tender posted! Verified subcontractors can now bid.',
          backgroundColor: AppColors.success,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
        );
      }
      await loadAll();
      return true;
    } catch (e) {
      final msg = ApiErrorParser.extractMessage(e, fallback: 'Failed to save tender.');
      final isUnverified = msg.contains('PROFILE_NOT_VERIFIED');
      Get.snackbar(
        isUnverified ? 'Verification Required' : 'Error',
        isUnverified
            ? 'Your company profile is pending admin verification before posting tenders.'
            : msg,
        backgroundColor: AppColors.error,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
      return false;
    }
  }

  Future<void> closeTender(String tenderId) async {
    try {
      await _repo.closeTender(tenderId);
      Get.snackbar(
        'Tender Closed',
        'No further subcontractor bids will be accepted.',
        backgroundColor: AppColors.textPrimary,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
      await loadAll();
    } catch (e) {
      Get.snackbar(
        'Error',
        ApiErrorParser.extractMessage(e),
        backgroundColor: AppColors.error,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  Future<void> cancelTender(String tenderId) async {
    try {
      await _repo.cancelTender(tenderId);
      Get.snackbar(
        'Tender Cancelled',
        'Tender status updated to cancelled.',
        backgroundColor: AppColors.textPrimary,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
      await loadAll();
    } catch (e) {
      Get.snackbar(
        'Error',
        ApiErrorParser.extractMessage(e),
        backgroundColor: AppColors.error,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  // ===================== TENDER APPLICATIONS =====================

  Future<void> loadApplicationsForTender(String tenderId) async {
    appsLoading.value = true;
    appFilter.value = 'all';
    try {
      final list = await _repo.getTenderApplications(tenderId);
      tenderApps.assignAll(list);
    } catch (e) {
      Get.snackbar(
        'Error',
        ApiErrorParser.extractMessage(e, fallback: 'Failed to load subcontractor bids.'),
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      appsLoading.value = false;
    }
  }

  List<Map<String, dynamic>> get filteredApplications {
    final f = appFilter.value;
    if (f == 'all') return tenderApps;
    return tenderApps.where((a) {
      final st = (a['status'] ?? 'pending').toString().toLowerCase();
      if (f == 'accepted') return st == 'accepted' || st == 'awarded';
      return st == f;
    }).toList();
  }

  Future<void> updateBidStatus({
    required String tenderId,
    required String applicationId,
    required String status,
    String? remarks,
  }) async {
    try {
      await _repo.updateTenderApplicationStatus(
        applicationId: applicationId,
        status: status,
        reviewRemarks: remarks,
      );
      Get.snackbar(
        'Updated',
        'Bid marked as ${status.capitalizeFirst}.',
        backgroundColor: AppColors.success,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
      await loadApplicationsForTender(tenderId);
      await loadAll();
    } catch (e) {
      Get.snackbar(
        'Error',
        ApiErrorParser.extractMessage(e),
        backgroundColor: AppColors.error,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  Future<void> awardTenderBid({
    required String tenderId,
    required String applicationId,
    required String subcontractorName,
  }) async {
    try {
      await _repo.awardTender(tenderId: tenderId, applicationId: applicationId);
      Get.snackbar(
        'Tender Awarded',
        'Tender awarded to $subcontractorName!',
        backgroundColor: AppColors.success,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
      await loadApplicationsForTender(tenderId);
      await loadAll();
    } catch (e) {
      Get.snackbar(
        'Error',
        ApiErrorParser.extractMessage(e),
        backgroundColor: AppColors.error,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }
}
