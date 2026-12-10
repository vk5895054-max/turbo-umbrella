import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/repositories/site_operations_repository.dart';

class ProjectsController extends GetxController {
  final SiteOperationsRepository _repo = SiteOperationsRepository();

  final loading = true.obs;
  final searchQuery = ''.obs;
  final searchCtrl = TextEditingController();

  final projects = <Map<String, dynamic>>[].obs;
  final sites = <Map<String, dynamic>>[].obs;

  // Per-site maps
  final workersBySite = <String, List<Map<String, dynamic>>>{}.obs;
  final attendanceBySite =
      <String, Map<String, Map<String, Map<String, dynamic>>>>{}.obs;
  final paymentsBySite = <String, List<Map<String, dynamic>>>{}.obs;
  final stockBySite = <String, List<Map<String, dynamic>>>{}.obs;
  final inventoryBySite = <String, List<Map<String, dynamic>>>{}.obs;
  final requestsBySite = <String, List<Map<String, dynamic>>>{}.obs;
  final fleetMachines = <Map<String, dynamic>>[].obs;
  final fleetLogsBySite = <String, List<Map<String, dynamic>>>{}.obs;
  final siteDocumentsBySite = <String, List<Map<String, dynamic>>>{}.obs;

  // Cashbook entries
  final cashEntries = <Map<String, dynamic>>[].obs;
  final partySearch = ''.obs;
  final partyRows = <Map<String, dynamic>>[].obs;
  final selectedParty = 0.obs;

  // Controller references
  final accountCtrl = AccountsController.obs.obs;

  @override
  void onInit() {
    super.onInit();
    fetchProjects();
  }

  Future<void> fetchProjects() async {
    loading.value = true;
    try {
      final list = await _repo.getProjects();
      projects.assignAll(list);
    } catch (e) {
      print('Error fetching projects: $e');
    } finally {
      loading.value = false;
    }
  }

  Future<Map<String, dynamic>> createProject(Map<String, dynamic> body) async {
    loading.value = true;
    try {
      final result = await _repo.createProject(body);
      projects.insert(0, result['data'] ?? result);
      return result;
    } catch (e) {
      print('Error creating project: $e');
      return {'success': false, 'message': e.toString()};
    } finally {
      loading.value = false;
    }
  }

  Future<Map<String, dynamic>> updateProject(String id, Map<String, dynamic> body) async {
    loading.value = true;
    try {
      final result = await _repo.updateProject(id, body);
      final idx = projects.indexWhere((p) => p['id'].toString() == id);
      if (idx != -1) {
        projects[idx] = result['data'] ?? result;
      }
      return result;
    } catch (e) {
      print('Error updating project: $e');
      return {'success': false, 'message': e.toString()};
    } finally {
      loading.value = false;
    }
  }

  Future<Map<String, dynamic>> deleteProject(String id) async {
    loading.value = true;
    try {
      final result = await _repo.deleteProject(id);
      projects.removeWhere((p) => p['id'].toString() == id);
      return result;
    } catch (e) {
      print('Error deleting project: $e');
      return {'success': false, 'message': e.toString()};
    } finally {
      loading.value = false;
    }
  }

  Future<Map<String, dynamic>> createSite(Map<String, dynamic> body) async {
    loading.value = true;
    try {
      final result = await _repo.createSite(body);
      sites.insert(0, result['data'] ?? result);
      return result;
    } catch (e) {
      print('Error creating site: $e');
      return {'success': false, 'message': e.toString()};
    } finally {
      loading.value = false;
    }
  }

  Future<Map<String, dynamic>> updateSite(String id, Map<String, dynamic> body) async {
    loading.value = true;
    try {
      final result = await _repo.updateSite(id, body);
      final idx = sites.indexWhere((p) => p['id'].toString() == id);
      if (idx != -1) {
        sites[idx] = result['data'] ?? result;
      }
      return result;
    } catch (e) {
      print('Error updating site: $e');
      return {'success': false, 'message': e.toString()};
    } finally {
      loading.value = false;
    }
  }

  Future<Map<String, dynamic>> addWorker(Map<String, dynamic> body) async {
    loading.value = true;
    try {
      final result = await _repo.addWorker(body);
      workersBySite.putIfAbsent(result['siteId'] ?? '', () => []).add(result['worker']);
      return result;
    } catch (e) {
      print('Error adding worker: $e');
      return {'success': false, 'message': e.toString()};
    } finally {
      loading.value = false;
    }
  }

  Future<Map<String, dynamic>> workerAttendanceSummary(String siteId, String date) async {
    loading.value = true;
    try {
      final result = await _repo.workerAttendanceSummary(siteId, date);
      return result;
    } catch (e) {
      print('Error getting worker attendance summary: $e');
      return {'success': false, 'message': e.toString()};
    } finally {
      loading.value = false;
    }
  }

