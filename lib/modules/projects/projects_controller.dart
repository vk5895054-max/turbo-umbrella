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
  final labourByCategoryBySite = <String, List<Map<String, dynamic>>>{}.obs;
  final labourSalaryBySite = <String, Map<String, dynamic>>{}.obs;
  final attendanceActionBusy = <String>{}.obs;

  // Cashbook, parties & closed months
  final cashEntries = <Map<String, dynamic>>[].obs;
  final cashEdits = <Map<String, dynamic>>[].obs;
  final parties = <Map<String, dynamic>>[].obs;
  final closedMonths = <String>[].obs;

  // Guards against a previous account's in-flight load overwriting the
  // current member's data after a logout/login switch.
  int _dataGeneration = 0;
  int? _loadingGeneration;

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

  /// Drops cached company data so the next member never sees projects/sites
  /// belonging to the previously signed-in account.
  void clearCachedData() {
    _dataGeneration++;
    projects.clear();
    sites.clear();
    workersBySite.clear();
    attendanceBySite.clear();
    paymentsBySite.clear();
    stockBySite.clear();
    inventoryBySite.clear();
    requestsBySite.clear();
    fleetMachines.clear();
    fleetLogsBySite.clear();
    siteDocumentsBySite.clear();
    labourByCategoryBySite.clear();
    labourSalaryBySite.clear();
    attendanceActionBusy.clear();
    cashEntries.clear();
    cashEdits.clear();
    parties.clear();
    closedMonths.clear();
  }

  // ===================== COMPUTED GETTERS =====================

  List<Map<String, dynamic>> get filteredProjects {
    final q = searchQuery.value.trim().toLowerCase();
    if (q.isEmpty) return projects;
    return projects.where((p) {
      final name = (p['name'] ?? '').toString().toLowerCase();
      final client = (p['client'] ?? '').toString().toLowerCase();
      final desc = (p['description'] ?? '').toString().toLowerCase();
      final loc = (p['location'] ?? '').toString().toLowerCase();
      final status = (p['status'] ?? '').toString().toLowerCase();
      return name.contains(q) ||
          client.contains(q) ||
          desc.contains(q) ||
          loc.contains(q) ||
          status.contains(q);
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

  Map<String, dynamic> siteDayAttendanceStats(String siteId, String date) {
    final workers = workersBySite[siteId] ?? const [];
    final dayAtt = attendanceBySite[siteId]?[date] ?? const {};
    final roster = siteLabourRosterForDate(siteId, date);

    var total = 0;
    var marked = 0;
    var present = 0;
    var half = 0;
    var absent = 0;
    var unmarked = 0;
    var otHours = 0.0;
    var pay = 0.0;

    for (final w in workers) {
      total++;
      final wid = w['id'].toString();
      final uid = (w['userId'] ?? '').toString();
      final rec = dayAtt[wid] ?? (uid.isNotEmpty ? dayAtt[uid] : null);
      if (rec == null) {
        unmarked++;
        continue;
      }
      marked++;
      final st = (rec['status'] ?? 'full').toString();
      final ot = (rec['otHours'] as num?)?.toInt() ?? 0;
      if (st == 'absent') {
        absent++;
      } else {
        present++;
        if (st == 'half') half++;
        otHours += ot;
        pay += AppFormatters.calcDayWage(
          dailyRate: (w['dailyRate'] as num?) ?? 500,
          status: st,
          otHours: ot,
        );
      }
    }

    for (final item in roster) {
      final hcRaw = item['headcount'];
      final hc = hcRaw is num
          ? hcRaw.toInt()
          : (int.tryParse((hcRaw ?? '1').toString()) ?? 1);
      final headcount = hc <= 0 ? 1 : hc;
      total += headcount;

      final rawDate = (item['date'] ?? '').toString();
      final itemDate = rawDate.length >= 10
          ? rawDate.substring(0, 10)
          : rawDate;
      if (itemDate != date) {
        unmarked += headcount;
        continue;
      }
      marked += headcount;
      final rawSt = (item['status'] ?? 'full_day').toString().toLowerCase();
      if (rawSt == 'absent') {
        absent += headcount;
      } else {
        present += headcount;
        if (rawSt == 'half_day' || rawSt == 'half') half += headcount;
        final otRaw = item['overtimeHours'];
        final ot = otRaw is num
            ? otRaw.toDouble()
            : (double.tryParse((otRaw ?? '0').toString()) ?? 0);
        otHours += ot;
        final tcRaw = item['totalCost'];
        final tc = tcRaw is num
            ? tcRaw.toDouble()
            : (double.tryParse((tcRaw ?? '-1').toString()) ?? -1);
        if (tc >= 0) {
          pay += tc;
        } else {
          final dwRaw = item['dailyWage'];
          final dw = dwRaw is num
              ? dwRaw.toDouble()
              : (double.tryParse((dwRaw ?? '0').toString()) ?? 0);
          final orRaw = item['overtimeRate'];
          final or = orRaw is num
              ? orRaw.toDouble()
              : (double.tryParse((orRaw ?? '0').toString()) ?? 0);
          pay += (headcount * dw) + (ot * or);
        }
      }
    }

    return {
      'total': total,
      'marked': marked,
      'present': present,
      'half': half,
      'absent': absent,
      'unmarked': unmarked,
      'otHours': otHours,
      'pay': pay.round(),
    };
  }

  int get totalWorkersMarkedToday {
    final today = AppFormatters.todayIso();
    var count = 0;
    for (final s in sites) {
      count +=
          (siteDayAttendanceStats(s['id'].toString(), today)['marked']
              as int?) ??
          0;
    }
    return count;
  }

  int get totalWorkersPresentToday {
    final today = AppFormatters.todayIso();
    var count = 0;
    for (final s in sites) {
      count +=
          (siteDayAttendanceStats(s['id'].toString(), today)['present']
              as int?) ??
          0;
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
    final generation = _dataGeneration;
    if (_loadingGeneration == generation) return;
    _loadingGeneration = generation;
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
      // A newer session cleared/reloaded while this request was in flight.
      if (generation != _dataGeneration) return;

      projects.assignAll(results[0] as List<Map<String, dynamic>>);
      sites.assignAll(results[1] as List<Map<String, dynamic>>);
      fleetMachines.assignAll(results[2] as List<Map<String, dynamic>>);
      cashEntries.assignAll(results[3] as List<Map<String, dynamic>>);
      cashEdits.assignAll(results[4] as List<Map<String, dynamic>>);
      parties.assignAll(results[5] as List<Map<String, dynamic>>);
      closedMonths.assignAll(results[6] as List<String>);

      await Future.wait(
        sites.map((s) => _loadSiteData(s['id'].toString(), generation)),
      );
    } catch (e) {
      debugPrint('Error loading projects data: $e');
    } finally {
      if (_loadingGeneration == generation) {
        _loadingGeneration = null;
        loading.value = false;
      }
    }
  }

  Future<void> _loadSiteData(String siteId, [int? generation]) async {
    final gen = generation ?? _dataGeneration;
    try {
      final results = await Future.wait([
        _repo
            .getSiteWorkers(siteId)
            .catchError((_) => <Map<String, dynamic>>[]),
        _repo
            .getSiteAttendance(siteId)
            .catchError((_) => <String, Map<String, Map<String, dynamic>>>{}),
        _repo
            .getWorkerPayments(siteId)
            .catchError((_) => <Map<String, dynamic>>[]),
        _repo.getSiteStock(siteId).catchError((_) => <Map<String, dynamic>>[]),
        _repo
            .getInventoryLedger(siteId)
            .catchError((_) => <Map<String, dynamic>>[]),
        _repo
            .getMaterialRequests(siteId)
            .catchError((_) => <Map<String, dynamic>>[]),
        _repo.getFleetLogs(siteId).catchError((_) => <Map<String, dynamic>>[]),
        _repo
            .getSiteDocuments(siteId)
            .catchError((_) => <Map<String, dynamic>>[]),
        _repo
            .getSiteLabourByCategory(siteId)
            .catchError((_) => <Map<String, dynamic>>[]),
        _repo
            .getLabourMonthlySalary(
              siteId,
              month: AppFormatters.currentMonthIso(),
            )
            .catchError((_) => <String, dynamic>{}),
      ]);
      if (gen != _dataGeneration) return;

      workersBySite[siteId] = results[0] as List<Map<String, dynamic>>;
      attendanceBySite[siteId] =
          results[1] as Map<String, Map<String, Map<String, dynamic>>>;
      paymentsBySite[siteId] = results[2] as List<Map<String, dynamic>>;
      stockBySite[siteId] = results[3] as List<Map<String, dynamic>>;
      inventoryBySite[siteId] = results[4] as List<Map<String, dynamic>>;
      requestsBySite[siteId] = results[5] as List<Map<String, dynamic>>;
      fleetLogsBySite[siteId] = results[6] as List<Map<String, dynamic>>;
      siteDocumentsBySite[siteId] = results[7] as List<Map<String, dynamic>>;
      labourByCategoryBySite[siteId] = results[8] as List<Map<String, dynamic>>;
      labourSalaryBySite['$siteId|${AppFormatters.currentMonthIso()}'] =
          results[9] as Map<String, dynamic>;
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
        projects[idx] = _extractItem(result, {
          ...projects[idx],
          ...body,
          'id': id,
        });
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
        labourByCategoryBySite.putIfAbsent(sid, () => []);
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
      if ((body['workerId'] ?? '').toString().trim().isNotEmpty) {
        final created = _extractItem(result, body);
        workersBySite.putIfAbsent(siteId, () => []).add(created);
        workersBySite.refresh();
      } else {
        await fetchLabourByCategory(siteId);
      }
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
        list[idx] = _extractItem(result, {
          ...list[idx],
          ...body,
          'id': workerId,
        });
        workersBySite.refresh();
      }
      return result;
    } catch (e) {
      debugPrint('Error updating worker: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<bool> deleteWorker(String siteId, String workerId) async {
    try {
      final result = await _repo.deleteSiteWorker(siteId, workerId);
      if (result['success'] == false) return false;
      workersBySite[siteId]?.removeWhere((w) => w['id'].toString() == workerId);
      workersBySite.refresh();
      return true;
    } catch (e) {
      debugPrint('Error deleting worker: $e');
      return false;
    }
  }

  Future<bool> deleteLabourEntry(String siteId, String entryId) async {
    try {
      final result = await _repo.deleteLabourEntry(siteId, entryId);
      if (result['success'] == false) return false;
      labourByCategoryBySite[siteId]?.removeWhere(
        (e) => (e['id'] ?? e['_id']).toString() == entryId,
      );
      labourByCategoryBySite.refresh();
      await fetchLabourMonthlySalary(
        siteId,
        month: AppFormatters.currentMonthIso(),
      );
      return true;
    } catch (e) {
      debugPrint('Error deleting labour entry: $e');
      return false;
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
      paymentsBySite[siteId]?.removeWhere(
        (p) => p['id'].toString() == paymentId,
      );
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
    final busyKey = 'worker:$workerId:$status';
    attendanceActionBusy.add(busyKey);
    attendanceActionBusy.refresh();

    final siteAtt = attendanceBySite.putIfAbsent(siteId, () => {});
    final dayAtt = siteAtt.putIfAbsent(date, () => {});
    final previous = dayAtt[workerId] == null
        ? null
        : Map<String, dynamic>.from(dayAtt[workerId] as Map);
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
      if (previous == null) {
        dayAtt.remove(workerId);
      } else {
        dayAtt[workerId] = previous;
      }
      attendanceBySite.refresh();
      return {'success': false, 'message': e.toString()};
    } finally {
      attendanceActionBusy.remove(busyKey);
      attendanceActionBusy.refresh();
    }
  }

  Future<Map<String, dynamic>> markAllPresent({
    required String siteId,
    required String date,
    required List<String> workerIds,
  }) async {
    final busyKey = 'mark_all_workers:$siteId:$date';
    attendanceActionBusy.add(busyKey);
    attendanceActionBusy.refresh();

    final siteAtt = attendanceBySite.putIfAbsent(siteId, () => {});
    final dayAtt = siteAtt.putIfAbsent(date, () => {});
    for (final wid in workerIds) {
      if (!dayAtt.containsKey(wid)) {
        dayAtt[wid] = {'status': 'full', 'otHours': 0};
      }
    }
    attendanceBySite.refresh();

    try {
      final result = await _repo.markAllAttendancePresent(
        siteId: siteId,
        date: date,
        workerIds: workerIds,
      );
      final failed = (result['failedWorkerIds'] as List?)
          ?.map((e) => e.toString())
          .toSet();
      if (failed != null && failed.isNotEmpty) {
        for (final wid in failed) {
          dayAtt.remove(wid);
        }
        attendanceBySite.refresh();
      }
      return result;
    } catch (e) {
      debugPrint('Error marking all present: $e');
      return {'success': false, 'message': e.toString()};
    } finally {
      attendanceActionBusy.remove(busyKey);
      attendanceActionBusy.refresh();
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
    final busyKey = 'worker:$workerId:ot';
    attendanceActionBusy.add(busyKey);
    attendanceActionBusy.refresh();

    final status = (existing['status'] ?? 'full').toString();
    final curOt = (existing['otHours'] as num?)?.toInt() ?? 0;
    final nextOt = (curOt + delta).clamp(0, 12);
    final previous = Map<String, dynamic>.from(existing as Map);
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
      dayAtt[workerId] = previous;
      attendanceBySite.refresh();
      return {'success': false, 'message': e.toString()};
    } finally {
      attendanceActionBusy.remove(busyKey);
      attendanceActionBusy.refresh();
    }
  }

  String labourItemIdentity(Map<String, dynamic> item) {
    final remarks = (item['remarks'] ?? '').toString().trim().toLowerCase();
    final cat = (item['category'] ?? 'labour').toString().trim().toLowerCase();
    final employer = (item['employer'] ?? 'company')
        .toString()
        .trim()
        .toLowerCase();
    final contractor = (item['contractor'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    if (remarks.isNotEmpty) {
      return employer == 'subcontractor'
          ? '$remarks||$cat||sub||$contractor'
          : '$remarks||$cat';
    }
    return 'id:${item['id'] ?? ''}';
  }

  String labourBusyBaseKey(Map<String, dynamic> item) {
    final id = (item['id'] ?? '').toString();
    return id.isNotEmpty ? 'labour:$id' : 'labour:${labourItemIdentity(item)}';
  }

  bool isAttendanceBusy(String key) => attendanceActionBusy.contains(key);

  bool isAttendancePrefixBusy(String prefix) =>
      attendanceActionBusy.any((k) => k.startsWith(prefix));

  List<Map<String, dynamic>> siteLabourRosterForDate(
    String siteId,
    String targetDate,
  ) {
    final allLabour = labourByCategoryBySite[siteId] ?? const [];
    if (allLabour.isEmpty) return const [];

    final sorted = [...allLabour]
      ..sort((a, b) {
        final dA = (a['date'] ?? '').toString();
        final dB = (b['date'] ?? '').toString();
        final dateCmp = dB.compareTo(dA);
        if (dateCmp != 0) return dateCmp;
        return (b['createdAt'] ?? '').toString().compareTo(
          (a['createdAt'] ?? '').toString(),
        );
      });

    final result = <Map<String, dynamic>>[];
    final seenIdentities = <String>{};

    // 1. Include all records that already exist on targetDate.
    for (final item in sorted) {
      final rawDate = (item['date'] ?? '').toString();
      final itemDate = rawDate.length >= 10
          ? rawDate.substring(0, 10)
          : rawDate;
      if (itemDate == targetDate &&
          seenIdentities.add(labourItemIdentity(item))) {
        result.add(item);
      }
    }

    // 2. Include every distinct staff/labour from all other days as unmarked templates.
    for (final item in sorted) {
      final rawDate = (item['date'] ?? '').toString();
      final itemDate = rawDate.length >= 10
          ? rawDate.substring(0, 10)
          : rawDate;
      if (itemDate == targetDate) continue;
      final identity = labourItemIdentity(item);
      if (seenIdentities.add(identity)) {
        result.add(item);
      }
    }

    return result;
  }

  List<Map<String, dynamic>> allDistinctLabourRoster(String siteId) {
    final allLabour = labourByCategoryBySite[siteId] ?? const [];
    if (allLabour.isEmpty) return const [];
    final sorted = [...allLabour]
      ..sort((a, b) {
        final dA = (a['date'] ?? '').toString();
        final dB = (b['date'] ?? '').toString();
        final dateCmp = dB.compareTo(dA);
        if (dateCmp != 0) return dateCmp;
        return (b['createdAt'] ?? '').toString().compareTo(
          (a['createdAt'] ?? '').toString(),
        );
      });
    final seen = <String>{};
    final result = <Map<String, dynamic>>[];
    for (final item in sorted) {
      if (seen.add(labourItemIdentity(item))) {
        result.add(item);
      }
    }
    return result;
  }

  String _localToApiAttendanceStatus(String status) {
    return switch (status) {
      'full' => 'full_day',
      'half' => 'half_day',
      'absent' => 'absent',
      _ => status,
    };
  }

  Future<Map<String, dynamic>> markLabourAttendance({
    required String siteId,
    required Map<String, dynamic> item,
    required String targetDate,
    required String status,
    int? otHours,
    String? busySuffix,
  }) async {
    final recordId = (item['id'] ?? '').toString();
    final rawDate = (item['date'] ?? '').toString();
    final itemDate = rawDate.length >= 10 ? rawDate.substring(0, 10) : rawDate;
    final apiStatus = _localToApiAttendanceStatus(status);
    final headcount = (num.tryParse((item['headcount'] ?? 1).toString()) ?? 1)
        .toInt();
    final dailyWage = double.tryParse((item['dailyWage'] ?? 0).toString()) ?? 0;
    final curOt = double.tryParse((item['overtimeHours'] ?? 0).toString()) ?? 0;
    final isSameDay = recordId.isNotEmpty && itemDate == targetDate;
    // Never copy overtime from a previous day's record into a new day.
    final nextOt = status == 'absent'
        ? 0.0
        : (otHours?.toDouble() ?? (isSameDay ? curOt : 0.0));
    final busyKey = '${labourBusyBaseKey(item)}:${busySuffix ?? status}';

    attendanceActionBusy.add(busyKey);
    attendanceActionBusy.refresh();

    try {
      Map<String, dynamic> result;
      if (isSameDay) {
        final list = labourByCategoryBySite[siteId] ?? [];
        final idx = list.indexWhere((e) => e['id'].toString() == recordId);
        if (idx != -1) {
          final otRate = dailyWage > 0 ? (dailyWage / 8) * 1.5 : 0.0;
          final base = status == 'absent'
              ? 0.0
              : (status == 'half'
                    ? (headcount * dailyWage) / 2
                    : headcount * dailyWage);
          final nextCost = status == 'absent' ? 0.0 : base + (nextOt * otRate);
          list[idx] = {
            ...list[idx],
            'status': apiStatus,
            'overtimeHours': nextOt.toStringAsFixed(2),
            'totalCost': nextCost.toStringAsFixed(2),
          };
          labourByCategoryBySite.refresh();
        }
        result = await _repo.updateLabourRecord(
          siteId: siteId,
          recordId: recordId,
          status: status,
          overtimeHours: otHours?.toDouble(),
        );
      } else {
        final category = (item['category'] ?? 'Labour').toString();
        final storedKind = (item['kind'] ?? '').toString().trim();
        final kind = storedKind.isNotEmpty
            ? storedKind
            : (category.toLowerCase().contains('staff') ? 'staff' : 'labour');
        result = await _repo.createSiteWorker(siteId, {
          'date': targetDate,
          'headcount': headcount,
          'role': category,
          'kind': kind,
          'employer': (item['employer'] ?? 'company').toString(),
          'contractor': (item['contractor'] ?? '').toString(),
          'payMode': (item['payMode'] ?? 'daily').toString(),
          'gender': (item['gender'] ?? '').toString(),
          if (item['monthlyRate'] != null) 'monthlyRate': item['monthlyRate'],
          'dailyRate': dailyWage,
          'name': (item['remarks'] ?? '').toString(),
          'status': status,
          if (otHours != null) 'overtimeHours': otHours,
        });
      }
      await fetchLabourByCategory(
        siteId,
        month: targetDate.length >= 7 ? targetDate.substring(0, 7) : null,
      );
      return result;
    } catch (e) {
      debugPrint('Error marking labour attendance: $e');
      await fetchLabourByCategory(siteId);
      return {'success': false, 'message': e.toString()};
    } finally {
      attendanceActionBusy.remove(busyKey);
      attendanceActionBusy.refresh();
    }
  }

  Future<Map<String, dynamic>> adjustLabourOvertime({
    required String siteId,
    required Map<String, dynamic> item,
    required String targetDate,
    required int delta,
  }) async {
    final rawStatus = (item['status'] ?? 'full_day').toString().toLowerCase();
    if (rawStatus == 'absent') {
      return {'success': false, 'message': 'Worker not present'};
    }
    final localStatus = rawStatus == 'half_day' ? 'half' : 'full';
    final curOt =
        (double.tryParse((item['overtimeHours'] ?? 0).toString()) ?? 0).round();
    final nextOt = (curOt + delta).clamp(0, 12);
    return markLabourAttendance(
      siteId: siteId,
      item: item,
      targetDate: targetDate,
      status: localStatus,
      otHours: nextOt,
      busySuffix: 'ot',
    );
  }

  Future<void> markAllLabourPresent({
    required String siteId,
    required String targetDate,
    required List<Map<String, dynamic>> items,
  }) async {
    final busyKey = 'mark_all_labour:$siteId:$targetDate';
    attendanceActionBusy.add(busyKey);
    attendanceActionBusy.refresh();

    try {
      for (final item in items) {
        final rawDate = (item['date'] ?? '').toString();
        final itemDate = rawDate.length >= 10
            ? rawDate.substring(0, 10)
            : rawDate;
        final status = (item['status'] ?? '').toString().toLowerCase();
        if (itemDate != targetDate) {
          final headcount =
              (num.tryParse((item['headcount'] ?? 1).toString()) ?? 1).toInt();
          final dailyWage =
              double.tryParse((item['dailyWage'] ?? 0).toString()) ?? 0;
          final category = (item['category'] ?? 'Labour').toString();
          final storedKind = (item['kind'] ?? '').toString().trim();
          final kind = storedKind.isNotEmpty
              ? storedKind
              : (category.toLowerCase().contains('staff') ? 'staff' : 'labour');
          await _repo.createSiteWorker(siteId, {
            'date': targetDate,
            'headcount': headcount,
            'role': category,
            'kind': kind,
            'employer': (item['employer'] ?? 'company').toString(),
            'contractor': (item['contractor'] ?? '').toString(),
            'payMode': (item['payMode'] ?? 'daily').toString(),
            'gender': (item['gender'] ?? '').toString(),
            if (item['monthlyRate'] != null) 'monthlyRate': item['monthlyRate'],
            'dailyRate': dailyWage,
            'name': (item['remarks'] ?? '').toString(),
            'status': 'full',
          });
        } else if (status != 'full_day' && status != 'present') {
          await _repo.updateLabourRecord(
            siteId: siteId,
            recordId: item['id'].toString(),
            status: 'full',
          );
        }
      }
      await fetchLabourByCategory(
        siteId,
        month: targetDate.length >= 7 ? targetDate.substring(0, 7) : null,
      );
    } catch (e) {
      debugPrint('Error marking all labour present: $e');
      await fetchLabourByCategory(siteId);
    } finally {
      attendanceActionBusy.remove(busyKey);
      attendanceActionBusy.refresh();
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
      stockBySite.refresh();
      return result;
    } catch (e) {
      debugPrint('Error creating inventory entry: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> updateInventoryEntry(
    String siteId,
    String entryId,
    Map<String, dynamic> body,
  ) async {
    try {
      final result = await _repo.updateInventoryEntry(siteId, entryId, body);
      final list = inventoryBySite[siteId] ?? [];
      final idx = list.indexWhere((e) => e['id'].toString() == entryId);
      if (idx != -1) {
        final fallback = <String, dynamic>{
          ...list[idx],
          ...body,
          'id': entryId,
        };
        if (body.containsKey('accountantNote') &&
            body['accountantNote'] == null) {
          fallback.remove('accountantNote');
        }
        list[idx] = _extractItem(result, fallback);
        inventoryBySite.refresh();
      }
      stockBySite[siteId] = await _repo.getSiteStock(siteId);
      stockBySite.refresh();
      return result;
    } catch (e) {
      debugPrint('Error updating inventory entry: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> updateStockItem(
    String siteId,
    String stockId,
    Map<String, dynamic> body,
  ) async {
    try {
      final result = await _repo.updateStockItem(siteId, stockId, body);
      stockBySite[siteId] = await _repo.getSiteStock(siteId);
      stockBySite.refresh();
      return result;
    } catch (e) {
      debugPrint('Error updating stock item: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> deleteStockItem(
    String siteId,
    String stockId,
  ) async {
    try {
      final result = await _repo.deleteStockItem(siteId, stockId);
      stockBySite[siteId]?.removeWhere((s) => s['id'].toString() == stockId);
      stockBySite.refresh();
      inventoryBySite[siteId] = await _repo.getInventoryLedger(siteId);
      inventoryBySite.refresh();
      return result;
    } catch (e) {
      debugPrint('Error deleting stock item: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> deleteInventoryEntry(
    String siteId,
    String entryId,
  ) async {
    try {
      final result = await _repo.deleteInventoryEntry(siteId, entryId);
      inventoryBySite[siteId]?.removeWhere(
        (e) => e['id'].toString() == entryId,
      );
      inventoryBySite.refresh();
      stockBySite[siteId] = await _repo.getSiteStock(siteId);
      stockBySite.refresh();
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

  Future<Map<String, dynamic>> addFleetMachine(
    Map<String, dynamic> body,
  ) async {
    try {
      final result = await _repo.createFleetMachine(body);
      fleetMachines.add(_extractItem(result, body));
      return result;
    } catch (e) {
      debugPrint('Error adding fleet machine: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> updateFleetMachine(
    String machineId,
    Map<String, dynamic> body,
  ) async {
    try {
      final result = await _repo.updateFleetMachine(machineId, body);
      final idx = fleetMachines.indexWhere(
        (m) => m['id'].toString() == machineId,
      );
      if (idx != -1) {
        fleetMachines[idx] = _extractItem(result, {
          ...fleetMachines[idx],
          ...body,
          'id': machineId,
        });
        fleetMachines.refresh();
      }
      return result;
    } catch (e) {
      debugPrint('Error updating fleet machine: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> updateMachineStatus(
    String machineId,
    String status,
  ) async {
    final idx = fleetMachines.indexWhere(
      (m) => m['id'].toString() == machineId,
    );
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
          fleetMachines[mIdx] = {
            ...fleetMachines[mIdx],
            'status': 'maintenance',
          };
          fleetMachines.refresh();
        }
      }
      return result;
    } catch (e) {
      debugPrint('Error adding fleet log: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> updateFleetLog(
    String siteId,
    String logId,
    Map<String, dynamic> body,
  ) async {
    try {
      final result = await _repo.updateFleetLog(logId, body);
      final list = fleetLogsBySite[siteId] ?? [];
      final idx = list.indexWhere((l) => l['id'].toString() == logId);
      if (idx != -1) {
        final fallback = <String, dynamic>{...list[idx], ...body, 'id': logId};
        if (body.containsKey('accountantNote') &&
            body['accountantNote'] == null) {
          fallback.remove('accountantNote');
        }
        list[idx] = _extractItem(result, fallback);
        fleetLogsBySite.refresh();
      }
      return result;
    } catch (e) {
      debugPrint('Error updating fleet log: $e');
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

  Future<void> fetchLabourByCategory(String siteId, {String? month}) async {
    try {
      final data = await _repo.getSiteLabourByCategory(siteId);
      // Keep one record per person per day. The API returns newest first, so
      // older duplicate rows for the same worker/day are ignored.
      final deduped = <String, Map<String, dynamic>>{};
      for (final item in data) {
        final rawDate = (item['date'] ?? '').toString();
        final date = rawDate.length >= 10 ? rawDate.substring(0, 10) : rawDate;
        deduped.putIfAbsent('${labourItemIdentity(item)}|$date', () => item);
      }
      labourByCategoryBySite[siteId] = deduped.values.toList();
      final targetMonth = (month != null && month.isNotEmpty)
          ? month
          : AppFormatters.currentMonthIso();
      await fetchLabourMonthlySalary(siteId, month: targetMonth);
    } catch (e) {
      debugPrint('Error fetching labour by category for $siteId: $e');
    }
  }

  Future<void> fetchLabourMonthlySalary(String siteId, {String? month}) async {
    final targetMonth = (month != null && month.isNotEmpty)
        ? month
        : AppFormatters.currentMonthIso();
    try {
      final data = await _repo.getLabourMonthlySalary(
        siteId,
        month: targetMonth,
      );
      labourSalaryBySite['$siteId|$targetMonth'] = data;
      labourSalaryBySite.refresh();
    } catch (e) {
      debugPrint(
        'Error fetching labour monthly salary for $siteId ($targetMonth): $e',
      );
    }
  }

  Map<String, dynamic>? labourSalaryForItem(
    String siteId,
    String month,
    Map<String, dynamic> item,
  ) {
    final salaryPayload = labourSalaryBySite['$siteId|$month'];
    final key = labourItemIdentity(item);
    if (salaryPayload != null && salaryPayload['items'] is List) {
      for (final raw in salaryPayload['items'] as List) {
        if (raw is Map && raw['workerKey']?.toString() == key) {
          return Map<String, dynamic>.from(raw);
        }
      }
    }
    return null;
  }

  Future<Map<String, dynamic>> addLabourPayment(
    String siteId,
    String month,
    Map<String, dynamic> body,
  ) async {
    try {
      final result = await _repo.createLabourPayment(siteId, {
        ...body,
        'month': month,
      });
      await fetchLabourMonthlySalary(siteId, month: month);
      return result;
    } catch (e) {
      debugPrint('Error adding labour payment: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> deleteLabourPayment(
    String siteId,
    String month,
    String paymentId,
  ) async {
    try {
      final result = await _repo.deleteLabourPayment(siteId, paymentId);
      await fetchLabourMonthlySalary(siteId, month: month);
      return result;
    } catch (e) {
      debugPrint('Error deleting labour payment: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  /// Public method to load all site-specific data (workers, attendance, labour, etc.)
  Future<void> loadSiteData(String siteId) async {
    await _loadSiteData(siteId);
  }

  Future<Map<String, dynamic>> deleteSiteDocument(
    String siteId,
    String docId,
  ) async {
    try {
      final result = await _repo.deleteSiteDocument(siteId, docId);
      siteDocumentsBySite[siteId]?.removeWhere(
        (d) => d['id'].toString() == docId,
      );
      siteDocumentsBySite.refresh();
      return result;
    } catch (e) {
      debugPrint('Error deleting site document: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  // ===================== CASHBOOK, PARTIES & CLOSED MONTHS =====================

  Future<Map<String, dynamic>> createCashEntry(
    Map<String, dynamic> body,
  ) async {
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
        final fallback = <String, dynamic>{
          ...cashEntries[idx],
          ...body,
          'id': id,
        };
        if (body.containsKey('accountantNote') &&
            body['accountantNote'] == null) {
          fallback.remove('accountantNote');
        }
        cashEntries[idx] = _extractItem(result, fallback);
      }
      _repo
          .getCashEdits()
          .then((edits) => cashEdits.assignAll(edits))
          .catchError((_) {});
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
      final exists = parties.any(
        (p) => p['id'].toString() == created['id'].toString(),
      );
      if (!exists) {
        parties.add(created);
      }
      return result;
    } catch (e) {
      debugPrint('Error creating party: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> updateParty(
    String id,
    Map<String, dynamic> body,
  ) async {
    try {
      final result = await _repo.updateParty(id, body);
      final idx = parties.indexWhere((p) => p['id'].toString() == id);
      if (idx != -1) {
        parties[idx] = _extractItem(result, {
          ...parties[idx],
          ...body,
          'id': id,
        });
        parties.refresh();
      }
      return result;
    } catch (e) {
      debugPrint('Error updating party: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> deleteParty(String id) async {
    try {
      final result = await _repo.deleteParty(id);
      parties.removeWhere((p) => p['id'].toString() == id);
      return result;
    } catch (e) {
      debugPrint('Error deleting party: $e');
      return {'success': false, 'message': e.toString()};
    }
  }
}
