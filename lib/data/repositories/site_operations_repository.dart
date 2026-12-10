import '../../core/api/api_client.dart';
import '../../core/utils/formatters.dart';
import '../dummy/dummy_api_store.dart';

class SiteOperationsRepository {
  SiteOperationsRepository({ApiClient? client})
      : _client = client ?? ApiClient.instance;
  final ApiClient _client;

  bool get _dummy => ApiClient.useDummyApi;
  DummyApiStore get _store => DummyApiStore.instance;

  Map<String, dynamic> _unwrapMap(dynamic data) {
    final raw = Map<String, dynamic>.from(data is Map ? data : {});
    if (raw['data'] is Map) {
      return {...raw, ...Map<String, dynamic>.from(raw['data'] as Map)};
    }
    return raw;
  }

  List<Map<String, dynamic>> _unwrapList(dynamic data) {
    dynamic list = data;
    if (data is Map) {
      list = data['data'] ?? data['items'] ?? data['results'] ?? [];
      if (list is Map && list['data'] is List) list = list['data'];
    }
    if (list is List) {
      return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return [];
  }

  // ===================== PROJECTS & SITES CRUD =====================

  Future<List<Map<String, dynamic>>> getProjects() async {
    if (_dummy) {
      return _store.projects.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    final r = await _client.dio.get('/projects');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> createProject(Map<String, dynamic> body) async {
    if (_dummy) {
      final created = <String, dynamic>{
        'id': _store.nextId('proj'),
        'name': body['name'] ?? '',
        'client': body['client'] ?? '',
        'location': body['location'] ?? '',
        'siteIds': List<String>.from(body['siteIds'] ?? []),
      };
      _store.projects.insert(0, created);
      return {'success': true, 'message': 'Project created', 'data': created};
    }
    final r = await _client.dio.post('/projects', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateProject(String id, Map<String, dynamic> body) async {
    if (_dummy) {
      final idx = _store.projects.indexWhere((p) => p['id'].toString() == id);
      final updated = <String, dynamic>{
        if (idx != -1) ..._store.projects[idx],
        ...body,
        'id': id,
      };
      if (idx != -1) _store.projects[idx] = updated;
      return {'success': true, 'message': 'Project updated', 'data': updated};
    }
    final r = await _client.dio.patch('/projects/$id', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> deleteProject(String id) async {
    if (_dummy) {
      _store.projects.removeWhere((p) => p['id'].toString() == id);
      return {'success': true, 'message': 'Project deleted', 'id': id};
    }
    final r = await _client.dio.delete('/projects/$id');
    return _unwrapMap(r.data);
  }

  Future<List<Map<String, dynamic>>> getSites({String? projectId}) async {
    if (_dummy) {
      var list = _store.sites.map((e) => Map<String, dynamic>.from(e)).toList();
      if (projectId != null && projectId.isNotEmpty) {
        list = list.where((s) => s['projectId'] == projectId).toList();
      }
      return list;
    }
    final r = await _client.dio.get('/sites', queryParameters: {
      if (projectId != null && projectId.isNotEmpty) 'projectId': projectId,
    });
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> createSite(Map<String, dynamic> body) async {
    if (_dummy) {
      final siteId = _store.nextId('site');
      final created = <String, dynamic>{
        'id': siteId,
        'projectId': body['projectId'] ?? '',
        'name': body['name'] ?? '',
        'location': body['location'] ?? '',
        'status': body['status'] ?? 'active',
        'progress': (body['progress'] as num?)?.toInt() ?? 0,
        'manager': body['manager'] ?? _store.profile['name'] ?? 'Site Manager',
        'startDate': body['startDate'] ?? AppFormatters.todayIso(),
        'area': body['area'] ?? '10,000 sq.ft',
        'floors': (body['floors'] as num?)?.toInt() ?? 1,
        'type': body['type'] ?? 'Residential',
      };
      _store.sites.add(created);
      final projIdx = _store.projects.indexWhere((p) => p['id'] == created['projectId']);
      if (projIdx != -1) {
        final ids = List<String>.from(_store.projects[projIdx]['siteIds'] ?? []);
        ids.add(siteId);
        _store.projects[projIdx]['siteIds'] = ids;
      }
      _store.workersBySite[siteId] = [];
      _store.attendanceBySite[siteId] = {};
      _store.workerPaymentsBySite[siteId] = [];
      _store.stockBySite[siteId] = [];
      _store.inventoryBySite[siteId] = [];
      _store.requestsBySite[siteId] = [];
      _store.fleetLogsBySite[siteId] = [];
      _store.siteDocuments[siteId] = [];
      return {'success': true, 'message': 'Site created', 'data': created};
    }
    final r = await _client.dio.post('/sites', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateSite(String id, Map<String, dynamic> body) async {
    if (_dummy) {
      final idx = _store.sites.indexWhere((s) => s['id'].toString() == id);
      final updated = <String, dynamic>{
        if (idx != -1) ..._store.sites[idx],
        ...body,
        'id': id,
      };
      if (idx != -1) _store.sites[idx] = updated;
      return {'success': true, 'message': 'Site updated', 'data': updated};
    }
    final r = await _client.dio.patch('/sites/$id', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> deleteSite(String id) async {
    if (_dummy) {
      _store.sites.removeWhere((s) => s['id'].toString() == id);
      for (final p in _store.projects) {
        final ids = List<String>.from(p['siteIds'] ?? []);
        ids.remove(id);
        p['siteIds'] = ids;
      }
      return {'success': true, 'message': 'Site deleted', 'id': id};
    }
    final r = await _client.dio.delete('/sites/$id');
    return _unwrapMap(r.data);
  }

  // ===================== WORKERS, ATTENDANCE & PAYMENTS CRUD =====================

  Future<List<Map<String, dynamic>>> getSiteWorkers(String siteId) async {
    if (_dummy) {
      return (_store.workersBySite[siteId] ?? [])
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    final r = await _client.dio.get('/sites/$siteId/workers');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> createSiteWorker(
    String siteId,
    Map<String, dynamic> body,
  ) async {
    if (_dummy) {
      final kind = (body['kind'] ?? 'labour').toString();
      final created = <String, dynamic>{
        'id': _store.nextId(kind),
        'name': body['name'] ?? '',
        'role': body['role'] ?? (kind == 'staff' ? 'Staff' : 'Labour'),
        'gender': body['gender'] ?? 'male',
        'kind': kind,
        'payMode': body['payMode'] ?? 'daily',
        'employer': body['employer'] ?? 'company',
        if ((body['contractor'] ?? '').toString().isNotEmpty)
          'contractor': body['contractor'],
        'dailyRate': (body['dailyRate'] as num?)?.toInt() ?? 500,
        if (body['monthlyRate'] != null) 'monthlyRate': body['monthlyRate'],
        'monthly': {'present': 0, 'half': 0, 'absent': 0, 'otHours': 0},
      };
      _store.workersBySite.putIfAbsent(siteId, () => []).add(created);
      return {'success': true, 'message': 'Worker added', 'data': created};
    }
    final r = await _client.dio.post('/sites/$siteId/workers', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateSiteWorker(
    String siteId,
    String workerId,
    Map<String, dynamic> body,
  ) async {
    if (_dummy) {
      final list = _store.workersBySite[siteId] ?? [];
      final idx = list.indexWhere((w) => w['id'].toString() == workerId);
      final updated = <String, dynamic>{
        if (idx != -1) ...list[idx],
        ...body,
        'id': workerId,
      };
      if (idx != -1) list[idx] = updated;
      return {'success': true, 'message': 'Worker updated', 'data': updated};
    }
    final r = await _client.dio.patch('/sites/$siteId/workers/$workerId', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> deleteSiteWorker(String siteId, String workerId) async {
    if (_dummy) {
      _store.workersBySite[siteId]?.removeWhere((w) => w['id'].toString() == workerId);
      return {'success': true, 'message': 'Worker removed', 'id': workerId};
    }
    final r = await _client.dio.delete('/sites/$siteId/workers/$workerId');
    return _unwrapMap(r.data);
  }

  Future<Map<String, Map<String, Map<String, dynamic>>>> getSiteAttendance(
    String siteId,
  ) async {
    if (_dummy) {
      final map = _store.attendanceBySite[siteId] ?? {};
      return map.map((date, workers) => MapEntry(
            date,
            workers.map((wid, rec) => MapEntry(wid, Map<String, dynamic>.from(rec))),
          ));
    }
    final r = await _client.dio.get('/sites/$siteId/attendance');
    final raw = _unwrapMap(r.data);
    final result = <String, Map<String, Map<String, dynamic>>>{};
    raw.forEach((date, val) {
      if (val is Map) {
        result[date] = val.map(
          (k, v) => MapEntry(k.toString(), Map<String, dynamic>.from(v as Map)),
        );
      }
    });
    return result;
  }

  Future<Map<String, dynamic>> markAttendance({
    required String siteId,
    required String date,
    required String workerId,
    required String status,
    int otHours = 0,
  }) async {
    if (_dummy) {
      final siteAtt = _store.attendanceBySite.putIfAbsent(siteId, () => {});
      final dayAtt = siteAtt.putIfAbsent(date, () => {});
      dayAtt[workerId] = {'status': status, 'otHours': otHours};
      return {
        'success': true,
        'message': 'Attendance updated',
        'data': {'date': date, 'workerId': workerId, 'status': status, 'otHours': otHours},
      };
    }
    final r = await _client.dio.put('/sites/$siteId/attendance', data: {
      'date': date,
      'workerId': workerId,
      'status': status,
      'otHours': otHours,
    });
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> markAllAttendancePresent({
    required String siteId,
    required String date,
    required List<String> workerIds,
  }) async {
    if (_dummy) {
      final siteAtt = _store.attendanceBySite.putIfAbsent(siteId, () => {});
      final dayAtt = siteAtt.putIfAbsent(date, () => {});
      var marked = 0;
      for (final wid in workerIds) {
        if (!dayAtt.containsKey(wid)) {
          dayAtt[wid] = {'status': 'full', 'otHours': 0};
          marked++;
        }
      }
      return {
        'success': true,
        'message': '$marked workers marked present',
        'markedCount': marked,
      };
    }
    final r = await _client.dio.post('/sites/$siteId/attendance/mark-all', data: {
      'date': date,
      'workerIds': workerIds,
    });
    return _unwrapMap(r.data);
  }

  Future<List<Map<String, dynamic>>> getWorkerPayments(String siteId) async {
    if (_dummy) {
      return (_store.workerPaymentsBySite[siteId] ?? [])
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    final r = await _client.dio.get('/sites/$siteId/worker-payments');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> createWorkerPayment(
    String siteId,
    Map<String, dynamic> body,
  ) async {
    if (_dummy) {
      final created = <String, dynamic>{
        'id': _store.nextId('pay'),
        'workerId': body['workerId'],
        'kind': body['kind'] ?? 'advance',
        'amount': (body['amount'] as num?)?.toInt() ?? 0,
        'date': body['date'] ?? AppFormatters.todayIso(),
        if ((body['note'] ?? '').toString().isNotEmpty) 'note': body['note'],
      };
      _store.workerPaymentsBySite.putIfAbsent(siteId, () => []).add(created);
      return {'success': true, 'message': 'Payment recorded', 'data': created};
    }
    final r = await _client.dio.post('/sites/$siteId/worker-payments', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> deleteWorkerPayment(
    String siteId,
    String paymentId,
  ) async {
    if (_dummy) {
      _store.workerPaymentsBySite[siteId]
          ?.removeWhere((p) => p['id'].toString() == paymentId);
      return {'success': true, 'message': 'Payment deleted', 'id': paymentId};
    }
    final r = await _client.dio.delete('/sites/$siteId/worker-payments/$paymentId');
    return _unwrapMap(r.data);
  }

  // ===================== STOCK, INVENTORY LEDGER & REQUESTS CRUD =====================

  Future<List<Map<String, dynamic>>> getSiteStock(String siteId) async {
    if (_dummy) {
      return (_store.stockBySite[siteId] ?? [])
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    final r = await _client.dio.get('/sites/$siteId/stock');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> adjustStockItem({
    required String siteId,
    required String stockId,
    required int delta,
  }) async {
    if (_dummy) {
      final stockList = _store.stockBySite[siteId] ?? [];
      final idx = stockList.indexWhere((s) => s['id'].toString() == stockId);
      if (idx == -1) return {'success': false, 'message': 'Item not found'};
      final item = stockList[idx];
      final cur = (item['quantity'] as num?)?.toInt() ?? 0;
      item['quantity'] = (cur + delta).clamp(0, 1 << 30);

      final ledgerEntry = <String, dynamic>{
        'id': _store.nextId('inv'),
        'kind': delta > 0 ? 'received' : 'used',
        'itemName': item['name'],
        'unit': item['unit'],
        'altUnit': '',
        'qty': delta.abs(),
        'altQty': 0,
        'amount': (item['unitCost'] as num?)?.toInt() ?? 0,
        'gstRate': 0,
        'transport': 0,
        'date': AppFormatters.todayIso(),
        'partyName': delta > 0 ? (item['supplier'] ?? 'Supplier') : 'Site consumption',
        'receiverName': _store.profile['name'] ?? 'Alex Rivera',
        'receiverPhone': _store.profile['phone'] ?? '',
        'note': delta > 0 ? 'Quick receive' : 'Quick use on site',
        'noteKind': 'note',
        'available': delta > 0,
        'billPaid': false,
        'review': 'checked',
        'siteId': siteId,
      };
      _store.inventoryBySite.putIfAbsent(siteId, () => []).insert(0, ledgerEntry);
      return {
        'success': true,
        'message': 'Stock updated',
        'data': {'stock': Map<String, dynamic>.from(item), 'ledgerEntry': ledgerEntry},
      };
    }
    final r = await _client.dio.post('/sites/$siteId/stock/$stockId/adjust', data: {
      'delta': delta,
    });
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateStockItem(
    String siteId,
    String stockId,
    Map<String, dynamic> body,
  ) async {
    if (_dummy) {
      final list = _store.stockBySite[siteId] ?? [];
      final idx = list.indexWhere((s) => s['id'].toString() == stockId);
      final updated = <String, dynamic>{
        if (idx != -1) ...list[idx],
        ...body,
        'id': stockId,
      };
      if (idx != -1) list[idx] = updated;
      return {'success': true, 'message': 'Stock item updated', 'data': updated};
    }
    final r = await _client.dio.patch('/sites/$siteId/stock/$stockId', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> deleteStockItem(String siteId, String stockId) async {
    if (_dummy) {
      _store.stockBySite[siteId]?.removeWhere((s) => s['id'].toString() == stockId);
      return {'success': true, 'message': 'Stock item deleted', 'id': stockId};
    }
    final r = await _client.dio.delete('/sites/$siteId/stock/$stockId');
    return _unwrapMap(r.data);
  }

  Future<List<Map<String, dynamic>>> getInventoryLedger(String siteId) async {
    if (_dummy) {
      return (_store.inventoryBySite[siteId] ?? [])
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    final r = await _client.dio.get('/sites/$siteId/inventory');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> createInventoryEntry(
    String siteId,
    Map<String, dynamic> body,
  ) async {
    if (_dummy) {
      final kind = (body['kind'] ?? 'received').toString();
      final qty = (body['qty'] as num?)?.toInt() ?? 1;
      final amount = (body['amount'] as num?)?.toInt() ?? 0;
      final itemName = (body['itemName'] ?? '').toString();
      final unit = (body['unit'] ?? 'bags').toString();
      final partyName = (body['partyName'] ?? '—').toString();

      final created = <String, dynamic>{
        'id': _store.nextId('inv'),
        'kind': kind,
        'itemName': itemName,
        'unit': unit,
        'altUnit': body['altUnit'] ?? '',
        'qty': qty,
        'altQty': (body['altQty'] as num?)?.toInt() ?? 0,
        'amount': amount,
        'gstRate': (body['gstRate'] as num?)?.toInt() ?? 0,
        'transport': (body['transport'] as num?)?.toInt() ?? 0,
        'date': body['date'] ?? AppFormatters.todayIso(),
        'partyName': partyName,
        'receiverName': body['receiverName'] ?? (_store.profile['name'] ?? '—'),
        'receiverPhone': body['receiverPhone'] ?? '',
        if ((body['subcontractorName'] ?? '').toString().isNotEmpty)
          'subcontractorName': body['subcontractorName'],
        if ((body['subcontractorPhone'] ?? '').toString().isNotEmpty)
          'subcontractorPhone': body['subcontractorPhone'],
        'note': body['note'] ?? '',
        'noteKind': body['noteKind'] ?? 'note',
        'available': kind == 'received',
        'billPaid': false,
        'review': 'checked',
        'siteId': siteId,
      };
      _store.inventoryBySite.putIfAbsent(siteId, () => []).insert(0, created);

      final stockList = _store.stockBySite.putIfAbsent(siteId, () => []);
      final existingIdx = stockList.indexWhere(
        (s) => s['name'].toString().toLowerCase() == itemName.toLowerCase(),
      );
      if (kind == 'received') {
        if (existingIdx != -1) {
          stockList[existingIdx]['quantity'] =
              ((stockList[existingIdx]['quantity'] as num?)?.toInt() ?? 0) + qty;
        } else {
          stockList.add({
            'id': _store.nextId('sk'),
            'name': itemName,
            'category': 'Material',
            'unit': unit,
            'quantity': qty,
            'minThreshold': 0,
            'unitCost': qty > 0 ? (amount / qty).round() : 0,
            'supplier': partyName,
          });
        }
      } else if (kind == 'issued' || kind == 'used') {
        if (existingIdx != -1) {
          final cur = (stockList[existingIdx]['quantity'] as num?)?.toInt() ?? 0;
          stockList[existingIdx]['quantity'] = (cur - qty).clamp(0, 1 << 30);
        }
      }

      return {'success': true, 'message': 'Inventory entry saved', 'data': created};
    }
    final r = await _client.dio.post('/sites/$siteId/inventory', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateInventoryEntry(
    String siteId,
    String entryId,
    Map<String, dynamic> body,
  ) async {
    if (_dummy) {
      final list = _store.inventoryBySite[siteId] ?? [];
      final idx = list.indexWhere((e) => e['id'].toString() == entryId);
      final updated = <String, dynamic>{
        if (idx != -1) ...list[idx],
        ...body,
        'id': entryId,
      };
      if (idx != -1) list[idx] = updated;
      return {'success': true, 'message': 'Inventory entry updated', 'data': updated};
    }
    final r = await _client.dio.patch('/sites/$siteId/inventory/$entryId', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> markInventoryEntryReceived(
    String siteId,
    String entryId,
  ) async {
    if (_dummy) {
      final list = _store.inventoryBySite[siteId] ?? [];
      final idx = list.indexWhere((e) => e['id'].toString() == entryId);
      if (idx != -1 && list[idx]['available'] != true) {
        final item = list[idx];
        item['available'] = true;
        final stockList = _store.stockBySite.putIfAbsent(siteId, () => []);
        final sIdx = stockList.indexWhere(
          (s) => s['name'].toString().toLowerCase() == item['itemName'].toString().toLowerCase(),
        );
        final qty = (item['qty'] as num?)?.toInt() ?? 0;
        if (sIdx != -1) {
          stockList[sIdx]['quantity'] =
              ((stockList[sIdx]['quantity'] as num?)?.toInt() ?? 0) + qty;
        } else {
          stockList.add({
            'id': _store.nextId('sk'),
            'name': item['itemName'],
            'category': 'Material',
            'unit': item['unit'],
            'quantity': qty,
            'minThreshold': 0,
            'unitCost': qty > 0 ? (((item['amount'] as num?) ?? 0) / qty).round() : 0,
            'supplier': item['partyName'] ?? '—',
          });
        }
        return {'success': true, 'message': 'Received into stock', 'data': item};
      }
      return {'success': true, 'message': 'Already received'};
    }
    final r = await _client.dio.post('/sites/$siteId/inventory/$entryId/receive');
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> bulkSetBillsPaid({
    required List<String> entryIds,
    required bool paid,
  }) async {
    if (_dummy) {
      for (final list in _store.inventoryBySite.values) {
        for (final entry in list) {
          if (entryIds.contains(entry['id'].toString())) {
            entry['billPaid'] = paid;
          }
        }
      }
      return {
        'success': true,
        'message': '${entryIds.length} bills updated',
        'billPaid': paid,
      };
    }
    final r = await _client.dio.patch('/inventory/bills/bulk-status', data: {
      'entryIds': entryIds,
      'billPaid': paid,
    });
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> createCashEntry(Map<String, dynamic> body) async {
    if (_dummy) {
      final created = <String, dynamic>{
        'id': _store.nextId('cash'),
        'kind': body['kind'] ?? '',
        'amount': body['amount'] ?? 0,
        'description': body['description'] ?? '',
        'date': DateTime.now().toIso8601String(),
      };
      _store.cashEntries.insert(0, created);
      return {'success': true, 'message': 'Cash entry created', 'data': created};
    }
    final r = await _client.dio.post('/cashbook/entries', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateCashEntry(String id, Map<String, dynamic> body) async {
    if (_dummy) {
      final idx = _store.cashEntries.indexWhere((e) => e['id'].toString() == id);
      if (idx != -1) {
        _store.cashEntries[idx] = {..._store.cashEntries[idx], ...body};
      }
      return {'success': true, 'message': 'Cash entry updated', 'data': _store.cashEntries[idx]};
    }
    final r = await _client.dio.patch('/cashbook/entries/$id', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> deleteCashEntry(String id) async {
    if (_dummy) {
      final idx = _store.cashEntries.indexWhere((e) => e['id'].toString() == id);
      if (idx != -1) {
        _store.cashEntries.removeAt(idx);
      }
      return {'success': true, 'message': 'Cash entry deleted'};
    }
    final r = await _client.dio.delete('/cashbook/entries/$id');
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> workerAttendanceSummary(String siteId, String date) async {
    if (_dummy) {
      final siteWorkers = _store.workersBySite[siteId] ?? [];
      final entries = siteWorkers.where((w) => w['attendanceDate']?.toString().startsWith(date) ?? false).toList();
      return {'success': true, 'data': entries};
    }
    final r = await _client.dio.get('/sites/$siteId/attendance/summary', queryParameters: {'date': date});
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> toggleCloseMonth(String monthId) async {
    if (_dummy) {
      final idx = _store.closedMonths.indexWhere((m) => m['id'].toString() == monthId);
      if (idx != -1) {
        _store.closedMonths[idx]['isClosed'] = !_store.closedMonths[idx]['isClosed'];
      }
      return {'success': true, 'data': _store.closedMonths[idx]};
    }
    final r = await _client.dio.patch('/cashbook/closed-months/$monthId/toggle');
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> advanceMaterialRequest(String requestId) async {
    if (_dummy) {
      final idx = _store.materialRequests.indexWhere((m) => m['id'].toString() == requestId);
      if (idx != -1) {
        _store.materialRequests[idx]['status'] = 'advanced';
      }
      return {'success': true, 'data': _store.materialRequests[idx]};
    }
    final r = await _client.dio.patch('/inventory/requests/$requestId/advance');
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> deleteInventoryEntry(
    String siteId,
    String entryId,
  ) async {
    if (_dummy) {
      _store.inventoryBySite[siteId]?.removeWhere((e) => e['id'].toString() == entryId);
      return {'success': true, 'message': 'Inventory entry deleted', 'id': entryId};
    }
    final r = await _client.dio.delete('/sites/$siteId/inventory/$entryId');
    return _unwrapMap(r.data);
  }

  Future<List<Map<String, dynamic>>> getMaterialRequests(String siteId) async {
    if (_dummy) {
      return (_store.requestsBySite[siteId] ?? [])
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    final r = await _client.dio.get('/sites/$siteId/requests');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> createMaterialRequest(
    String siteId,
    Map<String, dynamic> body,
  ) async {
    if (_dummy) {
      final created = <String, dynamic>{
        'id': _store.nextId('rq'),
        'item': body['item'] ?? '',
        'qty': (body['qty'] as num?)?.toInt() ?? 1,
        'unit': body['unit'] ?? 'bags',
        'requestedBy': body['requestedBy'] ?? (_store.profile['name'] ?? 'Alex Rivera'),
        'date': body['date'] ?? AppFormatters.todayIso(),
        'status': body['status'] ?? 'pending',
        'urgency': body['urgency'] ?? 'Normal',
      };
      _store.requestsBySite.putIfAbsent(siteId, () => []).insert(0, created);
      return {'success': true, 'message': 'Request created', 'data': created};
    }
    final r = await _client.dio.post('/sites/$siteId/requests', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateMaterialRequestStatus(
    String siteId,
    String requestId,
    String status,
  ) async {
    if (_dummy) {
      final list = _store.requestsBySite[siteId] ?? [];
      final idx = list.indexWhere((r) => r['id'].toString() == requestId);
      if (idx != -1) list[idx]['status'] = status;
      return {
        'success': true,
        'message': 'Request status updated to $status',
        'data': idx != -1 ? Map<String, dynamic>.from(list[idx]) : {'id': requestId, 'status': status},
      };
    }
    final r = await _client.dio.patch(
      '/sites/$siteId/requests/$requestId',
      data: {'status': status},
    );
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> deleteMaterialRequest(
    String siteId,
    String requestId,
  ) async {
    if (_dummy) {
      _store.requestsBySite[siteId]?.removeWhere((r) => r['id'].toString() == requestId);
      return {'success': true, 'message': 'Request deleted', 'id': requestId};
    }
    final r = await _client.dio.delete('/sites/$siteId/requests/$requestId');
    return _unwrapMap(r.data);
  }

  // ===================== FLEET MACHINES & LOGS CRUD =====================

  Future<List<Map<String, dynamic>>> getFleetMachines({String? siteId}) async {
    if (_dummy) {
      var list = _store.fleetMachines.map((m) {
        final copy = Map<String, dynamic>.from(m);
        copy['status'] = _store.machineStatus[copy['id'].toString()] ?? 'operational';
        return copy;
      }).toList();
      if (siteId != null && siteId.isNotEmpty) {
        list = list.where((m) => m['siteId'] == siteId).toList();
      }
      return list;
    }
    final r = await _client.dio.get('/fleet/machines', queryParameters: {
      if (siteId != null && siteId.isNotEmpty) 'siteId': siteId,
    });
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> createFleetMachine(Map<String, dynamic> body) async {
    if (_dummy) {
      final id = _store.nextId('m');
      final created = <String, dynamic>{
        'id': id,
        'name': body['name'] ?? '',
        'category': body['category'] ?? 'Machinery',
        'type': body['type'] ?? 'Excavator',
        'siteId': body['siteId'] ?? 'skyview-towers',
        'driverName': body['driverName'] ?? '',
        'driverPhone': body['driverPhone'] ?? '',
        'startMeter': (body['startMeter'] as num?)?.toInt() ?? 0,
        'status': 'operational',
      };
      _store.fleetMachines.add(created);
      _store.machineStatus[id] = 'operational';
      return {'success': true, 'message': 'Machine added', 'data': created};
    }
    final r = await _client.dio.post('/fleet/machines', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateMachineStatus(
    String machineId,
    String status,
  ) async {
    if (_dummy) {
      _store.machineStatus[machineId] = status;
      return {'success': true, 'message': 'Machine status updated', 'id': machineId, 'status': status};
    }
    final r = await _client.dio.patch('/fleet/machines/$machineId/status', data: {
      'status': status,
    });
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> deleteFleetMachine(String machineId) async {
    if (_dummy) {
      _store.fleetMachines.removeWhere((m) => m['id'].toString() == machineId);
      _store.machineStatus.remove(machineId);
      return {'success': true, 'message': 'Machine removed', 'id': machineId};
    }
    final r = await _client.dio.delete('/fleet/machines/$machineId');
    return _unwrapMap(r.data);
  }

  Future<List<Map<String, dynamic>>> getFleetLogs(String siteId) async {
    if (_dummy) {
      return (_store.fleetLogsBySite[siteId] ?? [])
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    final r = await _client.dio.get('/sites/$siteId/fleet-logs');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> createFleetLog(
    String siteId,
    Map<String, dynamic> body,
  ) async {
    if (_dummy) {
      final created = <String, dynamic>{
        'id': _store.nextId('fl'),
        'machineId': body['machineId'],
        'kind': body['kind'] ?? 'runtime',
        'title': body['title'] ?? '',
        if (body['detail'] != null) 'detail': body['detail'],
        if (body['amount'] != null) 'amount': body['amount'],
        'date': body['date'] ?? AppFormatters.todayIso(),
        if (body['hours'] != null) 'hours': body['hours'],
        if (body['litres'] != null) 'litres': body['litres'],
        if (body['vendor'] != null) 'vendor': body['vendor'],
        if (body['nextDue'] != null) 'nextDue': body['nextDue'],
        if (body['repairStatus'] != null) 'repairStatus': body['repairStatus'],
        'urgent': body['kind'] == 'repair' && body['repairStatus'] == 'open',
        'review': 'checked',
      };
      _store.fleetLogsBySite.putIfAbsent(siteId, () => []).insert(0, created);
      if (created['urgent'] == true && body['machineId'] != null) {
        _store.machineStatus[body['machineId'].toString()] = 'maintenance';
      }
      return {'success': true, 'message': 'Fleet log saved', 'data': created};
    }
    final r = await _client.dio.post('/sites/$siteId/fleet-logs', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateFleetLog(
    String logId,
    Map<String, dynamic> body,
  ) async {
    if (_dummy) {
      for (final logs in _store.fleetLogsBySite.values) {
        final idx = logs.indexWhere((l) => l['id'].toString() == logId);
        if (idx != -1) {
          logs[idx] = {...logs[idx], ...body, 'id': logId};
          return {'success': true, 'message': 'Fleet log updated', 'data': logs[idx]};
        }
      }
      return {'success': false, 'message': 'Log not found'};
    }
    final r = await _client.dio.patch('/fleet/logs/$logId', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> deleteFleetLog(String siteId, String logId) async {
    if (_dummy) {
      _store.fleetLogsBySite[siteId]?.removeWhere((l) => l['id'].toString() == logId);
      return {'success': true, 'message': 'Fleet log deleted', 'id': logId};
    }
    final r = await _client.dio.delete('/sites/$siteId/fleet-logs/$logId');
    return _unwrapMap(r.data);
  }

  // ===================== CASHBOOK, PARTIES (KHATA) & CLOSED MONTHS CRUD =====================

  Future<List<Map<String, dynamic>>> getCashEntries({String? siteId}) async {
    if (_dummy) {
      var list = _store.cashEntries.map((e) => Map<String, dynamic>.from(e)).toList();
      if (siteId != null && siteId.isNotEmpty && siteId != 'all') {
        list = list.where((e) => e['siteId'] == siteId).toList();
      }
      return list;
    }
    final r = await _client.dio.get('/cashbook/entries', queryParameters: {
      if (siteId != null && siteId.isNotEmpty && siteId != 'all') 'siteId': siteId,
    });
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> createCashEntry(Map<String, dynamic> body) async {
    if (_dummy) {
      final created = <String, dynamic>{
        'id': _store.nextId('cash'),
        'date': body['date'] ?? AppFormatters.todayIso(),
        'kind': body['kind'] ?? 'expense',
        'amount': (body['amount'] as num?)?.toInt() ?? 0,
        'category': body['category'] ?? 'Site expenses',
        'partyId': body['partyId'],
        'note': body['note'] ?? '',
        'method': body['method'] ?? 'cash',
        'siteId': body['siteId'] ?? 'skyview-towers',
        'review': 'checked',
      };
      _store.cashEntries.insert(0, created);
      return {'success': true, 'message': 'Cash entry recorded', 'data': created};
    }
    final r = await _client.dio.post('/cashbook/entries', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateCashEntry(
    String id,
    Map<String, dynamic> body,
  ) async {
    if (_dummy) {
      final idx = _store.cashEntries.indexWhere((e) => e['id'].toString() == id);
      if (idx == -1) return {'success': false, 'message': 'Entry not found'};
      final old = _store.cashEntries[idx];
      final changes = <String>[];
      if (body['amount'] != null && body['amount'] != old['amount']) {
        changes.add('${AppFormatters.inr(old['amount'] as num)} → ${AppFormatters.inr(body['amount'] as num)}');
      }
      if (body['category'] != null && body['category'] != old['category']) {
        changes.add('${old['category']} → ${body['category']}');
      }
      if (body['date'] != null && body['date'] != old['date']) {
        changes.add('${AppFormatters.shortDate(old['date'].toString())} → ${AppFormatters.shortDate(body['date'].toString())}');
      }
      final updated = <String, dynamic>{...old, ...body, 'id': id};
      if (body.containsKey('accountantNote') && body['accountantNote'] == null) {
        updated.remove('accountantNote');
      }
      _store.cashEntries[idx] = updated;
      if (changes.isNotEmpty) {
        _store.cashEdits.insert(0, {
          'id': _store.nextId('edit'),
          'entryId': id,
          'at': DateTime.now().toIso8601String(),
          'summary': changes.join(' · '),
        });
      }
      return {'success': true, 'message': 'Entry updated', 'data': updated};
    }
    final r = await _client.dio.patch('/cashbook/entries/$id', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> deleteCashEntry(String id) async {
    if (_dummy) {
      _store.cashEntries.removeWhere((e) => e['id'].toString() == id);
      return {'success': true, 'message': 'Entry deleted', 'id': id};
    }
    final r = await _client.dio.delete('/cashbook/entries/$id');
    return _unwrapMap(r.data);
  }

  Future<List<Map<String, dynamic>>> getCashEdits() async {
    if (_dummy) {
      return _store.cashEdits.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    final r = await _client.dio.get('/cashbook/edits');
    return _unwrapList(r.data);
  }

  Future<List<Map<String, dynamic>>> getParties() async {
    if (_dummy) {
      return _store.parties.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    final r = await _client.dio.get('/cashbook/parties');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> createParty(Map<String, dynamic> body) async {
    if (_dummy) {
      final name = (body['name'] ?? '').toString().trim();
      final existing = _store.parties.where(
        (p) => p['name'].toString().toLowerCase() == name.toLowerCase(),
      );
      if (existing.isNotEmpty) {
        return {'success': true, 'message': 'Party exists', 'data': Map<String, dynamic>.from(existing.first)};
      }
      final created = <String, dynamic>{
        'id': _store.nextId('party'),
        'name': name,
        'type': body['type'] ?? 'other',
        'opening': (body['opening'] as num?)?.toInt() ?? 0,
      };
      _store.parties.add(created);
      return {'success': true, 'message': 'Party created', 'data': created};
    }
    final r = await _client.dio.post('/cashbook/parties', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateParty(String id, Map<String, dynamic> body) async {
    if (_dummy) {
      final idx = _store.parties.indexWhere((p) => p['id'].toString() == id);
      final updated = <String, dynamic>{
        if (idx != -1) ..._store.parties[idx],
        ...body,
        'id': id,
      };
      if (idx != -1) _store.parties[idx] = updated;
      return {'success': true, 'message': 'Party updated', 'data': updated};
    }
    final r = await _client.dio.patch('/cashbook/parties/$id', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> deleteParty(String id) async {
    if (_dummy) {
      _store.parties.removeWhere((p) => p['id'].toString() == id);
      return {'success': true, 'message': 'Party deleted', 'id': id};
    }
    final r = await _client.dio.delete('/cashbook/parties/$id');
    return _unwrapMap(r.data);
  }

  Future<List<String>> getClosedMonths() async {
    if (_dummy) return List<String>.from(_store.closedMonths);
    final r = await _client.dio.get('/cashbook/closed-months');
    final list = _unwrapList(r.data);
    return list.map((e) => (e['month'] ?? '').toString()).where((m) => m.isNotEmpty).toList();
  }

  Future<Map<String, dynamic>> toggleCloseMonth(String month) async {
    if (_dummy) {
      final isClosed = _store.closedMonths.contains(month);
      if (isClosed) {
        _store.closedMonths.remove(month);
      } else {
        _store.closedMonths.add(month);
      }
      return {
        'success': true,
        'month': month,
        'closed': !isClosed,
        'closedMonths': List<String>.from(_store.closedMonths),
      };
    }
    final r = await _client.dio.post('/cashbook/closed-months/toggle', data: {'month': month});
    return _unwrapMap(r.data);
  }

  // ===================== SITE DOCUMENTS CRUD =====================

  Future<List<Map<String, dynamic>>> getSiteDocuments(String siteId) async {
    if (_dummy) {
      return (_store.siteDocuments[siteId] ?? [])
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    final r = await _client.dio.get('/sites/$siteId/documents');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> createSiteDocument(
    String siteId,
    Map<String, dynamic> body,
  ) async {
    if (_dummy) {
      final created = <String, dynamic>{
        'id': _store.nextId('doc'),
        'siteId': siteId,
        'name': body['name'] ?? '',
        'category': body['category'] ?? 'Drawings',
        'meta': body['meta'] ?? 'Uploaded document',
        'date': body['date'] ?? AppFormatters.todayIso(),
      };
      _store.siteDocuments.putIfAbsent(siteId, () => []).insert(0, created);
      return {'success': true, 'message': 'Document added', 'data': created};
    }
    final r = await _client.dio.post('/sites/$siteId/documents', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateSiteDocument(
    String siteId,
    String docId,
    Map<String, dynamic> body,
  ) async {
    if (_dummy) {
      final list = _store.siteDocuments[siteId] ?? [];
      final idx = list.indexWhere((d) => d['id'].toString() == docId);
      final updated = <String, dynamic>{
        if (idx != -1) ...list[idx],
        ...body,
        'id': docId,
      };
      if (idx != -1) list[idx] = updated;
      return {'success': true, 'message': 'Document updated', 'data': updated};
    }
    final r = await _client.dio.patch('/sites/$siteId/documents/$docId', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> deleteSiteDocument(String siteId, String docId) async {
    if (_dummy) {
      _store.siteDocuments[siteId]?.removeWhere((d) => d['id'].toString() == docId);
      return {'success': true, 'message': 'Document deleted', 'id': docId};
    }
    final r = await _client.dio.delete('/sites/$siteId/documents/$docId');
    return _unwrapMap(r.data);
  }

  // ===================== SETTINGS & ACCOUNT CRUD =====================

  Future<Map<String, dynamic>> getUserSettingsProfile() async {
    if (_dummy) {
      return {
        'success': true,
        'profile': Map<String, dynamic>.from(_store.profile),
        'settings': Map<String, dynamic>.from(_store.settings),
        'team': _store.teamBySite,
      };
    }
    final r = await _client.dio.get('/settings');
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateUserProfile(Map<String, dynamic> body) async {
    if (_dummy) {
      _store.profile = {..._store.profile, ...body};
      return {
        'success': true,
        'message': 'Profile updated',
        'data': Map<String, dynamic>.from(_store.profile),
      };
    }
    final r = await _client.dio.patch('/settings/profile', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateAppSettings(Map<String, dynamic> body) async {
    if (_dummy) {
      _store.settings = {..._store.settings, ...body};
      return {
        'success': true,
        'message': 'Settings updated',
        'data': Map<String, dynamic>.from(_store.settings),
      };
    }
    final r = await _client.dio.patch('/settings/preferences', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (_dummy) {
      return {'success': true, 'message': 'Password updated successfully'};
    }
    final r = await _client.dio.post('/auth/change-password', data: {
      'currentPassword': currentPassword,
      'newPassword': newPassword,
    });
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> deleteAccount() async {
    if (_dummy) {
      _store.reset();
      return {'success': true, 'message': 'Account deleted and demo data reset'};
    }
    final r = await _client.dio.delete('/settings/account');
    return _unwrapMap(r.data);
  }

  Future<void> resetDemoData() async {
    if (_dummy) {
      _store.reset();
    }
  }
}