  Future<Map<String, dynamic>> addWorkerPayment(String workerId, Map<String, dynamic> body) async {
    loading.value = true;
    try {
      final result = await _repo.addWorkerPayment(workerId, body);
      return result;
    } catch (e) {
      print('Error adding worker payment: $e');
      return {'success': false, 'message': e.toString()};
    } finally {
      loading.value = false;
    }
  }

  Future<Map<String, dynamic>> deleteWorkerPayment(String paymentId) async {
    loading.value = true;
    try {
      final result = await _repo.deleteWorkerPayment(paymentId);
      return result;
    } catch (e) {
      print('Error deleting worker payment: $e');
      return {'success': false, 'message': e.toString()};
    } finally {
      loading.value = false;
    }
  }

  Future<Map<String, dynamic>> markAttendance(Map<String, dynamic> body) async {
    loading.value = true;
    try {
      final result = await _repo.markAttendance(body);
      return result;
    } catch (e) {
      print('Error marking attendance: $e');
      return {'success': false, 'message': e.toString()};
    } finally {
      loading.value = false;
    }
  }

  Future<Map<String, dynamic>> markAllPresent(Map<String, dynamic> body) async {
    loading.value = true;
    try {
      final result = await _repo.markAllPresent(body);
      return result;
    } catch (e) {
      print('Error marking all present: $e');
      return {'success': false, 'message': e.toString()};
    } finally {
      loading.value = false;
    }
  }

  Future<Map<String, dynamic>> adjustOvertime(Map<String, dynamic> body) async {
    loading.value = true;
    try {
      final result = await _repo.adjustOvertime(body);
      return result;
    } catch (e) {
      print('Error adjusting overtime: $e');
      return {'success': false, 'message': e.toString()};
    } finally {
      loading.value = false;
    }
  }

  Future<Map<String, dynamic>> markAttendance(String siteId) async {
    loading.value = true;
    try {
      final result = await _repo.markAttendance(siteId);
      return result;
    } catch (e) {
      print('Error marking attendance: $e');
      return {'success': false, 'message': e.toString()};
    } finally {
      loading.value = false;
    }
  }
    loading.value = true;
    try {
      final result = await _repo.createCashEntry(body);
      cashEntries.insert(0, result['data'] ?? result);
      return result;
    } catch (e) {
      print('Error creating cash entry: $e');
      return {'success': false, 'message': e.toString()};
    } finally {
      loading.value = false;
    }
  }

  Future<Map<String, dynamic>> updateCashEntry(String id, Map<String, dynamic> body) async {
    loading.value = true;
    try {
      final result = await _repo.updateCashEntry(id, body);
      final idx = cashEntries.indexWhere((p) => p['id'].toString() == id);
      if (idx != -1) {
        cashEntries[idx] = result['data'] ?? result;
      }
      return result;
    } catch (e) {
      print('Error updating cash entry: $e');
      return {'success': false, 'message': e.toString()};
    } finally {
      loading.value = false;
    }
  }

  Future<Map<String, dynamic>> deleteCashEntry(String id) async {
    loading.value = true;
    try {
      final result = await _repo.deleteCashEntry(id);
      cashEntries.removeWhere((p) => p['id'].toString() == id);
      return result;
    } catch (e) {
      print('Error deleting cash entry: $e');
      return {'success': false, 'message': e.toString()};
    } finally {
      loading.value = false;
    }
  }

  Future<Map<String, dynamic>> workerAttendanceSummary(String siteId, String date) async {
    loading.value = true;
    try {
      final result = await _repo.workerAttendanceSummary(siteId, date);
      return result;
    } catch (e) {
      print('Error getting worker attendance summary: $e');
      return {'success': false, 'message': e.toString()};
    } finally {
      loading.value = false;
    }
  }

  Future<Map<String, dynamic>> toggleCloseMonth(String monthId) async {
    loading.value = true;
    try {
      final result = await _repo.toggleCloseMonth(monthId);
      return result;
    } catch (e) {
      print('Error toggling close month: $e');
      return {'success': false, 'message': e.toString()};
    } finally {
      loading.value = false;
    }
  }

  Future<Map<String, dynamic>> advanceMaterialRequest(String requestId) async {
    loading.value = true;
    try {
      final result = await _repo.advanceMaterialRequest(requestId);
      return result;
    } catch (e) {
      print('Error advancing material request: $e');
      return {'success': false, 'message': e.toString()};
    } finally {
      loading.value = false;
    }
  }
}