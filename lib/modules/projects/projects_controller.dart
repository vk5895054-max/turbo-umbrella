import 'package:flutter/material.dart';
import 'package:get/get.dart';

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

  // Cashbook, parties & closed months
  final cashEntries = <Map<String, dynamic>>[].obs;
  final cashEdits = <Map<String, dynamic>>[].obs;
  final parties = <Map<String, dynamic>>[].obs;
  final closedMonths = <String>[].obs;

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

  // ===================== COMPUTED GETTERS =====================

  List<Map<String, dynamic>> get filteredProjects {
    final q = searchQuery.value.trim().toLowerCase();
    if (q.isEmpty) return projects;
    return projects.where((p) {
      final name = (p['name'] ?? '').toString().toLowerCase();
      final client = (p['client'] ?? '').toString().toLowerCase();
      final loc = (p['location'] ?? '').toString().toLowerCase();
      return name.contains(q) || client.contains(q) || loc.contains(q);
    }).toList();
  }

  int get activeSitesCount =>
      sites.where((s) => s['status'] == 'active').length;

  int get overallProgress {
    if (sites.isEmpty) return 0;
    final total = sites.fold<int>(
      0,
      (sum, s) => sum + ((s['progress'] as num?)?.toInt() ?? 0),
    );
    return (total / sites.length).round();
  }

  int get totalWorkersMarkedToday {
    final today = AppFormatters.todayIso();
    var count = 0;
    for (final s in sites) {
      final sid = s['id'].toString();
      final dayAtt = attendanceBySite[sid]?[today] ?? {};
      for (final w in workersBySite[sid] ?? []) {
        if (dayAtt.containsKey(w['id'].toString())) count++;
      }
    }
    return count;
  }

  int get totalWorkersPresentToday {
    final today = AppFormatters.todayIso();
    var count = 0;
    for (final s in sites) {
      final sid = s['id'].toString();
      final dayAtt = attendanceBySite[sid]?[today] ?? {};
      for (final w in workersBySite[sid] ?? []) {
        final rec = dayAtt[w['id'].toString()];
        if (rec != null && rec['status'] != 'absent') count++;
      }
    }
    return count;
  }

  int get openMaterialRequestsCount {
    var count = 0;
    for (final list in requestsBySite.values) {
      count += list
          .where((r) => r['status'] == 'pending' || r['status'] == 'urgent')
          .length;
    }
    return count;
  }

  Map<String, dynamic> _extractItem(
    Map<String, dynamic> res,
    Map<String, dynamic> fallback,
  ) {
    if (res['data'] is Map) {
      return Map<String, dynamic>.from(res['data'] as Map);
    }
    if (res['id'] != null) {
      return Map<String, dynamic>.from(res);
    }
    return Map<String, dynamic>.from(fallback);
  }

  // ===================== LOAD ALL =====================

  Future<void> loadAll() async {
    loading.value = true;
    try {
      final results = await Future.wait([
        _repo.getProjects().catchError((_) => <Map<String, dynamic>>[]),
        _repo.getSites().catchError((_) => <Map<String, dynamic>>[]),
        _repo.getFleetMachines().catchError((_) => <Map<String, dynamic>>[]),
        _repo.getCashEntries().catchError((_) => <Map<String, dynamic>>[]),
        _repo.getCashEdits().catchError((_) => <Map<String, dynamic>>[]),
        _repo.getParties().catchError((_) => <Map<String, dynamic>>[]),
        _repo.getClosedMonths().catchError((_) => <String>[]),
      ]);

      projects.assignAll(results[0] as List<Map<String, dynamic>>);
      sites.assignAll(results[1] as List<Map<String, dynamic>>);
      fleetMachines.assignAll(results[2] as List<Map<String, dynamic>>);
      cashEntries.assignAll(results[3] as List<Map<String, dynamic>>);
      cashEdits.assignAll(results[4] as List<Map<String, dynamic>>);
      parties.assignAll(results[5] as List<Map<String, dynamic>>);
      closedMonths.assignAll(results[6] as List<String>);

      await Future.wait(sites.map((s) => _loadSiteData(s['id'].toString())));
    } catch (e) {
      debugPrint('Error loading projects data: $e');
    } finally {
      loading.value = false;
    }
  }

  Future<void> _loadSiteData(String siteId) async {
    try {
      final results = await Future.wait([
        _repo.getSiteWorkers(siteId).catchError((_) => <Map<String, dynamic>>[]),
        _repo.getSiteAttendance(siteId).catchError(
              (_) => <String, Map<String, Map<String, dynamic>>>{},
            ),
        _repo.getWorkerPayments(siteId).catchError((_) => <Map<String, dynamic>>[]),
        _repo.getSiteStock(siteId).catchError((_) => <Map<String, dynamic>>[]),
        _repo.getInventoryLedger(siteId).catchError((_) => <Map<String, dynamic>>[]),
        _repo.getMaterialRequests(siteId).catchError((_) => <Map<String, dynamic>>[]),
        _repo.getFleetLogs(siteId).catchError((_) => <Map<String, dynamic>>[]),
        _repo.getSiteDocuments(siteId).catchError((_) => <Map<String, dynamic>>[]),
      ]);

      workersBySite[siteId] = results[0] as List<Map<String, dynamic>>;
      attendanceBySite[siteId] =
          results[1] as Map<String, Map<String, Map<String, dynamic>>>;
      paymentsBySite[siteId] = results[2] as List<Map<String, dynamic>>;
      stockBySite[siteId] = results[3] as List<Map<String, dynamic>>;
      inventoryBySite[siteId] = results[4] as List<Map<String, dynamic>>;
      requestsBySite[siteId] = results[5] as List<Map<String, dynamic>>;
      fleetLogsBySite[siteId] = results[6] as List<Map<String, dynamic>>;
      siteDocumentsBySite[siteId] = results[7] as List<Map<String, dynamic>>;
    } catch (e) {
      debugPrint('Error loading site $siteId: $e');
    }
  }

  Future<void> fetchProjects() => loadAll();

  // ===================== PROJECTS & SITES CRUD =====================

  Future<Map<String, dynamic>> createProject(Map<String, dynamic> body) async {
    loading.value = true;
    try {
      final result = await _repo.createProject(body);
      projects.insert(0, _extractItem(result, body));
      return result;
    } catch (e) {
      debugPrint('Error creating project: $e');
      return {'success': false, 'message': e.toString()};
    } finally {
      loading.value = false;
    }
  }

  Future<Map<String, dynamic>> updateProject(
    String id,
    Map<String, dynamic> body,
  ) async {
    loading.value = true;
    try {
      final result = await _repo.updateProject(id, body);
      final idx = projects.indexWhere((p) => p['id'].toString() == id);
      if (idx != -1) {
        projects[idx] = _extractItem(result, {...projects[idx], ...body, 'id': id});
      }
      return result;
    } catch (e) {
      debugPrint('Error updating project: $e');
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
      sites.removeWhere((s) => s['projectId']?.toString() == id);
      return result;
    } catch (e) {
      debugPrint('Error deleting project: $e');
      return {'success': false, 'message': e.toString()};
    } finally {
      loading.value = false;
    }
  }

  Future<Map<String, dynamic>> createSite(Map<String, dynamic> body) async {
    loading.value = true;
    try {
      final result = await _repo.createSite(body);
      final created = _extractItem(result, body);
      sites.add(created);
      final sid = (created['id'] ?? '').toString();
      if (sid.isNotEmpty) {
        workersBySite.putIfAbsent(sid, () => []);
        attendanceBySite.putIfAbsent(sid, () => {});
        paymentsBySite.putIfAbsent(sid, () => []);
        stockBySite.putIfAbsent(sid, () => []);
        inventoryBySite.putIfAbsent(sid, () => []);
        requestsBySite.putIfAbsent(sid, () => []);
        fleetLogsBySite.putIfAbsent(sid, () => []);
        siteDocumentsBySite.putIfAbsent(sid, () => []);
      }
      return result;
    } catch (e) {
      debugPrint('Error creating site: $e');
      return {'success': false, 'message': e.toString()};
    } finally {
      loading.value = false;
    }
  }

  Future<Map<String, dynamic>> updateSite(
    String id,
    Map<String, dynamic> body,
  ) async {
    loading.value = true;
    try {
      final result = await _repo.updateSite(id, body);
      final idx = sites.indexWhere((s) => s['id'].toString() == id);
      if (idx != -1) {
        sites[idx] = _extractItem(result, {...sites[idx], ...body, 'id': id});
      }
      return result;
    } catch (e) {
      debugPrint('Error updating site: $e');
      return {'success': false, 'message': e.toString()};
    } finally {
      loading.value = false;
    }
  }

  Future<Map<String, dynamic>> deleteSite(String id) async {
    loading.value = true;
    try {
      final result = await _repo.deleteSite(id);
      sites.removeWhere((s) => s['id'].toString() == id);
      return result;
    } catch (e) {
      debugPrint('Error deleting site: $e');
      return {'success': false, 'message': e.toString()};
    } finally {
      loading.value = false;
    }
  }

  // ===================== WORKERS, ATTENDANCE & PAYMENTS =====================

  Future<Map<String, dynamic>> addWorker(
    String siteId,
    Map<String, dynamic> body,
  ) async {
    try {
      final result = await _repo.createSiteWorker(siteId, body);
      final created = _extractItem(result, body);
      workersBySite.putIfAbsent(siteId, () => []).add(created);
      workersBySite.refresh();
      return result;
    } catch (e) {
      debugPrint('Error adding worker: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> updateWorker(
    String siteId,
    String workerId,
    Map<String, dynamic> body,
  ) async {
    try {
      final result = await _repo.updateSiteWorker(siteId, workerId, body);
      final list = workersBySite[siteId] ?? [];
      final idx = list.indexWhere((w) => w['id'].toString() == workerId);
      if (idx != -1) {
        list[idx] = _extractItem(result, {...list[idx], ...body, 'id': workerId});
        workersBySite.refresh();
      }
      return result;
    } catch (e) {
      debugPrint('Error updating worker: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> deleteWorker(
    String siteId,
    String workerId,
  ) async {
    try {
      final result = await _repo.deleteSiteWorker(siteId, workerId);
      workersBySite[siteId]?.removeWhere((w) => w['id'].toString() == workerId);
      workersBySite.refresh();
      return result;
    } catch (e) {
      debugPrint('Error deleting worker: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> addWorkerPayment(
    String siteId,
    Map<String, dynamic> body,
  ) async {
    try {
      final result = await _repo.createWorkerPayment(siteId, body);
      final created = _extractItem(result, body);
      paymentsBySite.putIfAbsent(siteId, () => []).add(created);
      paymentsBySite.refresh();
      return result;
    } catch (e) {
      debugPrint('Error adding worker payment: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> deleteWorkerPayment(
    String siteId,
    String paymentId,
  ) async {
    try {
      final result = await _repo.deleteWorkerPayment(siteId, paymentId);
      paymentsBySite[siteId]?.removeWhere((p) => p['id'].toString() == paymentId);
      paymentsBySite.refresh();
      return result;
    } catch (e) {
      debugPrint('Error deleting worker payment: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> markAttendance({
    required String siteId,
    required String date,
    required String workerId,
    required String status,
    int? otHours,
  }) async {
    final siteAtt = attendanceBySite.putIfAbsent(siteId, () => {});
    final dayAtt = siteAtt.putIfAbsent(date, () => {});
    final existingOt = (dayAtt[workerId]?['otHours'] as num?)?.toInt() ?? 0;
    final nextOt = status == 'absent' ? 0 : (otHours ?? existingOt);
    dayAtt[workerId] = {'status': status, 'otHours': nextOt};
    attendanceBySite.refresh();

    try {
      return await _repo.markAttendance(
        siteId: siteId,
        date: date,
        workerId: workerId,
        status: status,
        otHours: nextOt,
      );
    } catch (e) {
      debugPrint('Error marking attendance: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> markAllPresent({
    required String siteId,
    required String date,
    required List<String> workerIds,
  }) async {
    final siteAtt = attendanceBySite.putIfAbsent(siteId, () => {});
    final dayAtt = siteAtt.putIfAbsent(date, () => {});
    for (final wid in workerIds) {
      if (!dayAtt.containsKey(wid)) {
        dayAtt[wid] = {'status': 'full', 'otHours': 0};
      }
    }
    attendanceBySite.refresh();

    try {
      return await _repo.markAllAttendancePresent(
        siteId: siteId,
        date: date,
        workerIds: workerIds,
      );
    } catch (e) {
      debugPrint('Error marking all present: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> adjustOvertime({
    required String siteId,
    required String date,
    required String workerId,
    required int delta,
  }) async {
    final siteAtt = attendanceBySite.putIfAbsent(siteId, () => {});
    final dayAtt = siteAtt.putIfAbsent(date, () => {});
    final existing = dayAtt[workerId];
    if (existing == null || existing['status'] == 'absent') {
      return {'success': false, 'message': 'Worker not present'};
    }
    final status = (existing['status'] ?? 'full').toString();
    final curOt = (existing['otHours'] as num?)?.toInt() ?? 0;
    final nextOt = (curOt + delta).clamp(0, 12);
    dayAtt[workerId] = {'status': status, 'otHours': nextOt};
    attendanceBySite.refresh();

    try {
      return await _repo.markAttendance(
        siteId: siteId,
        date: date,
        workerId: workerId,
        status: status,
        otHours: nextOt,
      );
    } catch (e) {
      debugPrint('Error adjusting overtime: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Map<String, int> workerAttendanceSummary({
    required String siteId,
    required Map<String, dynamic> worker,
    required String startDate,
    required String endDate,
  }) {
    final wid = worker['id'].toString();
    final dailyRate = (worker['dailyRate'] as num?) ?? 500;
    final siteAtt = attendanceBySite[siteId] ?? {};

    var present = 0;
    var half = 0;
    var absent = 0;
    var otHours = 0;
    var earned = 0;

    siteAtt.forEach((date, dayAtt) {
      if (date.compareTo(startDate) < 0 || date.compareTo(endDate) > 0) return;
      final rec = dayAtt[wid];
      if (rec == null) return;
      final st = (rec['status'] ?? 'full').toString();
      final ot = (rec['otHours'] as num?)?.toInt() ?? 0;
      if (st == 'absent') {
        absent++;
      } else if (st == 'half') {
        half++;
        otHours += ot;
        earned += AppFormatters.calcDayWage(
          dailyRate: dailyRate,
          status: 'half',
          otHours: ot,
        );
      } else {
        present++;
        otHours += ot;
        earned += AppFormatters.calcDayWage(
          dailyRate: dailyRate,
          status: 'full',
          otHours: ot,
        );
      }
    });

    return {
      'present': present,
      'half': half,
      'absent': absent,
      'otHours': otHours,
      'earned': earned,
    };
  }

  // ===================== INVENTORY, STOCK & REQUESTS =====================

  Future<Map<String, dynamic>> adjustStock(
    String siteId,
    String stockId,
    int delta,
  ) async {
    try {
      final result = await _repo.adjustStockItem(
        siteId: siteId,
        stockId: stockId,
        delta: delta,
      );
      final data = result['data'];
      if (data is Map && data['stock'] is Map) {
        final list = stockBySite.putIfAbsent(siteId, () => []);
        final idx = list.indexWhere((s) => s['id'].toString() == stockId);
        final updatedStock = Map<String, dynamic>.from(data['stock'] as Map);
        if (idx != -1) {
          list[idx] = updatedStock;
        }
        if (data['ledgerEntry'] is Map) {
          inventoryBySite
              .putIfAbsent(siteId, () => [])
              .insert(0, Map<String, dynamic>.from(data['ledgerEntry'] as Map));
        }
        stockBySite.refresh();
        inventoryBySite.refresh();
      } else {
        stockBySite[siteId] = await _repo.getSiteStock(siteId);
        inventoryBySite[siteId] = await _repo.getInventoryLedger(siteId);
      }
      return result;
    } catch (e) {
      debugPrint('Error adjusting stock: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> createInventoryEntry(
    String siteId,
    Map<String, dynamic> body,
  ) async {
    try {
      final result = await _repo.createInventoryEntry(siteId, body);
      final created = _extractItem(result, body);
      inventoryBySite.putIfAbsent(siteId, () => []).insert(0, created);
      inventoryBySite.refresh();
      stockBySite[siteId] = await _repo.getSiteStock(siteId);
      return result;
    } catch (e) {
      debugPrint('Error creating inventory entry: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> deleteInventoryEntry(
    String siteId,
    String entryId,
  ) async {
    try {
      final result = await _repo.deleteInventoryEntry(siteId, entryId);
      inventoryBySite[siteId]?.removeWhere((e) => e['id'].toString() == entryId);
      inventoryBySite.refresh();
      return result;
    } catch (e) {
      debugPrint('Error deleting inventory entry: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> markInventoryReceived(
    String siteId,
    String entryId,
  ) async {
    try {
      final result = await _repo.markInventoryEntryReceived(siteId, entryId);
      final list = inventoryBySite[siteId] ?? [];
      final idx = list.indexWhere((e) => e['id'].toString() == entryId);
      if (idx != -1) {
        list[idx] = {...list[idx], 'available': true};
        inventoryBySite.refresh();
      }
      stockBySite[siteId] = await _repo.getSiteStock(siteId);
      return result;
    } catch (e) {
      debugPrint('Error marking inventory received: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> bulkSetBillsPaid(
    List<String> entryIds,
    bool paid,
  ) async {
    for (final list in inventoryBySite.values) {
      for (final entry in list) {
        if (entryIds.contains(entry['id'].toString())) {
          entry['billPaid'] = paid;
        }
      }
    }
    inventoryBySite.refresh();

    try {
      return await _repo.bulkSetBillsPaid(entryIds: entryIds, paid: paid);
    } catch (e) {
      debugPrint('Error updating bills paid: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> advanceMaterialRequest(
    String siteId,
    String requestId,
    String status,
  ) async {
    final list = requestsBySite[siteId] ?? [];
    final idx = list.indexWhere((r) => r['id'].toString() == requestId);
    if (idx != -1) {
      list[idx] = {...list[idx], 'status': status};
      requestsBySite.refresh();
    }

    try {
      return await _repo.updateMaterialRequestStatus(siteId, requestId, status);
    } catch (e) {
      debugPrint('Error advancing material request: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  // ===================== FLEET MACHINES & LOGS =====================

  Future<Map<String, dynamic>> addFleetMachine(Map<String, dynamic> body) async {
    try {
      final result = await _repo.createFleetMachine(body);
      fleetMachines.add(_extractItem(result, body));
      return result;
    } catch (e) {
      debugPrint('Error adding fleet machine: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> updateMachineStatus(
    String machineId,
    String status,
  ) async {
    final idx = fleetMachines.indexWhere((m) => m['id'].toString() == machineId);
    if (idx != -1) {
      fleetMachines[idx] = {...fleetMachines[idx], 'status': status};
      fleetMachines.refresh();
    }

    try {
      return await _repo.updateMachineStatus(machineId, status);
    } catch (e) {
      debugPrint('Error updating machine status: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> deleteFleetMachine(String machineId) async {
    try {
      final result = await _repo.deleteFleetMachine(machineId);
      fleetMachines.removeWhere((m) => m['id'].toString() == machineId);
      return result;
    } catch (e) {
      debugPrint('Error deleting fleet machine: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> addFleetLog(
    String siteId,
    Map<String, dynamic> body,
  ) async {
    try {
      final result = await _repo.createFleetLog(siteId, body);
      final created = _extractItem(result, body);
      fleetLogsBySite.putIfAbsent(siteId, () => []).insert(0, created);
      fleetLogsBySite.refresh();
      if (created['urgent'] == true && body['machineId'] != null) {
        final mid = body['machineId'].toString();
        final mIdx = fleetMachines.indexWhere((m) => m['id'].toString() == mid);
        if (mIdx != -1) {
          fleetMachines[mIdx] = {...fleetMachines[mIdx], 'status': 'maintenance'};
          fleetMachines.refresh();
        }
      }
      return result;
    } catch (e) {
      debugPrint('Error adding fleet log: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> deleteFleetLog(
    String siteId,
    String logId,
  ) async {
    try {
      final result = await _repo.deleteFleetLog(siteId, logId);
      fleetLogsBySite[siteId]?.removeWhere((l) => l['id'].toString() == logId);
      fleetLogsBySite.refresh();
      return result;
    } catch (e) {
      debugPrint('Error deleting fleet log: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  // ===================== SITE DOCUMENTS =====================

  Future<Map<String, dynamic>> addSiteDocument(
    String siteId,
    Map<String, dynamic> body,
  ) async {
    try {
      final result = await _repo.createSiteDocument(siteId, body);
      final created = _extractItem(result, body);
      siteDocumentsBySite.putIfAbsent(siteId, () => []).insert(0, created);
      siteDocumentsBySite.refresh();
      return result;
    } catch (e) {
      debugPrint('Error adding site document: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> updateSiteDocument(
    String siteId,
    String docId,
    Map<String, dynamic> body,
  ) async {
    try {
      final result = await _repo.updateSiteDocument(siteId, docId, body);
      final list = siteDocumentsBySite[siteId] ?? [];
      final idx = list.indexWhere((d) => d['id'].toString() == docId);
      if (idx != -1) {
        list[idx] = _extractItem(result, {...list[idx], ...body, 'id': docId});
        siteDocumentsBySite.refresh();
      }
      return result;
    } catch (e) {
      debugPrint('Error updating site document: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> deleteSiteDocument(
    String siteId,
    String docId,
  ) async {
    try {
      final result = await _repo.deleteSiteDocument(siteId, docId);
      siteDocumentsBySite[siteId]?.removeWhere((d) => d['id'].toString() == docId);
      siteDocumentsBySite.refresh();
      return result;
    } catch (e) {
      debugPrint('Error deleting site document: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  // ===================== CASHBOOK, PARTIES & CLOSED MONTHS =====================

  Future<Map<String, dynamic>> createCashEntry(Map<String, dynamic> body) async {
    try {
      final result = await _repo.createCashEntry(body);
      cashEntries.insert(0, _extractItem(result, body));
      return result;
    } catch (e) {
      debugPrint('Error creating cash entry: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> updateCashEntry(
    String id,
    Map<String, dynamic> body,
  ) async {
    try {
      final result = await _repo.updateCashEntry(id, body);
      final idx = cashEntries.indexWhere((e) => e['id'].toString() == id);
      if (idx != -1) {
        final fallback = <String, dynamic>{...cashEntries[idx], ...body, 'id': id};
        if (body.containsKey('accountantNote') && body['accountantNote'] == null) {
          fallback.remove('accountantNote');
        }
        cashEntries[idx] = _extractItem(result, fallback);
      }
      _repo.getCashEdits().then((edits) => cashEdits.assignAll(edits)).catchError((_) {});
      return result;
    } catch (e) {
      debugPrint('Error updating cash entry: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> deleteCashEntry(String id) async {
    try {
      final result = await _repo.deleteCashEntry(id);
      cashEntries.removeWhere((e) => e['id'].toString() == id);
      return result;
    } catch (e) {
      debugPrint('Error deleting cash entry: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> toggleCloseMonth(String month) async {
    if (closedMonths.contains(month)) {
      closedMonths.remove(month);
    } else {
      closedMonths.add(month);
    }
    try {
      return await _repo.toggleCloseMonth(month);
    } catch (e) {
      debugPrint('Error toggling close month: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> createParty(Map<String, dynamic> body) async {
    try {
      final result = await _repo.createParty(body);
      final created = _extractItem(result, body);
      final exists = parties.any((p) => p['id'].toString() == created['id'].toString());
      if (!exists) {
        parties.add(created);
      }
      return result;
    } catch (e) {
      debugPrint('Error creating party: $e');
      return {'success': false, 'message': e.toString()};
    }
  }
}
