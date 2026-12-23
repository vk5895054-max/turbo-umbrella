import '../../core/api/api_client.dart';
import '../../core/utils/formatters.dart';

class SiteOperationsRepository {
  SiteOperationsRepository({ApiClient? client})
    : _client = client ?? ApiClient.instance;
  final ApiClient _client;

  Map<String, dynamic> _unwrapMap(dynamic data) {
    final raw = Map<String, dynamic>.from(data is Map ? data : {});
    if (raw['data'] is Map) {
      return {...raw, ...Map<String, dynamic>.from(raw['data'] as Map)};
    }
    return raw;
  }

  Map<String, dynamic> _unwrapDeepMap(dynamic data) {
    var current = data is Map
        ? Map<String, dynamic>.from(data)
        : <String, dynamic>{};
    for (var i = 0; i < 4; i++) {
      if (current['data'] is Map) {
        current = Map<String, dynamic>.from(current['data'] as Map);
      } else {
        break;
      }
    }
    return current;
  }

  List<Map<String, dynamic>> _unwrapList(dynamic data) {
    dynamic list = data;
    if (data is Map) {
      list = data['items'] ?? data['data'] ?? data['results'] ?? [];
      // Recursively unwrap nested data maps (handles double-nested data.data.items)
      while (list is Map) {
        final next = list['items'] ?? list['data'] ?? list['results'];
        if (next == null) break;
        list = next;
      }
    }
    if (list is List) {
      return list
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return [];
  }

  // ===================== FIELD NORMALIZERS =====================

  Map<String, dynamic> _normalizeSite(Map<String, dynamic> s) {
    final floorsRaw = s['floors'];
    final floorsVal = floorsRaw is num
        ? floorsRaw.toInt()
        : int.tryParse((floorsRaw ?? '').toString());
    return {
      ...s,
      'progress': (s['progressPercent'] ?? s['progress'] ?? 0) is num
          ? ((s['progressPercent'] ?? s['progress'] ?? 0) as num).toInt()
          : int.tryParse(
                  (s['progressPercent'] ?? s['progress'] ?? 0).toString(),
                ) ??
                0,
      'manager': (s['supervisorName'] ?? s['manager'] ?? 'Site Manager')
          .toString(),
      'location': (s['location'] ?? s['address'] ?? s['city'] ?? '').toString(),
      'type': s['type']?.toString().trim().isNotEmpty == true
          ? s['type'].toString().trim()
          : null,
      'area': s['area']?.toString().trim().isNotEmpty == true
          ? s['area'].toString().trim()
          : null,
      'floors': floorsVal,
    };
  }

  String _mapCashCategoryToBackend(dynamic raw) {
    final v = (raw ?? '').toString().trim();
    return v.isEmpty ? 'misc' : v;
  }

  String _mapCashPaymentModeToBackend(dynamic raw) {
    final v = (raw ?? '').toString().toLowerCase().trim();
    if (v == 'upi') return 'upi';
    if (v == 'cheque') return 'cheque';
    if (v == 'bank' || v == 'bank_transfer' || v == 'neft') {
      return 'bank_transfer';
    }
    return 'cash';
  }

  Map<String, dynamic> _normalizeCashEntry(Map<String, dynamic> e) {
    final entryType = (e['entryType'] ?? '').toString().toLowerCase();
    final kind =
        (e['kind'] ??
                (entryType == 'credit'
                    ? 'income'
                    : entryType == 'transfer'
                    ? 'transfer'
                    : entryType == 'debit'
                    ? 'expense'
                    : 'expense'))
            .toString();
    final pMode = (e['paymentMode'] ?? e['method'] ?? 'cash').toString();
    final method = pMode == 'bank_transfer' ? 'bank' : pMode;
    final amt = (e['amount'] is num)
        ? (e['amount'] as num).round()
        : (double.tryParse((e['amount'] ?? '0').toString()) ?? 0).round();
    final dateStr = (e['date'] ?? AppFormatters.todayIso()).toString();
    return {
      ...e,
      'kind': kind,
      'amount': amt,
      'method': method,
      'note': (e['note'] ?? e['description'] ?? '').toString(),
      'partyId': e['partyId']?.toString(),
      'partyName': (e['partyName'] ?? '').toString(),
      'date': dateStr.length >= 10 ? dateStr.substring(0, 10) : dateStr,
      'review': (e['review'] ?? 'checked').toString(),
    };
  }

  String _mapFleetCategoryToBackend(dynamic rawCategory, dynamic rawType) {
    final cat = (rawCategory ?? '').toString().trim();
    if (cat == 'Machinery' || cat == 'Equipment') return cat;
    final text = '${rawCategory ?? ''} ${rawType ?? ''}'.toLowerCase();
    if (text.contains('equipment') ||
        text.contains('tool') ||
        text.contains('vibrator') ||
        text.contains('drill')) {
      return 'Equipment';
    }
    return 'Machinery';
  }

  String _mapFleetStatusToFrontend(dynamic raw) {
    switch ((raw ?? '').toString().toLowerCase()) {
      case 'active':
      case 'operational':
        return 'operational';
      case 'maintenance':
        return 'maintenance';
      case 'idle':
      case 'retired':
      case 'down':
        return 'down';
      default:
        return 'operational';
    }
  }

  String _mapFleetStatusToBackend(String status) {
    switch (status.toLowerCase()) {
      case 'operational':
      case 'active':
        return 'active';
      case 'maintenance':
        return 'maintenance';
      case 'down':
      case 'idle':
        return 'idle';
      case 'retired':
        return 'retired';
      default:
        return 'active';
    }
  }

  Map<String, dynamic> _normalizeFleetMachine(Map<String, dynamic> m) {
    final rawCat = (m['category'] ?? 'Machinery').toString();
    final normCat = rawCat == 'Equipment' ? 'Equipment' : 'Machinery';
    return {
      ...m,
      'category': normCat,
      'type': (m['assetType'] ?? m['type'] ?? m['registrationNumber'] ?? rawCat)
          .toString(),
      'driverName': (m['driverName'] ?? m['operatorName'] ?? '').toString(),
      'driverPhone': (m['driverPhone'] ?? m['operatorPhone'] ?? '').toString(),
      'startMeter': (m['startMeter'] is num)
          ? (m['startMeter'] as num).round()
          : (double.tryParse((m['startMeter'] ?? '0').toString()) ?? 0).round(),
      'status': _mapFleetStatusToFrontend(m['status']),
    };
  }

  Map<String, dynamic> _normalizeFleetLog(
    Map<String, dynamic> l,
    String machineId,
  ) {
    final logType = (l['logType'] ?? 'usage').toString().toLowerCase();
    final derivedKind = switch (logType) {
      'fuel' => 'fuel',
      'maintenance' => 'service',
      _ => 'runtime',
    };
    final dateStr = (l['date'] ?? AppFormatters.todayIso()).toString();
    final nextDueRaw = (l['nextDue'] ?? '').toString();
    final hoursVal = (l['hours'] ?? l['hoursWorked'] ?? 0);
    final litresVal = (l['litres'] ?? l['fuelLiters'] ?? 0);
    final amountVal = (l['amount'] ?? l['costAmount'] ?? 0);
    return {
      ...l,
      'machineId': (l['machineId'] ?? l['fleetId'] ?? machineId).toString(),
      'kind': (l['kind'] != null && l['kind'].toString().isNotEmpty)
          ? l['kind'].toString()
          : derivedKind,
      'title': (l['title'] ?? l['notes'] ?? logType).toString(),
      'detail': (l['detail'] ?? l['notes'] ?? '').toString(),
      'hours': hoursVal is num
          ? hoursVal.toDouble()
          : (double.tryParse(hoursVal.toString()) ?? 0),
      'litres': litresVal is num
          ? litresVal.toDouble()
          : (double.tryParse(litresVal.toString()) ?? 0),
      'amount': amountVal is num
          ? amountVal.round()
          : (double.tryParse(amountVal.toString()) ?? 0).round(),
      'nextDue': nextDueRaw.length >= 10
          ? nextDueRaw.substring(0, 10)
          : nextDueRaw,
      'review': (l['review'] ?? 'checked').toString(),
      'date': dateStr.length >= 10 ? dateStr.substring(0, 10) : dateStr,
    };
  }

  String _mapMaterialTypeToFrontend(dynamic rawType) {
    switch ((rawType ?? '').toString().toLowerCase()) {
      case 'purchase':
      case 'received':
        return 'received';
      case 'issue':
      case 'issued':
        return 'issued';
      case 'consumption':
      case 'used':
        return 'used';
      case 'transfer':
        return 'transfer';
      case 'return':
        return 'issued';
      case 'request':
      case 'requested':
        return 'requested';
      default:
        return 'received';
    }
  }

  String _mapMaterialTypeToBackend(String kind) {
    switch (kind.toLowerCase()) {
      case 'received':
      case 'purchase':
        return 'purchase';
      case 'issued':
      case 'issue':
        return 'issue';
      case 'used':
      case 'consumption':
        return 'consumption';
      case 'transfer':
        return 'transfer';
      case 'return':
        return 'return';
      case 'requested':
      case 'request':
        return 'request';
      default:
        return 'purchase';
    }
  }

  // ===================== PROJECTS & SITES CRUD =====================

  Future<List<Map<String, dynamic>>> getProjects() async {
    final r = await _client.dio.get(
      '/projects/my-projects',
      queryParameters: {'limit': 50},
    );
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> createProject(Map<String, dynamic> body) async {
    final payload = <String, dynamic>{
      'name': (body['name'] ?? '').toString().trim(),
      'location': (body['location'] ?? '').toString().trim().isEmpty
          ? 'Main Site'
          : body['location'].toString().trim(),
      if ((body['description'] ?? body['client'] ?? '')
          .toString()
          .trim()
          .isNotEmpty)
        'description': (body['description'] ?? body['client'])
            .toString()
            .trim(),
      if (body['startDate'] != null) 'startDate': body['startDate'],
      if (body['endDate'] != null) 'endDate': body['endDate'],
      if (body['budget'] != null) 'budget': body['budget'],
    };
    if (body.containsKey('projectManagerId')) {
      final pm = (body['projectManagerId'] ?? '').toString().trim();
      payload['projectManagerId'] = pm.isEmpty ? null : pm;
    }
    final r = await _client.dio.post('/projects', data: payload);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateProject(
    String id,
    Map<String, dynamic> body,
  ) async {
    final payload = <String, dynamic>{
      if (body['name'] != null) 'name': body['name'],
      if (body['location'] != null) 'location': body['location'],
      if (body['description'] != null || body['client'] != null)
        'description': body['description'] ?? body['client'],
      if (const {
        'draft',
        'active',
        'completed',
        'archived',
      }.contains(body['status']))
        'status': body['status'],
    };
    if (body.containsKey('projectManagerId')) {
      final pm = (body['projectManagerId'] ?? '').toString().trim();
      payload['projectManagerId'] = pm.isEmpty ? null : pm;
    }
    if (body.containsKey('applyToAllSites')) {
      payload['applyToAllSites'] = body['applyToAllSites'] == true;
    }
    final r = await _client.dio.patch('/projects/$id', data: payload);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> deleteProject(String id) async {
    final r = await _client.dio.patch(
      '/projects/$id',
      data: {'status': 'archived'},
    );
    return _unwrapMap(r.data);
  }

  Future<List<Map<String, dynamic>>> getSites({String? projectId}) async {
    final r = (projectId != null && projectId.isNotEmpty)
        ? await _client.dio.get('/projects/$projectId/sites')
        : await _client.dio.get('/sites/my-sites');
    return _unwrapList(r.data).map(_normalizeSite).toList();
  }

  Future<List<Map<String, dynamic>>> getSiteEngineers() async {
    final r = await _client.dio.get('/users/site-engineers');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> createSiteEngineer({
    required String fullName,
    required String phone,
    required String password,
    String? email,
  }) async {
    final payload = <String, dynamic>{
      'fullName': fullName.trim(),
      'phone': phone,
      'password': password,
      'role': 'site_engineer',
      if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
    };
    final r = await _client.dio.post('/users', data: payload);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> createSite(Map<String, dynamic> body) async {
    final projId = (body['projectId'] ?? '').toString().trim();
    final payload = <String, dynamic>{
      'name': (body['name'] ?? '').toString().trim(),
      if ((body['location'] ?? '').toString().trim().isNotEmpty)
        'location': body['location'].toString().trim(),
      if ((body['city'] ?? '').toString().trim().isNotEmpty)
        'city': body['city'].toString().trim(),
      if ((body['type'] ?? '').toString().trim().isNotEmpty)
        'type': body['type'].toString().trim(),
      if ((body['description'] ?? '').toString().trim().isNotEmpty)
        'description': body['description'].toString().trim(),
      if (body['active'] != null) 'active': body['active'] == true,
      if (body['hold'] != null) 'hold': body['hold'] == true,
      if ((body['projectManagerId'] ?? '').toString().trim().isNotEmpty)
        'projectManagerId': body['projectManagerId'].toString().trim(),
      if (projId.isNotEmpty) 'projectId': projId,
    };
    final r = await _client.dio.post('/sites', data: payload);
    final map = _unwrapMap(r.data);
    return map['data'] is Map
        ? {
            ...map,
            'data': _normalizeSite(
              Map<String, dynamic>.from(map['data'] as Map),
            ),
          }
        : _normalizeSite(map);
  }

  Future<Map<String, dynamic>> updateSite(
    String id,
    Map<String, dynamic> body,
  ) async {
    final payload = <String, dynamic>{
      if (body['name'] != null) 'name': body['name'],
      if (body['location'] != null) 'location': body['location'],
      if (body['city'] != null) 'city': body['city'],
      if (body['type'] != null) 'type': body['type'].toString().trim(),
      if (body['description'] != null) 'description': body['description'],
      if (body['active'] != null) 'active': body['active'] == true,
      if (body['hold'] != null) 'hold': body['hold'] == true,
      if (const {
        'active',
        'inactive',
        'on_hold',
        'completed',
      }.contains(body['status']))
        'status': body['status'],
    };
    if (body.containsKey('projectManagerId')) {
      final pm = (body['projectManagerId'] ?? '').toString().trim();
      // Explicit null clears the site override -> site follows project PM.
      payload['projectManagerId'] = pm.isEmpty ? null : pm;
    }
    if ((body['projectId'] ?? '').toString().trim().isNotEmpty) {
      payload['projectId'] = body['projectId'].toString().trim();
    }
    final r = await _client.dio.patch('/sites/$id', data: payload);
    final map = _unwrapMap(r.data);
    return map['data'] is Map
        ? {
            ...map,
            'data': _normalizeSite(
              Map<String, dynamic>.from(map['data'] as Map),
            ),
          }
        : _normalizeSite(map);
  }

  Future<Map<String, dynamic>> deleteSite(String id) async {
    final r = await _client.dio.patch(
      '/sites/$id',
      data: {'status': 'inactive'},
    );
    return _unwrapMap(r.data);
  }

  // ===================== WORKERS, ATTENDANCE & PAYMENTS CRUD =====================

  /// Fetch labour attendance grouped by category (Staff, Labour, etc.)
  /// GET /sites/{siteId}/labour
  Future<List<Map<String, dynamic>>> getSiteLabourByCategory(
    String siteId,
  ) async {
    final r = await _client.dio.get('/sites/$siteId/labour');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> getLabourMonthlySalary(
    String siteId, {
    String? month,
  }) async {
    final r = await _client.dio.get(
      '/sites/$siteId/labour/salary',
      queryParameters: {if (month != null && month.isNotEmpty) 'month': month},
    );
    return _unwrapDeepMap(r.data);
  }

  Future<List<Map<String, dynamic>>> getLabourPayments(
    String siteId, {
    String? month,
    String? workerKey,
  }) async {
    final r = await _client.dio.get(
      '/sites/$siteId/labour/payments',
      queryParameters: {
        if (month != null && month.isNotEmpty) 'month': month,
        if (workerKey != null && workerKey.isNotEmpty) 'workerKey': workerKey,
      },
    );
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> createLabourPayment(
    String siteId,
    Map<String, dynamic> body,
  ) async {
    final r = await _client.dio.post(
      '/sites/$siteId/labour/payments',
      data: body,
    );
    return _unwrapDeepMap(r.data);
  }

  Future<Map<String, dynamic>> deleteLabourPayment(
    String siteId,
    String paymentId,
  ) async {
    final r = await _client.dio.delete(
      '/sites/$siteId/labour/payments/$paymentId',
    );
    return _unwrapDeepMap(r.data);
  }

  Future<List<Map<String, dynamic>>> getSiteWorkers(String siteId) async {
    final hiredFuture = _client.dio
        .get('/workers/hired', queryParameters: {'limit': 100})
        .catchError((_) => throw Exception('skip'));
    final workers = <Map<String, dynamic>>[];
    final seenIds = <String>{};

    try {
      final hiredRes = await hiredFuture;
      for (final item in _unwrapList(hiredRes.data)) {
        final workerMap = item['worker'] is Map
            ? Map<String, dynamic>.from(item['worker'] as Map)
            : <String, dynamic>{};
        final userMap = workerMap['user'] is Map
            ? Map<String, dynamic>.from(workerMap['user'] as Map)
            : <String, dynamic>{};
        final id = (workerMap['id'] ?? item['workerId'] ?? item['id'] ?? '')
            .toString();
        if (id.isEmpty || seenIds.contains(id)) continue;
        seenIds.add(id);
        workers.add({
          'id': id,
          'assignmentId': item['id']?.toString(),
          'userId': (workerMap['userId'] ?? userMap['id'])?.toString(),
          'name': (userMap['fullName'] ?? item['workerName'] ?? 'Worker')
              .toString(),
          'role': (workerMap['skill'] ?? item['role'] ?? 'Staff').toString(),
          'kind': 'staff', // Hired workers are staff
          'payMode': 'daily',
          'employer': 'company',
          'dailyRate':
              num.tryParse(item['dailyWage']?.toString() ?? '')?.toInt() ??
              num.tryParse(workerMap['dailyWage']?.toString() ?? '')?.toInt() ??
              500,
          'siteId': (item['siteId'] ?? siteId).toString(),
        });
      }
    } catch (_) {}

    // Do not merge /sites/:siteId/labour records here. Their IDs identify
    // aggregate labour-cost records, not rows in the workers table, and would
    // fail when submitted as workerId to the attendance API.
    return workers;
  }

  Future<Map<String, dynamic>> createSiteWorker(
    String siteId,
    Map<String, dynamic> body,
  ) async {
    if ((body['workerId'] ?? '').toString().trim().isNotEmpty) {
      final r = await _client.dio.post(
        '/workers/hire',
        data: {
          'workerId': body['workerId'].toString().trim(),
          if (body['tenderId'] != null) 'tenderId': body['tenderId'],
          if (body['dailyRate'] != null) 'dailyWage': body['dailyRate'],
          if (body['role'] != null) 'role': body['role'],
        },
      );
      return _unwrapMap(r.data);
    }

    final name = (body['name'] ?? '').toString().trim();
    final role = (body['role'] ?? body['category'] ?? body['kind'] ?? 'Labour')
        .toString()
        .trim();
    final kind = (body['kind'] ?? '').toString().trim() == 'staff'
        ? 'staff'
        : 'labour';
    final employer =
        (body['employer'] ?? '').toString().trim() == 'subcontractor'
        ? 'subcontractor'
        : 'company';
    final contractor = (body['contractor'] ?? '').toString().trim();
    final dailyRate = body['dailyRate'] is num
        ? (body['dailyRate'] as num).toDouble()
        : num.tryParse(
                (body['dailyRate'] ?? body['dailyWage'] ?? '').toString(),
              ) ??
              500;
    final monthlyRate = body['monthlyRate'] is num
        ? (body['monthlyRate'] as num).toDouble()
        : num.tryParse((body['monthlyRate'] ?? '').toString());

    final r = await _client.dio.post(
      '/sites/$siteId/labour',
      data: {
        'siteId': siteId,
        'date': body['date'] ?? AppFormatters.todayIso(),
        'headcount': (body['headcount'] as num?)?.toInt() ?? 1,
        'name': name,
        'role': role.isEmpty ? 'Labour' : role,
        'kind': kind,
        'category': role.isEmpty ? 'Labour' : role,
        'employer': employer,
        if (employer == 'subcontractor')
          'contractor': contractor.isEmpty ? 'Unassigned' : contractor,
        'dailyRate': dailyRate,
        'dailyWage': dailyRate,
        if (monthlyRate != null && monthlyRate > 0) 'monthlyRate': monthlyRate,
        if (body['status'] != null)
          'status': switch (body['status'].toString()) {
            'full' => 'full_day',
            'half' => 'half_day',
            _ => body['status'].toString(),
          },
        if (body['overtimeHours'] != null)
          'overtimeHours': (body['overtimeHours'] as num).toDouble(),
        if (name.isNotEmpty) 'remarks': name,
        if ((body['gender'] ?? '').toString().trim().isNotEmpty)
          'gender': body['gender'].toString().trim(),
        if ((body['payMode'] ?? '').toString().trim().isNotEmpty)
          'payMode': body['payMode'].toString().trim(),
      },
    );
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateLabourRecord({
    required String siteId,
    required String recordId,
    String? status,
    double? overtimeHours,
  }) async {
    final apiStatus = switch (status) {
      'full' => 'full_day',
      'half' => 'half_day',
      'absent' => 'absent',
      _ => status,
    };
    final r = await _client.dio.patch(
      '/sites/$siteId/labour/$recordId',
      data: {
        if (apiStatus != null) 'status': apiStatus,
        if (overtimeHours != null) 'overtimeHours': overtimeHours,
      },
    );
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateSiteWorker(
    String siteId,
    String workerId,
    Map<String, dynamic> body,
  ) async {
    final r = await _client.dio.patch(
      '/workers/assignments/$workerId',
      data: body,
    );
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> deleteSiteWorker(
    String siteId,
    String workerId,
  ) async {
    final r = await _client.dio.delete('/sites/$siteId/workers/$workerId');
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> deleteLabourEntry(
    String siteId,
    String entryId,
  ) async {
    final r = await _client.dio.delete('/sites/$siteId/labour/$entryId');
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> bulkDeleteAttendanceMembers(
    String siteId, {
    List<String> workerIds = const [],
    List<String> labourIds = const [],
  }) async {
    final r = await _client.dio.post(
      '/sites/$siteId/attendance-members/bulk-delete',
      data: {'workerIds': workerIds, 'labourIds': labourIds},
    );
    return _unwrapDeepMap(r.data);
  }

  Future<Map<String, Map<String, Map<String, dynamic>>>> getSiteAttendance(
    String siteId,
  ) async {
    final r = await _client.dio.get('/sites/$siteId/attendance');
    final result = <String, Map<String, Map<String, dynamic>>>{};

    final rows = _unwrapList(r.data);
    if (rows.isNotEmpty) {
      for (final row in rows) {
        final rawDate = (row['date'] ?? AppFormatters.todayIso()).toString();
        final date = rawDate.length >= 10 ? rawDate.substring(0, 10) : rawDate;
        final workerMap = row['worker'] is Map
            ? Map<String, dynamic>.from(row['worker'] as Map)
            : null;
        final wid = (row['workerId'] ?? '').toString();
        final uid = (row['userId'] ?? workerMap?['id'] ?? '').toString();
        final primaryId = wid.isNotEmpty ? wid : uid;
        if (primaryId.isEmpty) continue;
        final backendStatus = (row['status'] ?? 'present')
            .toString()
            .toLowerCase();
        final status = backendStatus == 'half_day'
            ? 'half'
            : backendStatus == 'absent'
            ? 'absent'
            : 'full';
        var otHours = ((row['overtimeMinutes'] as num?)?.toInt() ?? 0) ~/ 60;
        if (otHours == 0 && row['overtime'] is String) {
          final match = RegExp(
            r'^(\d+)h',
          ).firstMatch(row['overtime'].toString());
          if (match != null) {
            otHours = int.tryParse(match.group(1) ?? '0') ?? 0;
          }
        }
        final entry = {'status': status, 'otHours': otHours};
        final dayBucket = result.putIfAbsent(date, () => {});
        // Newest record wins; ignore older duplicate rows for the same
        // worker/date so a previous day's mark cannot be overwritten.
        dayBucket.putIfAbsent(primaryId, () => entry);
        if (uid.isNotEmpty && uid != primaryId) {
          dayBucket.putIfAbsent(uid, () => Map<String, dynamic>.from(entry));
        }
      }
      return result;
    }

    final raw = _unwrapMap(r.data);
    raw.forEach((date, val) {
      if (val is Map) {
        result[date] = val.map(
          (k, v) => MapEntry(
            k.toString(),
            v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{},
          ),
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
    // Map local status to API status
    final apiStatus = switch (status) {
      'full' => 'full_day',
      'half' => 'half_day',
      'absent' => 'absent',
      _ => status,
    };

    final r = await _client.dio.post(
      '/sites/$siteId/attendance',
      data: {
        'workerId': workerId,
        'status': apiStatus,
        'date': date,
        'overtimeMinutes': status == 'absent' ? 0 : otHours * 60,
      },
    );
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> markAllAttendancePresent({
    required String siteId,
    required String date, // YYYY-MM-DD
    required List<String> workerIds,
  }) async {
    final failedWorkerIds = <String>[];
    var marked = 0;

    for (final workerId in workerIds) {
      try {
        await _client.dio.post(
          '/sites/$siteId/attendance',
          data: {'workerId': workerId, 'status': 'full_day', 'date': date},
        );
        marked++;
      } catch (_) {
        failedWorkerIds.add(workerId);
      }
    }

    return {
      'success': failedWorkerIds.isEmpty,
      'message': '$marked workers marked present',
      'markedCount': marked,
      'failedWorkerIds': failedWorkerIds,
    };
  }

  Future<List<Map<String, dynamic>>> getWorkerPayments(String siteId) async {
    final r = await _client.dio.get(
      '/payments',
      queryParameters: {'limit': 100},
    );
    return _unwrapList(
      r.data,
    ).where((p) => p['siteId'] == null || p['siteId'].toString() == siteId).map(
      (p) {
        final created =
            (p['createdAt'] ?? p['date'] ?? AppFormatters.todayIso())
                .toString();
        return {
          ...p,
          'kind': (p['kind'] ?? p['paymentType'] ?? 'advance').toString(),
          'amount': (p['amount'] is num)
              ? (p['amount'] as num).round()
              : (double.tryParse((p['amount'] ?? '0').toString()) ?? 0).round(),
          'date': created.length >= 10 ? created.substring(0, 10) : created,
          'note': (p['note'] ?? p['remarks'] ?? p['description'] ?? '')
              .toString(),
        };
      },
    ).toList();
  }

  Future<Map<String, dynamic>> createWorkerPayment(
    String siteId,
    Map<String, dynamic> body,
  ) async {
    final payload = <String, dynamic>{
      'siteId': siteId,
      if (body['workerId'] != null) 'workerId': body['workerId'],
      'amount': (body['amount'] as num?)?.toDouble() ?? 0,
      'paymentType': (body['kind'] ?? body['paymentType'] ?? 'advance')
          .toString(),
      if ((body['note'] ?? body['remarks'] ?? '').toString().trim().isNotEmpty)
        'remarks': (body['note'] ?? body['remarks']).toString().trim(),
    };
    final r = await _client.dio.post('/payments', data: payload);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> deleteWorkerPayment(
    String siteId,
    String paymentId,
  ) async {
    final r = await _client.dio.patch(
      '/payments/$paymentId/status',
      data: {'status': 'cancelled'},
    );
    return _unwrapMap(r.data);
  }

  // ===================== STOCK, INVENTORY LEDGER & REQUESTS CRUD =====================

  Future<String?> _resolveMaterialId(String? itemName) async {
    final r = await _client.dio.get(
      '/materials',
      queryParameters: {
        'limit': 50,
        if (itemName != null && itemName.trim().isNotEmpty)
          'search': itemName.trim(),
      },
    );
    var items = _unwrapList(r.data);
    if (items.isEmpty && itemName != null && itemName.trim().isNotEmpty) {
      final fallback = await _client.dio.get(
        '/materials',
        queryParameters: {'limit': 50},
      );
      items = _unwrapList(fallback.data);
    }
    if (items.isEmpty) return null;
    if (itemName != null && itemName.trim().isNotEmpty) {
      final q = itemName.trim().toLowerCase();
      final exact = items.where(
        (m) => (m['name'] ?? '').toString().toLowerCase() == q,
      );
      if (exact.isNotEmpty) return exact.first['id']?.toString();
    }
    return items.first['id']?.toString();
  }

  Future<List<Map<String, dynamic>>> getSiteStock(String siteId) async {
    final r = await _client.dio.get('/sites/$siteId/materials/stock');
    return _unwrapList(r.data).map((s) {
      final mat = s['material'] is Map
          ? Map<String, dynamic>.from(s['material'] as Map)
          : <String, dynamic>{};
      final qtyRaw = s['balance'] ?? s['quantity'] ?? s['currentStock'] ?? 0;
      final qty = qtyRaw is num
          ? qtyRaw
          : (num.tryParse(qtyRaw.toString()) ?? 0);
      final threshRaw =
          s['minStockThreshold'] ??
          s['minThreshold'] ??
          mat['minStockThreshold'] ??
          0;
      final threshold = threshRaw is num
          ? threshRaw
          : (num.tryParse(threshRaw.toString()) ?? 0);
      final rateRaw =
          s['defaultRate'] ?? s['unitCost'] ?? mat['defaultRate'] ?? 0;
      final rate = rateRaw is num
          ? rateRaw
          : (num.tryParse(rateRaw.toString()) ?? 0);
      return {
        ...s,
        'id': (s['materialId'] ?? s['id'] ?? '').toString(),
        'materialId': (s['materialId'] ?? s['id'] ?? '').toString(),
        'name': (s['materialName'] ?? mat['name'] ?? s['name'] ?? 'Material')
            .toString(),
        'category': (s['category'] ?? mat['category'] ?? 'Material').toString(),
        'unit': (s['unit'] ?? mat['unit'] ?? 'units').toString(),
        'supplier': (s['supplier'] ?? mat['supplier'] ?? '').toString(),
        'quantity': qty.round(),
        'minThreshold': threshold.round(),
        'unitCost': rate.round(),
      };
    }).toList();
  }

  Future<Map<String, dynamic>> adjustStockItem({
    required String siteId,
    required String stockId,
    required int delta,
  }) async {
    final r = await _client.dio.post(
      '/sites/$siteId/materials',
      data: {
        'materialId': stockId,
        'type': delta > 0 ? 'purchase' : 'consumption',
        'date': AppFormatters.todayIso(),
        'quantity': delta.abs() == 0 ? 1 : delta.abs(),
        'remarks': delta > 0 ? 'Quick receive' : 'Quick use on site',
      },
    );
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateStockItem(
    String siteId,
    String stockId,
    Map<String, dynamic> body,
  ) async {
    final payload = <String, dynamic>{
      if (body['name'] != null) 'name': body['name'].toString().trim(),
      if (body['unit'] != null) 'unit': body['unit'].toString().trim(),
      if (body['category'] != null)
        'category': body['category'].toString().trim(),
      if (body['unitCost'] != null || body['defaultRate'] != null)
        'defaultRate': ((body['unitCost'] ?? body['defaultRate']) as num)
            .toDouble(),
      if (body['minThreshold'] != null || body['minStockThreshold'] != null)
        'minStockThreshold':
            ((body['minThreshold'] ?? body['minStockThreshold']) as num)
                .toDouble(),
      if (body['supplier'] != null)
        'supplier': body['supplier'].toString().trim(),
    };
    final r = await _client.dio.patch(
      '/sites/$siteId/materials/stock/$stockId',
      data: payload,
    );
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> deleteStockItem(
    String siteId,
    String stockId,
  ) async {
    final r = await _client.dio.delete(
      '/sites/$siteId/materials/stock/$stockId',
    );
    return _unwrapMap(r.data);
  }

  Map<String, dynamic> _normalizeInventoryEntry(
    Map<String, dynamic> t,
    String siteId,
  ) {
    final mat = t['material'] is Map
        ? Map<String, dynamic>.from(t['material'] as Map)
        : <String, dynamic>{};
    final rawType = (t['type'] ?? 'purchase').toString().toLowerCase();
    final qtyRaw = t['quantity'] ?? t['qty'] ?? 0;
    final qty = qtyRaw is num ? qtyRaw : (num.tryParse(qtyRaw.toString()) ?? 0);
    final altQtyRaw = t['altQty'] ?? 0;
    final altQty = altQtyRaw is num
        ? altQtyRaw
        : (num.tryParse(altQtyRaw.toString()) ?? 0);
    final costRaw = t['totalCost'] ?? t['amount'] ?? t['rate'] ?? 0;
    final totalCost = costRaw is num
        ? costRaw
        : (num.tryParse(costRaw.toString()) ?? 0);
    final gstRaw = t['gstRate'] ?? 0;
    final gstRate = gstRaw is num
        ? gstRaw
        : (num.tryParse(gstRaw.toString()) ?? 0);
    final transpRaw = t['transport'] ?? 0;
    final transport = transpRaw is num
        ? transpRaw
        : (num.tryParse(transpRaw.toString()) ?? 0);
    final dateStr = (t['date'] ?? AppFormatters.todayIso()).toString();
    final dueStr = (t['dueDate'] ?? '').toString();
    final reqStatus = (t['requestStatus'] ?? '').toString().toLowerCase();
    return {
      ...t,
      'kind': _mapMaterialTypeToFrontend(rawType),
      'itemName':
          (t['itemName'] ?? mat['name'] ?? t['materialName'] ?? 'Material')
              .toString(),
      'unit': (t['unit'] ?? mat['unit'] ?? 'units').toString(),
      'altUnit': (t['altUnit'] ?? '').toString(),
      'qty': qty.round(),
      'altQty': altQty.round(),
      'amount': totalCost.round(),
      'gstRate': gstRate.round(),
      'transport': transport.round(),
      'date': dateStr.length >= 10 ? dateStr.substring(0, 10) : dateStr,
      'dueDate': dueStr.length >= 10 ? dueStr.substring(0, 10) : null,
      'partyName': (t['partyName'] ?? t['supplier'] ?? '—').toString(),
      'receiverName': (t['receiverName'] ?? '—').toString(),
      'receiverPhone': (t['receiverPhone'] ?? '').toString(),
      'subcontractorName': t['subcontractorName']?.toString(),
      'subcontractorPhone': t['subcontractorPhone']?.toString(),
      'note': (t['note'] ?? t['remarks'] ?? '').toString(),
      'noteKind': (t['noteKind'] ?? 'note').toString(),
      'available':
          t['available'] == true ||
          rawType == 'purchase' ||
          reqStatus == 'fulfilled',
      'billPaid': t['billPaid'] == true,
      'review': (t['review'] ?? 'checked').toString(),
      'siteId': (t['siteId'] ?? siteId).toString(),
    };
  }

  Future<List<Map<String, dynamic>>> getInventoryLedger(String siteId) async {
    final r = await _client.dio.get('/sites/$siteId/materials');
    return _unwrapList(
      r.data,
    ).map((t) => _normalizeInventoryEntry(t, siteId)).toList();
  }

  Future<Map<String, dynamic>> createInventoryEntry(
    String siteId,
    Map<String, dynamic> body,
  ) async {
    final qty = (body['qty'] ?? body['quantity'] ?? 1) as num;
    final amount = (body['amount'] as num?)?.toDouble() ?? 0;
    final kind = (body['kind'] ?? 'received').toString();

    final payload = <String, dynamic>{
      if ((body['materialId'] ?? '').toString().isNotEmpty)
        'materialId': body['materialId'],
      if ((body['itemName'] ?? '').toString().trim().isNotEmpty)
        'itemName': body['itemName'].toString().trim(),
      if ((body['unit'] ?? '').toString().trim().isNotEmpty)
        'unit': body['unit'].toString().trim(),
      'type': _mapMaterialTypeToBackend(kind),
      'date': body['date'] ?? AppFormatters.todayIso(),
      'quantity': qty <= 0 ? 1 : qty,
      'amount': amount,
      if ((body['altUnit'] ?? '').toString().trim().isNotEmpty)
        'altUnit': body['altUnit'].toString().trim(),
      if (body['altQty'] != null) 'altQty': (body['altQty'] as num).toDouble(),
      if (body['gstRate'] != null)
        'gstRate': (body['gstRate'] as num).toDouble(),
      if (body['transport'] != null)
        'transport': (body['transport'] as num).toDouble(),
      if ((body['note'] ?? body['remarks'] ?? '').toString().trim().isNotEmpty)
        'remarks': (body['note'] ?? body['remarks']).toString().trim(),
      if ((body['partyName'] ?? body['supplier'] ?? '')
          .toString()
          .trim()
          .isNotEmpty)
        'partyName': (body['partyName'] ?? body['supplier']).toString().trim(),
      if ((body['receiverName'] ?? '').toString().trim().isNotEmpty)
        'receiverName': body['receiverName'].toString().trim(),
      if ((body['receiverPhone'] ?? '').toString().trim().isNotEmpty)
        'receiverPhone': body['receiverPhone'].toString().trim(),
      if ((body['subcontractorName'] ?? '').toString().trim().isNotEmpty)
        'subcontractorName': body['subcontractorName'].toString().trim(),
      if ((body['subcontractorPhone'] ?? '').toString().trim().isNotEmpty)
        'subcontractorPhone': body['subcontractorPhone'].toString().trim(),
      if (body['noteKind'] != null) 'noteKind': body['noteKind'].toString(),
      if (body['available'] != null) 'available': body['available'] == true,
      if (body['dueDate'] != null) 'dueDate': body['dueDate'],
    };

    final r = await _client.dio.post('/sites/$siteId/materials', data: payload);
    final raw = _unwrapDeepMap(r.data);
    if (raw['id'] != null) {
      return {'success': true, 'data': _normalizeInventoryEntry(raw, siteId)};
    }
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateInventoryEntry(
    String siteId,
    String entryId,
    Map<String, dynamic> body,
  ) async {
    final payload = <String, dynamic>{
      if (body['kind'] != null)
        'type': _mapMaterialTypeToBackend(body['kind'].toString()),
      if (body['date'] != null) 'date': body['date'],
      if (body['qty'] != null || body['quantity'] != null)
        'quantity': ((body['qty'] ?? body['quantity']) as num).toDouble(),
      if (body['amount'] != null) 'amount': (body['amount'] as num).toDouble(),
      if (body['altUnit'] != null) 'altUnit': body['altUnit'],
      if (body['altQty'] != null) 'altQty': (body['altQty'] as num).toDouble(),
      if (body['gstRate'] != null)
        'gstRate': (body['gstRate'] as num).toDouble(),
      if (body['transport'] != null)
        'transport': (body['transport'] as num).toDouble(),
      if (body['partyName'] != null) 'partyName': body['partyName'],
      if (body['receiverName'] != null) 'receiverName': body['receiverName'],
      if (body['receiverPhone'] != null) 'receiverPhone': body['receiverPhone'],
      if (body['subcontractorName'] != null)
        'subcontractorName': body['subcontractorName'],
      if (body['subcontractorPhone'] != null)
        'subcontractorPhone': body['subcontractorPhone'],
      if (body['note'] != null || body['remarks'] != null)
        'remarks': body['note'] ?? body['remarks'],
      if (body['noteKind'] != null) 'noteKind': body['noteKind'],
      if (body['available'] != null) 'available': body['available'] == true,
      if (body['billPaid'] != null) 'billPaid': body['billPaid'] == true,
      if (body.containsKey('dueDate')) 'dueDate': body['dueDate'],
      if (body['review'] != null) 'review': body['review'],
      if (body.containsKey('accountantNote'))
        'accountantNote': body['accountantNote'],
    };

    final r = await _client.dio.patch(
      '/sites/$siteId/materials/$entryId',
      data: payload,
    );
    final raw = _unwrapDeepMap(r.data);
    if (raw['id'] != null) {
      return {'success': true, 'data': _normalizeInventoryEntry(raw, siteId)};
    }
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> markInventoryEntryReceived(
    String siteId,
    String entryId,
  ) async {
    final r = await _client.dio.patch(
      '/materials/transactions/$entryId/status',
      data: {'requestStatus': 'fulfilled', 'fulfillmentType': 'purchase'},
    );
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> bulkSetBillsPaid({
    required List<String> entryIds,
    required bool paid,
  }) async {
    final r = await _client.dio.patch(
      '/materials/bills/bulk-pay',
      data: {'entryIds': entryIds, 'paid': paid},
    );
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> deleteInventoryEntry(
    String siteId,
    String entryId,
  ) async {
    final r = await _client.dio.delete('/sites/$siteId/materials/$entryId');
    return _unwrapMap(r.data);
  }

  Future<List<Map<String, dynamic>>> getMaterialRequests(String siteId) async {
    final r = await _client.dio.get(
      '/accounts/inventory/requests',
      queryParameters: {'siteId': siteId},
    );
    return _unwrapList(r.data).map((reqItem) {
      final mat = reqItem['material'] is Map
          ? Map<String, dynamic>.from(reqItem['material'] as Map)
          : <String, dynamic>{};
      final user = reqItem['createdBy'] is Map
          ? Map<String, dynamic>.from(reqItem['createdBy'] as Map)
          : <String, dynamic>{};
      final dateStr =
          (reqItem['date'] ?? reqItem['createdAt'] ?? AppFormatters.todayIso())
              .toString();
      return {
        ...reqItem,
        'item':
            (reqItem['item'] ??
                    mat['name'] ??
                    reqItem['materialName'] ??
                    'Material')
                .toString(),
        'qty': ((reqItem['quantity'] ?? reqItem['qty'] ?? 0) as num).round(),
        'unit': (reqItem['unit'] ?? mat['unit'] ?? 'units').toString(),
        'requestedBy':
            (reqItem['requestedBy'] ??
                    user['fullName'] ??
                    user['name'] ??
                    'Site Engineer')
                .toString(),
        'date': dateStr.length >= 10 ? dateStr.substring(0, 10) : dateStr,
        'status': (reqItem['requestStatus'] ?? reqItem['status'] ?? 'pending')
            .toString(),
        'urgency': (reqItem['urgency'] ?? 'Normal').toString(),
      };
    }).toList();
  }

  Future<Map<String, dynamic>> createMaterialRequest(
    String siteId,
    Map<String, dynamic> body,
  ) async {
    var materialId = body['materialId']?.toString();
    materialId ??= await _resolveMaterialId(body['item']?.toString());
    if (materialId == null || materialId.isEmpty) {
      return {'success': false, 'message': 'Material not found in catalog'};
    }
    final r = await _client.dio.post(
      '/sites/$siteId/materials',
      data: {
        'materialId': materialId,
        'type': 'request',
        'date': body['date'] ?? AppFormatters.todayIso(),
        'quantity': ((body['qty'] ?? body['quantity'] ?? 1) as num).toDouble(),
        if ((body['remarks'] ?? body['note'] ?? '')
            .toString()
            .trim()
            .isNotEmpty)
          'remarks': (body['remarks'] ?? body['note']).toString().trim(),
      },
    );
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateMaterialRequestStatus(
    String siteId,
    String requestId,
    String status,
  ) async {
    final mapped = switch (status.toLowerCase()) {
      'fulfilled' || 'received' => 'fulfilled',
      'rejected' || 'declined' => 'rejected',
      _ => 'approved',
    };
    final r = await _client.dio.patch(
      '/materials/transactions/$requestId/status',
      data: {'requestStatus': mapped},
    );
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> deleteMaterialRequest(
    String siteId,
    String requestId,
  ) async {
    return updateMaterialRequestStatus(siteId, requestId, 'rejected');
  }

  // ===================== FLEET MACHINES & LOGS CRUD =====================

  Future<List<Map<String, dynamic>>> getFleetMachines({String? siteId}) async {
    final r = (siteId != null && siteId.isNotEmpty)
        ? await _client.dio.get('/sites/$siteId/fleet')
        : await _client.dio.get('/accounts/fleet');
    return _unwrapList(r.data).map(_normalizeFleetMachine).toList();
  }

  Future<Map<String, dynamic>> createFleetMachine(
    Map<String, dynamic> body,
  ) async {
    final siteId = (body['siteId'] ?? '').toString().trim();
    if (siteId.isEmpty) {
      return {
        'success': false,
        'message': 'siteId is required to add fleet asset',
      };
    }
    final typeVal =
        (body['type'] ?? body['assetType'] ?? body['registrationNumber'] ?? '')
            .toString()
            .trim();
    final payload = <String, dynamic>{
      'name': (body['name'] ?? '').toString().trim(),
      'category': _mapFleetCategoryToBackend(body['category'], body['type']),
      if (typeVal.isNotEmpty) 'assetType': typeVal,
      if (typeVal.isNotEmpty) 'registrationNumber': typeVal,
      if (body['startMeter'] != null)
        'startMeter': (body['startMeter'] as num).toDouble(),
      if ((body['driverName'] ?? body['operatorName'] ?? '')
          .toString()
          .trim()
          .isNotEmpty)
        'operatorName': (body['driverName'] ?? body['operatorName'])
            .toString()
            .trim(),
      if ((body['driverPhone'] ?? body['operatorPhone'] ?? '')
          .toString()
          .trim()
          .isNotEmpty)
        'operatorPhone': (body['driverPhone'] ?? body['operatorPhone'])
            .toString()
            .trim(),
      'status': 'active',
    };
    final r = await _client.dio.post('/sites/$siteId/fleet', data: payload);
    final raw = _unwrapDeepMap(r.data);
    if (raw['id'] != null) {
      return {'success': true, 'data': _normalizeFleetMachine(raw)};
    }
    final map = _unwrapMap(r.data);
    return map['data'] is Map
        ? {
            ...map,
            'data': _normalizeFleetMachine(
              Map<String, dynamic>.from(map['data'] as Map),
            ),
          }
        : _normalizeFleetMachine(map);
  }

  Future<Map<String, dynamic>> updateFleetMachine(
    String machineId,
    Map<String, dynamic> body,
  ) async {
    final payload = <String, dynamic>{
      if (body['name'] != null) 'name': body['name'].toString().trim(),
      if (body['category'] != null)
        'category': _mapFleetCategoryToBackend(body['category'], body['type']),
      if (body['type'] != null || body['assetType'] != null) ...{
        'assetType': (body['type'] ?? body['assetType']).toString().trim(),
        'registrationNumber': (body['type'] ?? body['assetType'])
            .toString()
            .trim(),
      },
      if (body['startMeter'] != null)
        'startMeter': (body['startMeter'] as num).toDouble(),
      if (body['driverName'] != null || body['operatorName'] != null)
        'operatorName': (body['driverName'] ?? body['operatorName'])
            .toString()
            .trim(),
      if (body['driverPhone'] != null || body['operatorPhone'] != null)
        'operatorPhone': (body['driverPhone'] ?? body['operatorPhone'])
            .toString()
            .trim(),
      if (body['status'] != null)
        'status': _mapFleetStatusToBackend(body['status'].toString()),
    };
    final r = await _client.dio.patch('/fleet/$machineId', data: payload);
    final raw = _unwrapDeepMap(r.data);
    if (raw['id'] != null) {
      return {'success': true, 'data': _normalizeFleetMachine(raw)};
    }
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateMachineStatus(
    String machineId,
    String status,
  ) async {
    return updateFleetMachine(machineId, {'status': status});
  }

  Future<Map<String, dynamic>> deleteFleetMachine(String machineId) async {
    final r = await _client.dio.delete('/fleet/$machineId');
    return _unwrapMap(r.data);
  }

  Future<List<Map<String, dynamic>>> getFleetLogs(String siteId) async {
    final assets = await getFleetMachines(siteId: siteId);
    final allLogs = <Map<String, dynamic>>[];
    await Future.wait(
      assets.map((asset) async {
        final fid = asset['id'].toString();
        try {
          final r = await _client.dio.get('/fleet/$fid/logs');
          for (final row in _unwrapList(r.data)) {
            allLogs.add(_normalizeFleetLog(row, fid));
          }
        } catch (_) {}
      }),
    );
    allLogs.sort(
      (a, b) =>
          (b['date'] ?? '').toString().compareTo((a['date'] ?? '').toString()),
    );
    return allLogs;
  }

  Future<Map<String, dynamic>> createFleetLog(
    String siteId,
    Map<String, dynamic> body,
  ) async {
    final machineId = (body['machineId'] ?? '').toString().trim();
    if (machineId.isEmpty) {
      return {'success': false, 'message': 'machineId is required'};
    }
    final kind = (body['kind'] ?? 'runtime').toString().toLowerCase();
    final logType = switch (kind) {
      'fuel' => 'fuel',
      'service' || 'repair' || 'issue' || 'parts' => 'maintenance',
      _ => 'usage',
    };
    final payload = <String, dynamic>{
      'date': body['date'] ?? AppFormatters.todayIso(),
      'logType': logType,
      'kind': kind,
      if ((body['title'] ?? '').toString().trim().isNotEmpty)
        'title': body['title'].toString().trim(),
      if ((body['detail'] ?? '').toString().trim().isNotEmpty)
        'detail': body['detail'].toString().trim(),
      if (body['hours'] != null || body['hoursWorked'] != null)
        'hoursWorked': ((body['hoursWorked'] ?? body['hours']) as num)
            .toDouble(),
      if (body['litres'] != null || body['fuelLiters'] != null)
        'fuelLiters': ((body['fuelLiters'] ?? body['litres']) as num)
            .toDouble(),
      if (body['amount'] != null || body['costAmount'] != null)
        'costAmount': ((body['costAmount'] ?? body['amount']) as num)
            .toDouble(),
      if ((body['vendor'] ?? '').toString().trim().isNotEmpty)
        'vendor': body['vendor'].toString().trim(),
      if ((body['nextDue'] ?? '').toString().trim().isNotEmpty)
        'nextDue': body['nextDue'].toString().trim(),
      if (body['repairStatus'] != null)
        'repairStatus': body['repairStatus'].toString(),
      if (body['urgent'] != null) 'urgent': body['urgent'] == true,
      if ((body['title'] ?? body['detail'] ?? '').toString().trim().isNotEmpty)
        'notes': (body['title'] ?? body['detail']).toString().trim(),
    };
    final r = await _client.dio.post('/fleet/$machineId/logs', data: payload);
    final raw = _unwrapDeepMap(r.data);
    if (raw['id'] != null) {
      return {'success': true, 'data': _normalizeFleetLog(raw, machineId)};
    }
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateFleetLog(
    String logId,
    Map<String, dynamic> body,
  ) async {
    final payload = <String, dynamic>{
      if (body['date'] != null) 'date': body['date'],
      if (body['kind'] != null) 'kind': body['kind'].toString(),
      if (body['title'] != null) 'title': body['title'].toString(),
      if (body['detail'] != null) 'detail': body['detail'].toString(),
      if (body['hours'] != null || body['hoursWorked'] != null)
        'hoursWorked': ((body['hoursWorked'] ?? body['hours']) as num)
            .toDouble(),
      if (body['litres'] != null || body['fuelLiters'] != null)
        'fuelLiters': ((body['fuelLiters'] ?? body['litres']) as num)
            .toDouble(),
      if (body['amount'] != null || body['costAmount'] != null)
        'costAmount': ((body['costAmount'] ?? body['amount']) as num)
            .toDouble(),
      if (body['vendor'] != null) 'vendor': body['vendor'].toString(),
      if (body.containsKey('nextDue')) 'nextDue': body['nextDue'],
      if (body['repairStatus'] != null) 'repairStatus': body['repairStatus'],
      if (body['urgent'] != null) 'urgent': body['urgent'] == true,
      if (body['review'] != null) 'review': body['review'],
      if (body.containsKey('accountantNote'))
        'accountantNote': body['accountantNote'],
    };
    final r = await _client.dio.patch('/fleet/logs/$logId', data: payload);
    final raw = _unwrapDeepMap(r.data);
    if (raw['id'] != null) {
      return {
        'success': true,
        'data': _normalizeFleetLog(raw, (raw['fleetId'] ?? '').toString()),
      };
    }
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> deleteFleetLog(
    String siteId,
    String logId,
  ) async {
    final r = await _client.dio.delete('/fleet/logs/$logId');
    return _unwrapMap(r.data);
  }

  // ===================== CASHBOOK =====================

  Future<List<Map<String, dynamic>>> getCashEntries({String? siteId}) async {
    final targetIds = <String>[];
    if (siteId != null && siteId.isNotEmpty && siteId != 'all') {
      targetIds.add(siteId);
    } else {
      final sites = await getSites();
      for (final s in sites) {
        final sid = (s['id'] ?? '').toString();
        if (sid.isNotEmpty) targetIds.add(sid);
      }
    }

    final entries = <Map<String, dynamic>>[];
    await Future.wait(
      targetIds.map((sid) async {
        try {
          final r = await _client.dio.get('/sites/$sid/cashbook');
          for (final row in _unwrapList(r.data)) {
            entries.add(
              _normalizeCashEntry({...row, 'siteId': row['siteId'] ?? sid}),
            );
          }
        } catch (_) {}
      }),
    );
    entries.sort(
      (a, b) =>
          (b['date'] ?? '').toString().compareTo((a['date'] ?? '').toString()),
    );
    return entries;
  }

  Future<Map<String, dynamic>> createCashEntry(
    Map<String, dynamic> body,
  ) async {
    var siteId = (body['siteId'] ?? '').toString().trim();
    if (siteId.isEmpty || siteId == 'all') {
      final sites = await getSites();
      if (sites.isEmpty) {
        return {
          'success': false,
          'message': 'Create a site before adding cash entries',
        };
      }
      siteId = sites.first['id'].toString();
    }
    final kind = (body['kind'] ?? 'expense').toString().toLowerCase();
    final entryType = kind == 'income' || kind == 'credit'
        ? 'credit'
        : kind == 'transfer'
        ? 'transfer'
        : 'debit';
    final payload = <String, dynamic>{
      'entryType': entryType,
      'date': body['date'] ?? AppFormatters.todayIso(),
      'amount': (body['amount'] as num?)?.toDouble() ?? 1,
      'category': _mapCashCategoryToBackend(body['category']),
      'paymentMode': _mapCashPaymentModeToBackend(
        body['method'] ?? body['paymentMode'],
      ),
      if ((body['partyId'] ?? '').toString().trim().isNotEmpty)
        'partyId': body['partyId'].toString().trim(),
      if ((body['partyName'] ?? '').toString().trim().isNotEmpty)
        'partyName': body['partyName'].toString().trim(),
      if ((body['note'] ?? body['description'] ?? '')
          .toString()
          .trim()
          .isNotEmpty)
        'description': (body['note'] ?? body['description']).toString().trim(),
    };
    final r = await _client.dio.post('/sites/$siteId/cashbook', data: payload);
    final raw = _unwrapDeepMap(r.data);
    if (raw['id'] != null) {
      return {'success': true, 'data': _normalizeCashEntry(raw)};
    }
    final map = _unwrapMap(r.data);
    return map['data'] is Map
        ? {
            ...map,
            'data': _normalizeCashEntry(
              Map<String, dynamic>.from(map['data'] as Map),
            ),
          }
        : _normalizeCashEntry(map);
  }

  Future<Map<String, dynamic>> updateCashEntry(
    String id,
    Map<String, dynamic> body,
  ) async {
    final payload = <String, dynamic>{
      if (body['kind'] != null)
        'entryType': body['kind'] == 'income' || body['kind'] == 'credit'
            ? 'credit'
            : body['kind'] == 'transfer'
            ? 'transfer'
            : 'debit',
      if (body['date'] != null) 'date': body['date'],
      if (body['amount'] != null) 'amount': (body['amount'] as num).toDouble(),
      if (body['category'] != null)
        'category': _mapCashCategoryToBackend(body['category']),
      if (body['method'] != null || body['paymentMode'] != null)
        'paymentMode': _mapCashPaymentModeToBackend(
          body['method'] ?? body['paymentMode'],
        ),
      if (body.containsKey('partyId')) 'partyId': body['partyId'],
      if (body.containsKey('partyName')) 'partyName': body['partyName'],
      if (body['note'] != null || body['description'] != null)
        'description': body['note'] ?? body['description'],
      if (body['review'] != null) 'review': body['review'],
      if (body.containsKey('accountantNote'))
        'accountantNote': body['accountantNote'],
    };
    final r = await _client.dio.patch('/cashbook/$id', data: payload);
    final raw = _unwrapDeepMap(r.data);
    if (raw['id'] != null) {
      return {'success': true, 'data': _normalizeCashEntry(raw)};
    }
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> deleteCashEntry(String id) async {
    final r = await _client.dio.delete('/cashbook/$id');
    return _unwrapMap(r.data);
  }

  Future<List<Map<String, dynamic>>> getCashEdits() async {
    final r = await _client.dio.get('/cashbook/edits');
    return _unwrapList(r.data);
  }

  Map<String, dynamic> _normalizeParty(Map<String, dynamic> p) {
    final op = p['opening'];
    return {
      ...p,
      'opening': op is num
          ? op.round()
          : (double.tryParse((op ?? '0').toString()) ?? 0).round(),
      'type': (p['type'] ?? 'other').toString(),
    };
  }

  Future<List<Map<String, dynamic>>> getParties() async {
    final r = await _client.dio.get('/cashbook/parties');
    return _unwrapList(r.data).map(_normalizeParty).toList();
  }

  Future<Map<String, dynamic>> createParty(Map<String, dynamic> body) async {
    final rawOpening = body['opening'];
    final openingVal = rawOpening is num
        ? rawOpening.toDouble()
        : double.tryParse((rawOpening ?? '').toString());
    final payload = <String, dynamic>{
      'name': (body['name'] ?? '').toString().trim(),
      'type': (body['type'] ?? 'other').toString(),
      if (openingVal != null) 'opening': openingVal,
      if ((body['phone'] ?? '').toString().trim().isNotEmpty)
        'phone': body['phone'].toString().trim(),
      if ((body['siteId'] ?? '').toString().trim().isNotEmpty)
        'siteId': body['siteId'].toString().trim(),
    };
    final r = await _client.dio.post('/cashbook/parties', data: payload);
    final raw = _unwrapDeepMap(r.data);
    if (raw['id'] != null) {
      return {'success': true, 'data': _normalizeParty(raw)};
    }
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateParty(
    String id,
    Map<String, dynamic> body,
  ) async {
    final r = await _client.dio.patch('/cashbook/parties/$id', data: body);
    final raw = _unwrapDeepMap(r.data);
    if (raw['id'] != null) {
      return {'success': true, 'data': _normalizeParty(raw)};
    }
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> deleteParty(String id) async {
    final r = await _client.dio.delete('/cashbook/parties/$id');
    return _unwrapMap(r.data);
  }

  Future<List<String>> getClosedMonths() async {
    final r = await _client.dio.get('/cashbook/closed-months');
    final map = _unwrapDeepMap(r.data);
    final rawMonths = map['months'];
    if (rawMonths is List) {
      return rawMonths.map((e) => e.toString()).toList();
    }
    return [];
  }

  Future<Map<String, dynamic>> toggleCloseMonth(String month) async {
    final r = await _client.dio.post(
      '/cashbook/closed-months/toggle',
      data: {'month': month},
    );
    return _unwrapMap(r.data);
  }

  // ===================== SITE DOCUMENTS CRUD =====================

  Future<List<Map<String, dynamic>>> getSiteDocuments(String siteId) async {
    final r = await _client.dio.get(
      '/documents',
      queryParameters: {'entityType': 'project_doc', 'entityId': siteId},
    );
    return _unwrapList(r.data).map((d) {
      final created = (d['createdAt'] ?? AppFormatters.todayIso()).toString();
      return {
        ...d,
        'name': (d['title'] ?? d['originalName'] ?? d['filename'] ?? 'Document')
            .toString(),
        'category': (d['category'] ?? 'Drawings').toString(),
        'meta': (d['meta'] ?? d['mimeType'] ?? d['url'] ?? '').toString(),
        'date': created.length >= 10 ? created.substring(0, 10) : created,
      };
    }).toList();
  }

  Future<Map<String, dynamic>> createSiteDocument(
    String siteId,
    Map<String, dynamic> body,
  ) async {
    final r = await _client.dio.post(
      '/documents/presign',
      data: {
        'entityType': 'project_doc',
        'entityId': siteId,
        'filename': (body['name'] ?? 'document.pdf').toString(),
        'mimeType': 'application/pdf',
      },
    );
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateSiteDocument(
    String siteId,
    String docId,
    Map<String, dynamic> body,
  ) async {
    return {
      'success': false,
      'message': 'Document metadata update not exposed',
    };
  }

  Future<Map<String, dynamic>> deleteSiteDocument(
    String siteId,
    String docId,
  ) async {
    final r = await _client.dio.delete('/documents/$docId');
    return _unwrapMap(r.data);
  }

  // ===================== SUPERVISORS / SITE ENGINEERS & EOD REPORTS =====================

  Future<List<Map<String, dynamic>>> getSupervisorsOverview() async {
    final teamFuture = _client.dio
        .get('/company/team')
        .catchError((_) => throw Exception('skip'));
    final sites = await getSites();

    final supervisors = <Map<String, dynamic>>[];
    final byId = <String, Map<String, dynamic>>{};

    for (final s in sites) {
      final siteId = (s['id'] ?? '').toString();
      final siteName = (s['name'] ?? 'Site').toString();
      final assignments = s['engineerAssignments'];
      if (assignments is List) {
        for (final a in assignments) {
          if (a is! Map) continue;
          final user = a['user'] is Map
              ? Map<String, dynamic>.from(a['user'] as Map)
              : <String, dynamic>{};
          final uid = (a['userId'] ?? user['id'] ?? a['id'] ?? '').toString();
          if (uid.isEmpty || byId.containsKey(uid)) continue;
          final sup = <String, dynamic>{
            'id': uid,
            'name':
                (user['fullName'] ??
                        user['name'] ??
                        s['manager'] ??
                        'Supervisor')
                    .toString(),
            'role': 'Site Engineer / Supervisor',
            'siteId': siteId,
            'site': siteName,
            'phone': (user['phone'] ?? '').toString(),
            'email': (user['email'] ?? '').toString(),
            'experience': 'On Site',
            'avatar': 'assets/manager/supervisor.png',
            'status': a['isActive'] == false ? 'inactive' : 'active',
            'activeSiteWorkforce':
                (s['todayWorkersCount'] as num?)?.toInt() ?? 0,
            'attendance': <String, dynamic>{
              'date': AppFormatters.todayIso(),
              'checkIn': '—',
              'checkOut': '—',
              'status': a['isActive'] == false ? 'Inactive' : 'On Duty',
              'otHours': 0,
              'location': (s['location'] ?? 'Site').toString(),
              'workersPresent': (s['todayWorkersCount'] as num?)?.toInt() ?? 0,
            },
            'salary': <String, dynamic>{
              'cycle': AppFormatters.monthLongYear(
                AppFormatters.currentMonthIso(),
              ),
              'workingDays': 26,
              'daysPresent': 0,
              'halfDays': 0,
              'daysAbsent': 0,
              'otHours': 0,
              'baseEarned': 0,
              'otEarned': 0,
              'advances': 0,
              'deductions': 0,
              'netPayable': 0,
              'status': 'Active',
              'paymentMode': 'Bank Transfer',
            },
            'eodReports': <Map<String, dynamic>>[],
            'eodReport': <String, dynamic>{
              'reportId': '—',
              'date': AppFormatters.todayIso(),
              'site': siteName,
              'weather': '—',
              'tasks': <String>[],
              'manpower': <String, dynamic>{
                'total': (s['todayWorkersCount'] as num?)?.toInt() ?? 0,
              },
              'materials': <Map<String, dynamic>>[],
              'equipment': <Map<String, dynamic>>[],
              'safety': 'No report submitted for today yet.',
              'blockers': 'None',
              'status': 'Pending',
            },
          };
          byId[uid] = sup;
          supervisors.add(sup);
        }
      }

      // Load site daily reports & attendance
      if (siteId.isEmpty) continue;
      try {
        final repRes = await _client.dio.get('/sites/$siteId/daily-reports');
        final reports = _unwrapList(repRes.data);
        if (reports.isNotEmpty) {
          final latest = reports.first;
          final matched = supervisors
              .where((m) => m['siteId'] == siteId)
              .toList();
          if (matched.isNotEmpty) {
            matched.first['eodReport'] = {
              'reportId': (latest['id'] ?? '').toString(),
              'date': (latest['date'] ?? AppFormatters.todayIso()).toString(),
              'site': siteName,
              'weather': (latest['weather'] ?? '—').toString(),
              'tasks': latest['workSummary'] != null
                  ? [latest['workSummary'].toString()]
                  : (latest['tasks'] is List ? latest['tasks'] : <String>[]),
              'manpower': {
                'total':
                    (latest['totalWorkers'] ?? s['todayWorkersCount'] ?? 0),
              },
              'materials': <Map<String, dynamic>>[],
              'equipment': <Map<String, dynamic>>[],
              'safety': (latest['safetyNotes'] ?? 'No incidents logged.')
                  .toString(),
              'blockers': (latest['delaysOrIssues'] ?? 'None').toString(),
              'status': (latest['status'] ?? 'submitted').toString(),
            };
            matched.first['eodReports'] = reports;
          }
        }
      } catch (_) {}

      try {
        final attMap = await getSiteAttendance(siteId);
        final todayAtt = attMap[AppFormatters.todayIso()] ?? {};
        for (final m in supervisors.where((sup) => sup['siteId'] == siteId)) {
          final rec = todayAtt[m['id']];
          if (rec != null) {
            (m['attendance'] as Map<String, dynamic>)['status'] =
                rec['status'] == 'absent' ? 'On Leave' : 'Present';
            (m['attendance'] as Map<String, dynamic>)['otHours'] =
                rec['otHours'] ?? 0;
          }
        }
      } catch (_) {}
    }

    try {
      final teamRes = await teamFuture;
      final members = _unwrapList(teamRes.data);
      for (final member in members) {
        final uid = (member['userId'] ?? member['id'] ?? '').toString();
        if (uid.isEmpty || byId.containsKey(uid)) continue;
        final user = member['user'] is Map
            ? Map<String, dynamic>.from(member['user'] as Map)
            : <String, dynamic>{};
        supervisors.add({
          'id': uid,
          'name':
              (member['name'] ??
                      user['fullName'] ??
                      member['email'] ??
                      'Team Member')
                  .toString(),
          'role': (member['role'] ?? 'Site Supervisor').toString(),
          'siteId': '',
          'site': 'All Company Sites',
          'phone': (member['phone'] ?? user['phone'] ?? '').toString(),
          'email': (member['email'] ?? user['email'] ?? '').toString(),
          'experience': 'Team',
          'avatar': 'assets/manager/supervisor.png',
          'status': (member['status'] ?? 'active').toString(),
          'activeSiteWorkforce': 0,
          'attendance': {
            'date': AppFormatters.todayIso(),
            'checkIn': '—',
            'checkOut': '—',
            'status': 'On Duty',
            'otHours': 0,
            'location': 'Company Workspace',
            'workersPresent': 0,
          },
          'salary': {
            'cycle': AppFormatters.monthLongYear(
              AppFormatters.currentMonthIso(),
            ),
            'workingDays': 26,
            'daysPresent': 0,
            'halfDays': 0,
            'daysAbsent': 0,
            'otHours': 0,
            'baseEarned': 0,
            'otEarned': 0,
            'advances': 0,
            'deductions': 0,
            'netPayable': 0,
            'status': 'Active',
            'paymentMode': 'Bank Transfer',
          },
          'eodReport': {
            'reportId': '—',
            'date': AppFormatters.todayIso(),
            'site': 'Company Workspace',
            'weather': '—',
            'tasks': <String>[],
            'manpower': {'total': 0},
            'materials': <Map<String, dynamic>>[],
            'equipment': <Map<String, dynamic>>[],
            'safety': 'No report submitted.',
            'blockers': 'None',
            'status': 'Pending',
          },
        });
      }
    } catch (_) {}

    return supervisors;
  }

  Future<Map<String, dynamic>> reviewDailyReport(
    String reportId,
    String status, {
    String? remarks,
  }) async {
    final mapped = status.toLowerCase() == 'submitted'
        ? 'submitted'
        : 'reviewed';
    final r = await _client.dio.patch(
      '/reports/$reportId/status',
      data: {
        'status': mapped,
        if (remarks != null && remarks.trim().isNotEmpty)
          'remarks': remarks.trim(),
      },
    );
    return _unwrapMap(r.data);
  }

  // ===================== SETTINGS & ACCOUNT CRUD =====================

  Future<Map<String, dynamic>> getUserSettingsProfile() async {
    final settingsFuture = _client.dio.get('/settings');
    final profileFuture = _client.dio.get('/users/profile');
    final teamFuture = _client.dio
        .get('/company/team')
        .catchError((_) => throw Exception('skip'));

    final settingsRes = await settingsFuture;
    final profileRes = await profileFuture;

    final rawProfile = _unwrapMap(profileRes.data);
    final normalizedProfile = <String, dynamic>{
      ...rawProfile,
      'name': (rawProfile['fullName'] ?? rawProfile['name'] ?? '').toString(),
      'phone': (rawProfile['phone'] ?? '').toString(),
      'email': (rawProfile['email'] ?? '').toString(),
      'role': (rawProfile['role'] ?? 'company').toString(),
    };

    final rawSettings = _unwrapMap(settingsRes.data);
    final normalizedSettings = rawSettings['data'] is Map
        ? Map<String, dynamic>.from(rawSettings['data'] as Map)
        : rawSettings;

    final teamMap = <String, List<Map<String, dynamic>>>{};
    try {
      final teamRes = await teamFuture;
      final members = _unwrapList(teamRes.data);
      if (members.isNotEmpty) {
        teamMap['company'] = members;
      }
    } catch (_) {}

    return {
      'success': true,
      'profile': normalizedProfile,
      'settings': normalizedSettings,
      'team': teamMap,
    };
  }

  Future<Map<String, dynamic>> updateUserProfile(
    Map<String, dynamic> body,
  ) async {
    final payload = <String, dynamic>{
      if ((body['fullName'] ?? body['name'] ?? '').toString().trim().isNotEmpty)
        'fullName': (body['fullName'] ?? body['name']).toString().trim(),
      if ((body['phone'] ?? '').toString().trim().isNotEmpty)
        'phone': body['phone'].toString().trim(),
      if ((body['avatarUrl'] ?? '').toString().trim().isNotEmpty)
        'avatarUrl': body['avatarUrl'].toString().trim(),
    };
    final r = await _client.dio.patch('/users/profile', data: payload);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateAppSettings(
    Map<String, dynamic> body,
  ) async {
    final r = await _client.dio.patch('/settings', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final r = await _client.dio.post(
      '/auth/forgot-password',
      data: {
        'method': 'email',
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      },
    );
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> deleteAccount() async {
    final r = await _client.dio.post('/auth/logout', data: {});
    await ApiClient.clearSession();
    return _unwrapMap(r.data);
  }
}
