import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import '../../data/repositories/hiring_repository.dart';

class HiringController extends GetxController {
  final HiringRepository _repo = HiringRepository();

  final loading = true.obs;
  final selectedTab = 0.obs; // 0: Jobs, 1: Subcontract Work, 2: Chats

  final jobs = <Map<String, dynamic>>[].obs;
  final applicantsByJob = <String, List<Map<String, dynamic>>>{}.obs;

  final workPosts = <Map<String, dynamic>>[].obs;
  final workApplications = <Map<String, dynamic>>[].obs;

  final activeChatMessages = <Map<String, dynamic>>[].obs;
  final chatLoading = false.obs;

  // Job status counts
  final jobStatusCounts = <String, int>{
    'active': 0,
    'closed': 0,
    'draft': 0,
    'total': 0,
  }.obs;
  final jobStatusLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadAll();
  }

  Future<void> loadAll({bool silent = false}) async {
    if (!silent) loading.value = true;
    try {
      final results = await Future.wait([
        _repo.getJobs(),
        _repo.getWorkPosts(),
        _repo.getWorkApplications(),
        _repo.getJobStatusCounts(),
      ]);
      final jobList = results[0] as List<Map<String, dynamic>>;
      jobs.assignAll(jobList);
      workPosts.assignAll(results[1] as List<Map<String, dynamic>>);
      workApplications.assignAll(results[2] as List<Map<String, dynamic>>);
      final statusCounts = results[3] as Map<String, int>;
      jobStatusCounts.assignAll(statusCounts);
      jobStatusLoading.value = false;

      final appMap = <String, List<Map<String, dynamic>>>{};
      await Future.wait(jobList.map((j) async {
        final jid = j['id'].toString();
        appMap[jid] = await _repo.getJobApplicants(jid);
      }));
      applicantsByJob.assignAll(appMap);
    } catch (_) {
    } finally {
      if (!silent) loading.value = false;
    }
  }

  /// Refresh in the background without showing the full-screen loader.
  Future<void> refreshApplications() => loadAll(silent: true);

  /// Applications waiting for a company decision (jobs + subcontract work).
  int get pendingApplicationsCount {
    var count = 0;
    for (final apps in applicantsByJob.values) {
      count += apps
          .where((a) => (a['status'] ?? '').toString() == 'pending')
          .length;
    }
    count += workApplications
        .where((a) => (a['status'] ?? '').toString() == 'pending')
        .length;
    return count;
  }

  int get activeJobsCount =>
      jobs.where((j) => j['status'] == 'active').length;

  int get openWorkPostsCount =>
      workPosts.where((w) => w['active'] == true).length;

  List<Map<String, dynamic>> applicantsForJob(String jobId) =>
      applicantsByJob[jobId] ?? const [];

  List<Map<String, dynamic>> applicationsForWork(String postId) =>
      workApplications.where((a) => a['postId'].toString() == postId).toList();

  List<Map<String, dynamic>> get shortlistedAndHiredThreads {
    final threads = <Map<String, dynamic>>[];
    for (final j in jobs) {
      final jid = j['id'].toString();
      final apps = applicantsByJob[jid] ?? [];
      for (final a in apps) {
        final st = (a['status'] ?? '').toString();
        if (st == 'shortlisted' || st == 'hired') {
          threads.add({
            'key': 'job:$jid:${a['id']}',
            'name': a['name'] ?? 'Applicant',
            'headline': '${j['title']} · ${a['currentCompany'] ?? ''}',
            'status': st,
            'seed':
                "Hi, I've applied for the ${j['title']} role. Could we discuss the site and salary details?",
          });
        }
      }
    }
    for (final w in workPosts) {
      final wid = w['id'].toString();
      final apps = workApplications.where((a) => a['postId'].toString() == wid);
      for (final a in apps) {
        final st = (a['status'] ?? '').toString();
        if (st == 'shortlisted' || st == 'hired') {
          threads.add({
            'key': 'work:$wid:${a['id']}',
            'name': a['name'] ?? 'Contractor',
            'headline': '${w['title']} · ${a['company'] ?? ''}',
            'status': st,
            'seed':
                "Hello, I've submitted a quote for ${w['title']}. Can we go over the scope and site access?",
          });
        }
      }
    }
    return threads;
  }

  // ---- Jobs CRUD ----

  Future<bool> createJob(Map<String, dynamic> body) async {
    await _repo.createJob(body);
    await loadAll();
    Get.snackbar(
      'Job Posted',
      '${body['title']} is now accepting applications.',
      backgroundColor: AppColors.success,
      colorText: Colors.white,
      snackPosition: SnackPosition.BOTTOM,
    );
    return true;
  }

  Future<void> updateJob(String jobId, Map<String, dynamic> body) async {
    await _repo.updateJob(jobId, body);
    await loadAll();
    Get.snackbar('Updated', 'Job posting updated.', snackPosition: SnackPosition.BOTTOM);
  }

  Future<void> toggleJobStatus(String jobId) async {
    final idx = jobs.indexWhere((j) => j['id'].toString() == jobId);
    if (idx == -1) return;
    final isActive = jobs[idx]['status'] == 'active';
    final nextStatus = isActive ? 'closed' : 'active';
    await _repo.updateJob(jobId, {'status': nextStatus});
    await loadAll();
    Get.snackbar(
      isActive ? 'Job Closed' : 'Job Reopened',
      isActive ? 'No new applications will be accepted.' : 'Applications reopened.',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  Future<void> deleteJob(String jobId) async {
    await _repo.deleteJob(jobId);
    await loadAll();
    Get.snackbar('Deleted', 'Job posting deleted.', snackPosition: SnackPosition.BOTTOM);
  }

  Future<void> updateJobApplicantStatus({
    required String jobId,
    required String applicantId,
    required String status,
  }) async {
    await _repo.updateJobApplicantStatus(
      jobId: jobId,
      applicantId: applicantId,
      status: status,
    );
    final updated = await _repo.getJobApplicants(jobId);
    applicantsByJob[jobId] = updated;
    applicantsByJob.refresh();
    Get.snackbar(
      'Applicant Updated',
      'Status changed to ${status.capitalizeFirst}.',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  Future<void> deleteJobApplicant(String jobId, String applicantId) async {
    await _repo.deleteJobApplicant(jobId, applicantId);
    applicantsByJob[jobId] = await _repo.getJobApplicants(jobId);
    applicantsByJob.refresh();
  }

  // ---- Subcontract Work Posts CRUD ----

  Future<bool> createWorkPost(Map<String, dynamic> body) async {
    await _repo.createWorkPost(body);
    await loadAll();
    Get.snackbar(
      'Subcontract Posted',
      '${body['title']} published.',
      backgroundColor: AppColors.success,
      colorText: Colors.white,
      snackPosition: SnackPosition.BOTTOM,
    );
    return true;
  }

  Future<void> updateWorkPost(String postId, Map<String, dynamic> body) async {
    await _repo.updateWorkPost(postId, body);
    await loadAll();
    Get.snackbar('Updated', 'Work post updated.', snackPosition: SnackPosition.BOTTOM);
  }

  Future<void> toggleWorkPostStatus(String postId) async {
    final idx = workPosts.indexWhere((w) => w['id'].toString() == postId);
    if (idx == -1) return;
    final isActive = workPosts[idx]['active'] == true;
    await _repo.updateWorkPost(postId, {'active': !isActive});
    await loadAll();
    Get.snackbar(
      isActive ? 'Work Post Closed' : 'Work Post Reopened',
      isActive ? 'No further bids accepted.' : 'Work post reopened.',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  Future<void> deleteWorkPost(String postId) async {
    await _repo.deleteWorkPost(postId);
    await loadAll();
    Get.snackbar('Deleted', 'Work post deleted.', snackPosition: SnackPosition.BOTTOM);
  }

  Future<void> updateWorkApplicationStatus({
    required String applicationId,
    required String status,
  }) async {
    await _repo.updateWorkApplicationStatus(
      applicationId: applicationId,
      status: status,
    );
    workApplications.assignAll(await _repo.getWorkApplications());
    Get.snackbar(
      'Applicant Updated',
      'Marked as ${status.capitalizeFirst}.',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  // ---- Applicant Chats ----

  Future<void> loadApplicantChat(String chatKey, {String? seed}) async {
    chatLoading.value = true;
    try {
      final msgs = await _repo.getApplicantChatMessages(chatKey, seedMessage: seed);
      activeChatMessages.assignAll(msgs);
    } finally {
      chatLoading.value = false;
    }
  }

  Future<void> sendApplicantMessage(String chatKey, String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    await _repo.sendApplicantChatMessage(chatKey, trimmed);
    activeChatMessages.assignAll(await _repo.getApplicantChatMessages(chatKey));
  }

  /// Generates job description using external AI service
  Future<String?> generateJobDescription(Map<String, String> params) async {
    return _repo.generateJobDescription(params);
  }
}
