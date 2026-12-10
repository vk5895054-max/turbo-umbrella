import 'package:intl/intl.dart';
import '../../core/api/api_client.dart';
import '../dummy/dummy_api_store.dart';

class HiringRepository {
  HiringRepository({ApiClient? client}) : _client = client ?? ApiClient.instance;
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

  // ===================== PROFILE CRUD =====================

  Map<String, dynamic> getProfile() => _store.profile;

  // ===================== COMPANY PROFILES CRUD =====================

  List<Map<String, dynamic>> getCompanyProfiles() =>
      _store.companyProfiles.map((e) => Map<String, dynamic>.from(e)).toList();

  // ===================== JOBS CRUD =====================

  Future<List<Map<String, dynamic>>> getJobs({String? status}) async {
    if (_dummy) {
      var list = _store.jobs.map((e) => Map<String, dynamic>.from(e)).toList();
      if (status != null && status.isNotEmpty && status != 'all') {
        list = list.where((j) => j['status'] == status).toList();
      }
      return list;
    }
    final r = await _client.dio.get('/jobs', queryParameters: {
      if (status != null && status.isNotEmpty && status != 'all') 'status': status,
    });
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> createJob(Map<String, dynamic> body) async {
    if (_dummy) {
      final created = <String, dynamic>{
        'id': _store.nextId('job'),
        'title': body['title'] ?? '',
        'location': body['location'] ?? '',
        'salary': body['salary'] ?? '',
        'type': body['type'] ?? 'Full-time',
        'category': body['category'] ?? 'Engineers',
        'experience': body['experience'] ?? '',
        'description': body['description'] ?? '',
        'postedDate': 'Just now',
        'status': 'active',
      };
      _store.jobs.insert(0, created);
      _store.jobApplicants[created['id'].toString()] = [];
      return {'success': true, 'message': 'Job posted', 'data': created};
    }
    final r = await _client.dio.post('/jobs', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateJob(String id, Map<String, dynamic> body) async {
    if (_dummy) {
      final idx = _store.jobs.indexWhere((j) => j['id'].toString() == id);
      final updated = <String, dynamic>{
        if (idx != -1) ..._store.jobs[idx],
        ...body,
        'id': id,
      };
      if (idx != -1) _store.jobs[idx] = updated;
      return {'success': true, 'message': 'Job updated', 'data': updated};
    }
    final r = await _client.dio.patch('/jobs/$id', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> deleteJob(String id) async {
    if (_dummy) {
      _store.jobs.removeWhere((j) => j['id'].toString() == id);
      _store.jobApplicants.remove(id);
      return {'success': true, 'message': 'Job deleted', 'id': id};
    }
    final r = await _client.dio.delete('/jobs/$id');
    return _unwrapMap(r.data);
  }

  // ===================== JOB APPLICANTS CRUD =====================

  Future<List<Map<String, dynamic>>> getJobApplicants(String jobId) async {
    if (_dummy) {
      return (_store.jobApplicants[jobId] ?? [])
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    final r = await _client.dio.get('/jobs/$jobId/applicants');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> createJobApplicant(
    String jobId,
    Map<String, dynamic> body,
  ) async {
    if (_dummy) {
      final created = <String, dynamic>{
        'id': _store.nextId('app'),
        'jobId': jobId,
        'name': body['name'] ?? '',
        'email': body['email'] ?? '',
        'phone': body['phone'] ?? '',
        'location': body['location'] ?? '',
        'experience': body['experience'] ?? '',
        'currentCompany': body['currentCompany'] ?? '',
        'appliedDate': 'Just now',
        'status': body['status'] ?? 'applied',
      };
      _store.jobApplicants.putIfAbsent(jobId, () => []).insert(0, created);
      return {'success': true, 'message': 'Applicant added', 'data': created};
    }
    final r = await _client.dio.post('/jobs/$jobId/applicants', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateJobApplicantStatus({
    required String jobId,
    required String applicantId,
    required String status,
  }) async {
    if (_dummy) {
      final list = _store.jobApplicants[jobId] ?? [];
      final idx = list.indexWhere((a) => a['id'].toString() == applicantId);
      if (idx != -1) list[idx]['status'] = status;
      return {
        'success': true,
        'message': 'Applicant marked $status',
        'data': idx != -1 ? Map<String, dynamic>.from(list[idx]) : {'id': applicantId, 'status': status},
      };
    }
    final r = await _client.dio.patch(
      '/jobs/$jobId/applicants/$applicantId/status',
      data: {'status': status},
    );
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> deleteJobApplicant(String jobId, String applicantId) async {
    if (_dummy) {
      _store.jobApplicants[jobId]?.removeWhere((a) => a['id'].toString() == applicantId);
      return {'success': true, 'message': 'Applicant removed', 'id': applicantId};
    }
    final r = await _client.dio.delete('/jobs/$jobId/applicants/$applicantId');
    return _unwrapMap(r.data);
  }

  // ===================== WORK POSTS / SUBCONTRACT CRUD =====================

  Future<List<Map<String, dynamic>>> getWorkPosts() async {
    if (_dummy) {
      return _store.workPosts.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    final r = await _client.dio.get('/work-posts');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> createWorkPost(Map<String, dynamic> body) async {
    if (_dummy) {
      final created = <String, dynamic>{
        'id': _store.nextId('work'),
        'title': body['title'] ?? '',
        'trade': body['trade'] ?? 'Brickwork',
        'location': body['location'] ?? '',
        'scope': body['scope'] ?? '',
        'budget': (body['budget'] as num?)?.toInt() ?? 0,
        'duration': body['duration'] ?? '',
        'postedAt': 'Just now',
        'active': true,
      };
      _store.workPosts.insert(0, created);
      return {'success': true, 'message': 'Subcontract work posted', 'data': created};
    }
    final r = await _client.dio.post('/work-posts', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateWorkPost(String id, Map<String, dynamic> body) async {
    if (_dummy) {
      final idx = _store.workPosts.indexWhere((w) => w['id'].toString() == id);
      final updated = <String, dynamic>{
        if (idx != -1) ..._store.workPosts[idx],
        ...body,
        'id': id,
      };
      if (idx != -1) _store.workPosts[idx] = updated;
      return {'success': true, 'message': 'Subcontract work updated', 'data': updated};
    }
    final r = await _client.dio.patch('/work-posts/$id', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> deleteWorkPost(String id) async {
    if (_dummy) {
      _store.workPosts.removeWhere((w) => w['id'].toString() == id);
      _store.workApplications.removeWhere((a) => a['postId'].toString() == id);
      return {'success': true, 'message': 'Subcontract work deleted', 'id': id};
    }
    final r = await _client.dio.delete('/work-posts/$id');
    return _unwrapMap(r.data);
  }

  // ===================== WORK APPLICATIONS CRUD =====================

  Future<List<Map<String, dynamic>>> getWorkApplications({String? postId}) async {
    if (_dummy) {
      var list = _store.workApplications.map((e) => Map<String, dynamic>.from(e)).toList();
      if (postId != null && postId.isNotEmpty) {
        list = list.where((a) => a['postId'].toString() == postId).toList();
      }
      return list;
    }
    final r = await _client.dio.get(
      postId != null ? '/work-posts/$postId/applications' : '/work-applications',
    );
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> updateWorkApplicationStatus({
    required String applicationId,
    required String status,
  }) async {
    if (_dummy) {
      final idx = _store.workApplications.indexWhere((a) => a['id'].toString() == applicationId);
      if (idx != -1) _store.workApplications[idx]['status'] = status;
      return {
        'success': true,
        'message': 'Application updated to $status',
        'data': idx != -1
            ? Map<String, dynamic>.from(_store.workApplications[idx])
            : {'id': applicationId, 'status': status},
      };
    }
    final r = await _client.dio.patch(
      '/work-applications/$applicationId/status',
      data: {'status': status},
    );
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> deleteWorkApplication(String applicationId) async {
    if (_dummy) {
      _store.workApplications.removeWhere((a) => a['id'].toString() == applicationId);
      return {'success': true, 'message': 'Application removed', 'id': applicationId};
    }
    final r = await _client.dio.delete('/work-applications/$applicationId');
    return _unwrapMap(r.data);
  }

  // ===================== APPLICANT CHATS CRUD =====================

  Future<List<Map<String, dynamic>>> getApplicantChatMessages(
    String chatKey, {
    String? seedMessage,
  }) async {
    if (_dummy) {
      final list = _store.applicantChats.putIfAbsent(chatKey, () => []);
      if (list.isEmpty && seedMessage != null && seedMessage.isNotEmpty) {
        list.add({
          'id': _store.nextId('msg'),
          'from': 'them',
          'text': seedMessage,
          'time': DateFormat('h:mm a').format(DateTime.now()),
        });
      }
      return list.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    final r = await _client.dio.get('/applicant-chats/$chatKey/messages');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> sendApplicantChatMessage(
    String chatKey,
    String text,
  ) async {
    if (_dummy) {
      final msg = <String, dynamic>{
        'id': _store.nextId('msg'),
        'from': 'me',
        'text': text,
        'time': DateFormat('h:mm a').format(DateTime.now()),
      };
      _store.applicantChats.putIfAbsent(chatKey, () => []).add(msg);
      return {'success': true, 'message': 'Message sent', 'data': msg};
    }
    final r = await _client.dio.post(
      '/applicant-chats/$chatKey/messages',
      data: {'text': text},
    );
    return _unwrapMap(r.data);
  }

  // ===================== PROFILE UPDATE =====================

  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> body) async {
    if (_dummy) {
      _store.profile = {..._store.profile, ...body};
      return {
        'success': true,
        'message': 'Profile updated',
        'data': _store.profile,
      };
    }
    final r = await _client.dio.patch('/profile', data: body);
    return _unwrapMap(r.data);
  }

  // ===================== SITES CRUD =====================

  Future<List<Map<String, dynamic>>> getSites() async {
    if (_dummy) {
      return _store.sites.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    final r = await _client.dio.get('/sites');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> createSite(Map<String, dynamic> body) async {
    if (_dummy) {
      final created = <String, dynamic>{
        'id': _store.nextId('site'),
        'name': body['name'] ?? '',
        'projectId': body['projectId'] ?? '',
        'location': body['location'] ?? '',
        'status': body['status'] ?? 'active',
        'progress': body['progress'] ?? 0,
        'manager': body['manager'] ?? '',
        'startDate': body['startDate'] ?? '',
        'area': body['area'] ?? '',
        'floors': body['floors'] ?? 0,
        'type': body['type'] ?? 'Residential',
      };
      _store.sites.insert(0, created);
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
      return {'success': true, 'message': 'Site deleted', 'id': id};
    }
    final r = await _client.dio.delete('/sites/$id');
    return _unwrapMap(r.data);
  }

  // ===================== PROJECTS CRUD =====================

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
        'id': _store.nextId('project'),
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

  // ===================== WORKERS BY SITE CRUD =====================

  Future<List<Map<String, dynamic>>> getWorkersBySite(String siteId) async {
    if (_dummy) {
      return (_store.workersBySite[siteId] ?? [])
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    final r = await _client.dio.get('/sites/$siteId/workers');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> addWorkerToSite({
    required String siteId,
    required Map<String, dynamic> body,
  }) async {
    if (_dummy) {
      final workers = _store.workersBySite.putIfAbsent(siteId, () => []) as List<Map<String, dynamic>>;
      final created = <String, dynamic>{
        'id': _store.nextId('worker'),
        ...body,
      };
      workers.add(created);
      return {'success': true, 'message': 'Worker added', 'data': created};
    }
    final r = await _client.dio.post('/sites/$siteId/workers', data: body);
    return _unwrapMap(r.data);
  }

  // ===================== ATTENDANCE CRUD =====================

  Future<Map<String, dynamic>> getAttendanceBySite(String siteId) async {
    if (_dummy) {
      return _store.attendanceBySite[siteId] ?? {};
    }
    final r = await _client.dio.get('/sites/$siteId/attendance');
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateAttendance({
    required String siteId,
    required String workerId,
    required String status,
    required int day,
  }) async {
    if (_dummy) {
      final attendance = _store.attendanceBySite.putIfAbsent(siteId, () => {}).cast<String, dynamic>();
      final dayKey = 'd$day';
      attendance[dayKey] = {
        'workerId': workerId,
        'status': status,
        'date': DateTime.now().year.toString(),
      };
      return {'success': true, 'message': 'Attendance updated', 'data': attendance};
    }
    final r = await _client.dio.post(
      '/sites/$siteId/attendance',
      data: {'workerId': workerId, 'status': status, 'day': day},
    );
    return _unwrapMap(r.data);
  }

  // ===================== WORKER PAYMENTS CRUD =====================

  Future<List<Map<String, dynamic>>> getWorkerPaymentsBySite(String siteId) async {
    if (_dummy) {
      return (_store.workerPaymentsBySite[siteId] ?? [])
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    final r = await _client.dio.get('/sites/$siteId/payments');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> addWorkerPayment({
    required String siteId,
    required Map<String, dynamic> body,
  }) async {
    if (_dummy) {
      final payments = _store.workerPaymentsBySite.putIfAbsent(siteId, () => []) as List<Map<String, dynamic>>;
      final created = <String, dynamic>{
        'id': _store.nextId('pay'),
        ...body,
      };
      payments.add(created);
      return {'success': true, 'message': 'Payment added', 'data': created};
    }
    final r = await _client.dio.post('/sites/$siteId/payments', data: body);
    return _unwrapMap(r.data);
  }

  // ===================== STOCK BY SITE CRUD =====================

  Future<List<Map<String, dynamic>>> getStockBySite(String siteId) async {
    if (_dummy) {
      return (_store.stockBySite[siteId] ?? [])
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    final r = await _client.dio.get('/sites/$siteId/stock');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> addStockItem({
    required String siteId,
    required Map<String, dynamic> body,
  }) async {
    if (_dummy) {
      final stock = _store.stockBySite.putIfAbsent(siteId, () => []) as List<Map<String, dynamic>>;
      final created = <String, dynamic>{
        'id': _store.nextId('stock'),
        ...body,
      };
      stock.add(created);
      return {'success': true, 'message': 'Stock item added', 'data': created};
    }
    final r = await _client.dio.post('/sites/$siteId/stock', data: body);
    return _unwrapMap(r.data);
  }

  // ===================== INVENTORY BY SITE CRUD =====================

  Future<List<Map<String, dynamic>>> getInventoryBySite(String siteId) async {
    if (_dummy) {
      return (_store.inventoryBySite[siteId] ?? [])
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    final r = await _client.dio.get('/sites/$siteId/inventory');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> addInventoryItem({
    required String siteId,
    required Map<String, dynamic> body,
  }) async {
    if (_dummy) {
      final inventory = _store.inventoryBySite.putIfAbsent(siteId, () => []) as List<Map<String, dynamic>>;
      final created = <String, dynamic>{
        'id': _store.nextId('inv'),
        ...body,
      };
      inventory.add(created);
      return {'success': true, 'message': 'Inventory item added', 'data': created};
    }
    final r = await _client.dio.post('/sites/$siteId/inventory', data: body);
    return _unwrapMap(r.data);
  }

  // ===================== REQUESTS BY SITE CRUD =====================

  Future<List<Map<String, dynamic>>> getRequestsBySite(String siteId) async {
    if (_dummy) {
      return (_store.requestsBySite[siteId] ?? [])
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    final r = await _client.dio.get('/sites/$siteId/requests');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> addRequest({
    required String siteId,
    required Map<String, dynamic> body,
  }) async {
    if (_dummy) {
      final requests = _store.requestsBySite.putIfAbsent(siteId, () => []) as List<Map<String, dynamic>>;
      final created = <String, dynamic>{
        'id': _store.nextId('rq'),
        ...body,
      };
      requests.add(created);
      return {'success': true, 'message': 'Request added', 'data': created};
    }
    final r = await _client.dio.post('/sites/$siteId/requests', data: body);
    return _unwrapMap(r.data);
  }

  // ===================== FLEET MACHINES CRUD =====================

  Future<List<Map<String, dynamic>>> getFleetMachines() async {
    if (_dummy) {
      return _store.fleetMachines.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    final r = await _client.dio.get('/fleet/machines');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> addFleetMachine(Map<String, dynamic> body) async {
    if (_dummy) {
      final created = <String, dynamic>{
        'id': _store.nextId('machine'),
        ...body,
      };
      _store.fleetMachines.add(created);
      return {'success': true, 'message': 'Fleet machine added', 'data': created};
    }
    final r = await _client.dio.post('/fleet/machines', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateFleetMachineStatus({
    required String machineId,
    required String status,
  }) async {
    if (_dummy) {
      final idx = _store.fleetMachines.indexWhere((m) => m['id'].toString() == machineId);
      if (idx != -1) _store.fleetMachines[idx]['status'] = status;
      return {'success': true, 'message': 'Machine status updated', 'data': _store.fleetMachines[idx]};
    }
    final r = await _client.dio.patch('/fleet/machines/$machineId/status', data: {'status': status});
    return _unwrapMap(r.data);
  }

  // ===================== MACHINE STATUS CRUD =====================

  Future<Map<String, dynamic>> getMachineStatus(String machineId) async {
    if (_dummy) {
      final status = _store.machineStatus[machineId] ?? 'operational';
      return {'success': true, 'data': {'status': status}};
    }
    final r = await _client.dio.get('/fleet/machines/$machineId/status');
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateMachineStatus({
    required String machineId,
    required String status,
  }) async {
    if (_dummy) {
      _store.machineStatus[machineId] = status;
      return {'success': true, 'message': 'Machine status updated', 'data': {'status': status}};
    }
    final r = await _client.dio.patch('/fleet/machines/$machineId/status', data: {'status': status});
    return _unwrapMap(r.data);
  }

  // ===================== FLEET LOGS CRUD =====================

  Future<List<Map<String, dynamic>>> getFleetLogsBySite(String siteId) async {
    if (_dummy) {
      return (_store.fleetLogsBySite[siteId] ?? [])
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    final r = await _client.dio.get('/fleet/sites/$siteId/logs');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> addFleetLog({
    required String siteId,
    required Map<String, dynamic> body,
  }) async {
    if (_dummy) {
      final logs = _store.fleetLogsBySite.putIfAbsent(siteId, () => []) as List<Map<String, dynamic>>;
      final created = <String, dynamic>{
        'id': _store.nextId('fl'),
        ...body,
      };
      logs.add(created);
      return {'success': true, 'message': 'Fleet log added', 'data': created};
    }
    final r = await _client.dio.post('/fleet/sites/$siteId/logs', data: body);
    return _unwrapMap(r.data);
  }

  // ===================== PARTIES CRUD =====================

  Future<List<Map<String, dynamic>>> getParties() async {
    if (_dummy) {
      return _store.parties.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    final r = await _client.dio.get('/parties');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> createParty(Map<String, dynamic> body) async {
    if (_dummy) {
      final created = <String, dynamic>{
        'id': _store.nextId('party'),
        'name': body['name'] ?? '',
        'type': body['type'] ?? 'client',
        'opening': (body['opening'] as num?)?.toDouble() ?? 0,
      };
      _store.parties.add(created);
      return {'success': true, 'message': 'Party created', 'data': created};
    }
    final r = await _client.dio.post('/parties', data: body);
    return _unwrapMap(r.data);
  }

  // ===================== CASH ENTRIES CRUD =====================

  Future<List<Map<String, dynamic>>> getCashEntries() async {
    if (_dummy) {
      return _store.cashEntries.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    final r = await _client.dio.get('/cash-entries');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> createCashEntry(Map<String, dynamic> body) async {
    if (_dummy) {
      final created = <String, dynamic>{
        'id': _store.nextId('ce'),
        'date': body['date'] ?? DateFormat('yyyy-MM-dd').format(DateTime.now()),
        'kind': body['kind'] ?? 'income',
        'amount': body['amount'] ?? 0,
        'category': body['category'] ?? '',
        'partyId': body['partyId'] ?? null,
        'note': body['note'] ?? '',
        'method': body['method'] ?? 'cash',
        'siteId': body['siteId'] ?? null,
        'review': body['review'] ?? 'pending',
      };
      _store.cashEntries.add(created);
      return {'success': true, 'message': 'Cash entry created', 'data': created};
    }
    final r = await _client.dio.post('/cash-entries', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateCashEntry({
    required String id,
    required Map<String, dynamic> body,
  }) async {
    if (_dummy) {
      final idx = _store.cashEntries.indexWhere((e) => e['id'].toString() == id);
      if (idx != -1) {
        _store.cashEntries[idx] = {..._store.cashEntries[idx], ...body};
      }
      return {'success': true, 'message': 'Cash entry updated', 'data': _store.cashEntries[idx]};
    }
    final r = await _client.dio.patch('/cash-entries/$id', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> deleteCashEntry(String id) async {
    if (_dummy) {
      _store.cashEntries.removeWhere((e) => e['id'].toString() == id);
      return {'success': true, 'message': 'Cash entry deleted', 'id': id};
    }
    final r = await _client.dio.delete('/cash-entries/$id');
    return _unwrapMap(r.data);
  }

  // ===================== CLOSED MONTHS CRUD =====================

  Future<List<String>> getClosedMonths() async {
    if (_dummy) {
      return _store.closedMonths.cast<String>();
    }
    final r = await _client.dio.get('/closed-months');
    final list = _unwrapList(r.data);
    return list.map((e) => e['month'] as String?).whereType<String>().toList() ??
        <String>[];
  }

  Future<Map<String, dynamic>> setClosedMonth(String month) async {
    if (_dummy) {
      _store.closedMonths.add(month);
      return {'success': true, 'message': 'Month closed', 'data': {'month': month}};
    }
    final r = await _client.dio.post('/closed-months', data: {'month': month});
    return _unwrapMap(r.data);
  }

  // ===================== CASH EDITS CRUD =====================

  Future<List<Map<String, dynamic>>> getCashEdits() async {
    if (_dummy) {
      return _store.cashEdits.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    final r = await _client.dio.get('/cash-edits');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> createCashEdit(Map<String, dynamic> body) async {
    if (_dummy) {
      final created = <String, dynamic>{
        'id': _store.nextId('ce'),
        ...body,
      };
      _store.cashEdits.add(created);
      return {'success': true, 'message': 'Cash edit created', 'data': created};
    }
    final r = await _client.dio.post('/cash-edits', data: body);
    return _unwrapMap(r.data);
  }

  // ===================== SITE DOCUMENTS CRUD =====================

  Future<List<Map<String, dynamic>>> getSiteDocuments(String? siteId) async {
    if (_dummy) {
      if (siteId != null && siteId.isNotEmpty) {
        return (_store.siteDocuments[siteId] ?? [])
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      final all = <Map<String, dynamic>>[];
      _store.siteDocuments.forEach((site, docs) {
        all.addAll(docs.map((e) => Map<String, dynamic>.from(e)..['siteId'] = site));
      });
      return all;
    }
    final r = await _client.dio.get('/site-documents');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> uploadSiteDocument({
    required String siteId,
    required Map<String, dynamic> body,
  }) async {
    if (_dummy) {
      final documents = _store.siteDocuments.putIfAbsent(siteId, () => []) as List<Map<String, dynamic>>;
      final created = <String, dynamic>{
        'id': _store.nextId('doc'),
        ...body,
        'siteId': siteId,
      };
      documents.add(created);
      return {'success': true, 'message': 'Document uploaded', 'data': created};
    }
    final r = await _client.dio.post('/site-documents', data: body);
    return _unwrapMap(r.data);
  }

  // ===================== TEAM BY SITE CRUD =====================

  Future<List<Map<String, dynamic>>> getTeamBySite(String siteId) async {
    if (_dummy) {
      return (_store.teamBySite[siteId] ?? [])
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    final r = await _client.dio.get('/sites/$siteId/team');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> addTeamMember({
    required String siteId,
    required Map<String, dynamic> body,
  }) async {
    if (_dummy) {
      final team = _store.teamBySite.putIfAbsent(siteId, () => []) as List<Map<String, dynamic>>;
      final created = <String, dynamic>{
        'id': _store.nextId('tm'),
        ...body,
      };
      team.add(created);
      return {'success': true, 'message': 'Team member added', 'data': created};
    }
    final r = await _client.dio.post('/sites/$siteId/team', data: body);
    return _unwrapMap(r.data);
  }

  // ===================== SETTINGS CRUD =====================

  Map<String, dynamic> getSettings() => _store.settings;

  Future<Map<String, dynamic>> updateSettings(Map<String, dynamic> body) async {
    if (_dummy) {
      _store.settings = {..._store.settings, ...body};
      return {
        'success': true,
        'message': 'Settings updated',
        'data': _store.settings,
      };
    }
    final r = await _client.dio.patch('/settings', data: body);
    return _unwrapMap(r.data);
  }

  // ===================== FEED POSTS CRUD =====================

  Future<List<Map<String, dynamic>>> getFeedPosts() async {
    if (_dummy) {
      return _store.feedPosts.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    final r = await _client.dio.get('/feed');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> createFeedPost(Map<String, dynamic> body) async {
    if (_dummy) {
      final created = <String, dynamic>{
        'id': _store.nextId('p'),
        'author': {
          'id': '1',
          'fullName': 'Alex Rivera',
          'role': 'Site Manager',
        },
        'company': 'BuildHire Construction',
        'logo': 'BC',
        'followers': 0,
        'title': body['title'] ?? '',
        'description': body['description'] ?? '',
        'location': body['location'] ?? '',
        'tags': List<String>.from(body['tags'] ?? []),
        'category': body['category'] ?? 'Update',
        'image': body['image'] ?? '',
        'likesCount': 0,
        'commentsCount': 0,
        'sharesCount': 0,
        'isLiked': false,
        'verified': true,
        'createdAt': DateTime.now().toIso8601String(),
      };
      _store.feedPosts.insert(0, created);
      return {'success': true, 'message': 'Feed post created', 'data': created};
    }
    final r = await _client.dio.post('/feed', data: body);
    return _unwrapMap(r.data);
  }

  // ===================== NOTIFICATIONS CRUD =====================

  Future<List<Map<String, dynamic>>> getNotifications() async {
    if (_dummy) {
      return _store.notifications.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    final r = await _client.dio.get('/notifications');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> markNotificationRead(String id) async {
    if (_dummy) {
      final idx = _store.notifications.indexWhere((n) => n['id'].toString() == id);
      if (idx != -1) _store.notifications[idx]['read'] = true;
      return {'success': true, 'message': 'Notification marked read', 'data': {'id': id, 'read': true}};
    }
    final r = await _client.dio.patch('/notifications/$id/read', data: {'read': true});
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> markAllNotificationsRead() async {
    if (_dummy) {
      for (final n in _store.notifications) {
        n['read'] = true;
      }
      return {'success': true, 'message': 'All notifications marked read'};
    }
    final r = await _client.dio.patch('/notifications/read-all');
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> deleteNotification(String id) async {
    if (_dummy) {
      _store.notifications.removeWhere((n) => n['id'].toString() == id);
      return {'success': true, 'message': 'Notification deleted', 'id': id};
    }
    final r = await _client.dio.delete('/notifications/$id');
    return _unwrapMap(r.data);
  }

  // ===================== FOLLOWED COMPANIES CRUD =====================

  List<String> getFollowedCompanies() => _store.followedCompanies;

  Future<Map<String, dynamic>> addFollowedCompany(String companyName) async {
    if (_dummy) {
      if (!_store.followedCompanies.contains(companyName)) {
        _store.followedCompanies.add(companyName);
      }
      return {'success': true, 'message': 'Company followed', 'data': {'company': companyName}};
    }
    final r = await _client.dio.post('/followed-companies', data: {'company': companyName});
    return _unwrapMap(r.data);
  }

  // ===================== SUGGESTED COMPANIES CRUD =====================

  List<Map<String, dynamic>> getSuggestedCompanies() =>
      _store.suggestedCompanies;

  Future<Map<String, dynamic>> refreshSuggestedCompanies() async {
    if (_dummy) {
      _store.suggestedCompanies = [
        {'name': 'Adani Group', 'logo': 'AG', 'followers': '18.5K'},
        {'name': 'Hindustan Construction', 'logo': 'HC', 'followers': '7.2K'},
        {'name': 'UltraTech Cement', 'logo': 'UC', 'followers': '13.4K'},
      ];
      return {'success': true, 'message': 'Suggested companies refreshed', 'data': _store.suggestedCompanies};
    }
    final r = await _client.dio.get('/suggested-companies');
    return _unwrapMap(r.data);
  }
}