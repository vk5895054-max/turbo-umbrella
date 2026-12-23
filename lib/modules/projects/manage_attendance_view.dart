import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/portal_widgets.dart';
import 'attendance_widgets.dart';
import 'projects_controller.dart';

class ManageAttendanceView extends StatefulWidget {
  final Map<String, dynamic> site;
  final String initialDate;
  final String initialEmployer;
  final String initialContractor;
  final void Function(Map<String, dynamic> worker)? onOpenPayments;

  const ManageAttendanceView({
    super.key,
    required this.site,
    required this.initialDate,
    this.initialEmployer = 'company',
    this.initialContractor = '',
    this.onOpenPayments,
  });

  @override
  State<ManageAttendanceView> createState() => _ManageAttendanceViewState();
}

class _ManageAttendanceViewState extends State<ManageAttendanceView> {
  final _ctrl = Get.find<ProjectsController>();
  final _searchCtrl = TextEditingController();

  late String _selectedDate;
  bool _showAllDays = false;
  String _categoryFilter = 'all'; // all | staff | labour
  String _query = '';

  // Selection / delete
  bool _selectMode = false;
  bool _deleting = false;
  final Set<String> _selected =
      <String>{}; // 'W:<id>' (hired worker) | 'L:<id>' (labour entry)

  String get _siteId => widget.site['id'].toString();

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate;
    _ctrl.fetchLabourByCategory(_siteId);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  // ───────────────────────────── helpers ─────────────────────────────

  String _labourId(Map<String, dynamic> item) =>
      (item['id'] ?? item['_id'] ?? '').toString();

  String _workerKey(Map<String, dynamic> w) => 'W:${w['id']}';
  String _labourKey(Map<String, dynamic> item) => 'L:${_labourId(item)}';

  bool _matchesQuery(String q, List<String> fields) {
    if (q.isEmpty) return true;
    final needle = q.toLowerCase();
    return fields.any((f) => f.toLowerCase().contains(needle));
  }

  void _shiftDay(int delta) {
    final parsed = DateTime.tryParse(_selectedDate) ?? DateTime.now();
    final next = parsed.add(Duration(days: delta));
    final nextIso = DateFormat('yyyy-MM-dd').format(next);
    setState(() {
      _showAllDays = false;
      _selectedDate = nextIso;
      _selected.clear();
    });
    _ctrl.fetchLabourMonthlySalary(_siteId, month: nextIso.substring(0, 7));
  }

  void _exitSelectMode() => setState(() {
    _selectMode = false;
    _selected.clear();
  });

  void _toggle(String key) => setState(() {
    if (!_selected.add(key)) _selected.remove(key);
  });

  Future<bool> _confirm(String title, String message) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Delete',
              style: TextStyle(
                color: AppColors.error,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
    return ok == true;
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  /// Deletes by keys ('W:<id>' / 'L:<id>'), one request at a time.
  Future<void> _deleteKeys(List<String> keys) async {
    if (keys.isEmpty || _deleting) return;
    setState(() => _deleting = true);
    var ok = 0;
    var failed = 0;
    for (final key in keys) {
      final id = key.substring(2);
      if (id.isEmpty) {
        failed++;
        continue;
      }
      final success = key.startsWith('W:')
          ? await _ctrl.deleteWorker(_siteId, id)
          : await _ctrl.deleteLabourEntry(_siteId, id);
      if (success) {
        ok++;
        _selected.remove(key);
      } else {
        failed++;
      }
    }
    await _ctrl.loadSiteData(_siteId);
    await _ctrl.fetchLabourByCategory(_siteId);
    if (!mounted) return;
    setState(() {
      _deleting = false;
      if (_selected.isEmpty) _selectMode = false;
    });
    _toast(failed == 0 ? 'Deleted $ok' : 'Deleted $ok · $failed failed');
  }

  Future<void> _deleteOne({required String key, required String name}) async {
    final yes = await _confirm(
      'Delete $name?',
      'This record will be removed from this site.',
    );
    if (yes) await _deleteKeys([key]);
  }

  Future<void> _deleteSelected() async {
    final keys = _selected.toList();
    final yes = await _confirm(
      'Delete ${keys.length} selected?',
      'These records will be removed from this site. This cannot be undone.',
    );
    if (yes) await _deleteKeys(keys);
  }

  // ───────────────────────────── add sheet ─────────────────────────────

  void _openAddSheet(String kind) {
    final nameCtrl = TextEditingController();
    final roleCtrl = TextEditingController();
    final rateCtrl = TextEditingController(
      text: kind == 'staff' ? '1800' : '600',
    );
    final contractorCtrl = TextEditingController(
      text: widget.initialEmployer == 'subcontractor'
          ? widget.initialContractor
          : '',
    );
    var gender = 'male';
    var payMode = 'daily';

    showPortalSheet(
      context,
      title: kind == 'staff' ? 'Add staff' : 'Add labour',
      subtitle:
          '${widget.site['name']} · ${AppFormatters.mediumDate(_selectedDate)}',
      builder: (ctx) => StatefulBuilder(
        builder: (_, setS) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: InputDecoration(
                labelText: 'Name',
                hintText: kind == 'staff'
                    ? 'e.g. Priya Sharma'
                    : 'e.g. Ramesh Yadav',
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Gender',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            SegmentedBar<String>(
              value: gender,
              onChanged: (v) => setS(() => gender = v),
              options: const [
                ('male', 'Male'),
                ('female', 'Female'),
                ('other', 'Other'),
              ],
            ),
            const SizedBox(height: 10),
            const Text(
              'Payment',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            SegmentedBar<String>(
              value: payMode,
              onChanged: (v) => setS(() => payMode = v),
              options: const [('daily', 'Daily'), ('monthly', 'Monthly')],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: rateCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: payMode == 'monthly'
                    ? 'Monthly salary (₹)'
                    : 'Daily rate (₹)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: roleCtrl,
              decoration: InputDecoration(
                labelText: kind == 'staff'
                    ? 'Role (optional)'
                    : 'Trade (optional)',
                hintText: kind == 'staff'
                    ? 'Site engineer, supervisor…'
                    : 'Mason, painter, helper…',
              ),
            ),
            if (widget.initialEmployer == 'subcontractor') ...[
              const SizedBox(height: 10),
              TextField(
                controller: contractorCtrl,
                decoration: const InputDecoration(
                  labelText: 'Contractor',
                  hintText: 'e.g. Rajesh Labour Co.',
                ),
              ),
            ],
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  final name = nameCtrl.text.trim();
                  final rate = int.tryParse(rateCtrl.text.trim()) ?? 0;
                  if (name.isEmpty || rate <= 0) return;
                  Navigator.pop(ctx);
                  await _ctrl.addWorker(_siteId, {
                    'name': name,
                    'gender': gender,
                    'kind': kind,
                    'payMode': payMode,
                    'employer': widget.initialEmployer,
                    'date': _selectedDate,
                    'role': roleCtrl.text.trim().isEmpty
                        ? (kind == 'staff' ? 'Staff' : 'Labour')
                        : roleCtrl.text.trim(),
                    if (widget.initialEmployer == 'subcontractor')
                      'contractor': contractorCtrl.text.trim().isEmpty
                          ? 'Unassigned'
                          : contractorCtrl.text.trim(),
                    'dailyRate': payMode == 'monthly'
                        ? (rate / 30).round().clamp(1, rate)
                        : rate,
                    if (payMode == 'monthly') 'monthlyRate': rate,
                  });
                },
                child: Text(kind == 'staff' ? 'Add staff' : 'Add labour'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ───────────────────────────── row wrapper ─────────────────────────────

  Widget _selectableRow({
    required String key,
    required String name,
    required bool canDelete,
    required Widget card,
  }) {
    final checked = _selected.contains(key);
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onLongPress: canDelete && !_selectMode
          ? () => setState(() {
              _selectMode = true;
              _selected.add(key);
            })
          : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (_selectMode)
            Checkbox(
              value: checked,
              visualDensity: VisualDensity.compact,
              activeColor: AppColors.dark,
              onChanged: canDelete ? (_) => _toggle(key) : null,
            ),
          Expanded(child: card),
          if (!_selectMode && canDelete)
            IconButton(
              tooltip: 'Delete',
              visualDensity: VisualDensity.compact,
              icon: const Icon(
                Icons.delete_outline,
                size: 20,
                color: AppColors.error,
              ),
              onPressed: _deleting
                  ? null
                  : () => _deleteOne(key: key, name: name),
            ),
        ],
      ),
    );
  }

  // ───────────────────────────── build ─────────────────────────────

  @override
  Widget build(BuildContext context) {
    final todayIso = AppFormatters.todayIso();
    final isToday = _selectedDate == todayIso;
    final dateLabel = isToday
        ? '${AppFormatters.mediumDate(_selectedDate)} (Today)'
        : AppFormatters.mediumDate(_selectedDate);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Manage attendance',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
            ),
            Text(
              '${widget.site['name'] ?? 'Site'} · ${_showAllDays ? 'All days' : dateLabel}',
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: _selectMode ? 'Cancel selection' : 'Select',
            icon: Icon(
              _selectMode ? Icons.close_rounded : Icons.checklist_rounded,
            ),
            onPressed: () => _selectMode
                ? _exitSelectMode()
                : setState(() => _selectMode = true),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.person_add_alt_1_outlined),
            onSelected: _openAddSheet,
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'staff', child: Text('Add staff')),
              PopupMenuItem(value: 'labour', child: Text('Add labour')),
            ],
          ),
        ],
      ),
      body: Obx(() {
        final allWorkers = (_ctrl.workersBySite[_siteId] ?? []).where((w) {
          if (w['employer'] != widget.initialEmployer) return false;
          if (widget.initialEmployer == 'subcontractor' &&
              widget.initialContractor.isNotEmpty &&
              (w['contractor'] ?? 'Unassigned').toString() !=
                  widget.initialContractor) {
            return false;
          }
          return true;
        }).toList();
        final att = _ctrl.attendanceBySite[_siteId] ?? {};
        final dayMap = att[_selectedDate] ?? {};

        final allLabour =
            (_ctrl.labourByCategoryBySite[_siteId] ?? <Map<String, dynamic>>[])
                .where((item) {
                  final emp = (item['employer'] ?? 'company').toString();
                  if (emp != widget.initialEmployer) return false;
                  if (widget.initialEmployer == 'subcontractor' &&
                      widget.initialContractor.isNotEmpty &&
                      (item['contractor'] ?? 'Unassigned').toString() !=
                          widget.initialContractor) {
                    return false;
                  }
                  return true;
                })
                .toList();

        final availableDates =
            allLabour
                .map(AttendanceHelpers.labourItemDate)
                .where((d) => d.isNotEmpty)
                .toSet()
                .toList()
              ..sort((a, b) => b.compareTo(a));

        final sortedLabour = [...allLabour]
          ..sort((a, b) {
            final cmp = AttendanceHelpers.labourItemDate(
              b,
            ).compareTo(AttendanceHelpers.labourItemDate(a));
            if (cmp != 0) return cmp;
            return (b['createdAt'] ?? '').toString().compareTo(
              (a['createdAt'] ?? '').toString(),
            );
          });

        List<Map<String, dynamic>> rosterForDate(String targetDate) {
          final result = <Map<String, dynamic>>[];
          final seen = <String>{};
          for (final item in sortedLabour) {
            if (AttendanceHelpers.labourItemDate(item) != targetDate) continue;
            if (seen.add(_ctrl.labourItemIdentity(item))) result.add(item);
          }
          for (final item in sortedLabour) {
            if (AttendanceHelpers.labourItemDate(item) == targetDate) continue;
            if (seen.add(_ctrl.labourItemIdentity(item))) result.add(item);
          }
          return result;
        }

        final baseLabour = _showAllDays
            ? sortedLabour
            : rosterForDate(_selectedDate);

        final staffCount =
            baseLabour
                .where(AttendanceHelpers.isStaffCategory)
                .fold<int>(
                  0,
                  (s, e) =>
                      s + AttendanceHelpers.parseNum(e['headcount'], 1).toInt(),
                ) +
            allWorkers.where((w) => w['kind'] == 'staff').length;
        final labourCount =
            baseLabour
                .where((e) => !AttendanceHelpers.isStaffCategory(e))
                .fold<int>(
                  0,
                  (s, e) =>
                      s + AttendanceHelpers.parseNum(e['headcount'], 1).toInt(),
                ) +
            allWorkers.where((w) => w['kind'] != 'staff').length;

        final effectiveFilter =
            (_categoryFilter == 'staff' && staffCount == 0) ||
                (_categoryFilter == 'labour' && labourCount == 0)
            ? 'all'
            : _categoryFilter;

        // category filter + search
        final filteredLabour = baseLabour.where((item) {
          if (effectiveFilter == 'staff' &&
              !AttendanceHelpers.isStaffCategory(item)) {
            return false;
          }
          if (effectiveFilter == 'labour' &&
              AttendanceHelpers.isStaffCategory(item)) {
            return false;
          }
          return _matchesQuery(_query, [
            AttendanceHelpers.labourDisplayName(item),
            (item['category'] ?? '').toString(),
            (item['role'] ?? '').toString(),
            (item['contractor'] ?? '').toString(),
          ]);
        }).toList();

        final filteredWorkers = allWorkers.where((w) {
          if (effectiveFilter != 'all' &&
              (w['kind'] ?? 'labour').toString() != effectiveFilter) {
            return false;
          }
          return _matchesQuery(_query, [
            (w['name'] ?? '').toString(),
            (w['role'] ?? '').toString(),
            (w['contractor'] ?? '').toString(),
            (w['kind'] ?? '').toString(),
          ]);
        }).toList();

        // keys visible right now (used for "Select all")
        final visibleKeys = <String>[
          for (final item in filteredLabour)
            if (_labourId(item).isNotEmpty) _labourKey(item),
          if (!_showAllDays)
            for (final w in filteredWorkers) _workerKey(w),
        ];
        final allSelected =
            visibleKeys.isNotEmpty && visibleKeys.every(_selected.contains);
        final someSelected = visibleKeys.any(_selected.contains);

        var presentCount = 0;
        var halfCount = 0;
        var absentCount = 0;
        var unmarkedCount = 0;
        var totalCost = 0.0;

        for (final item in filteredLabour) {
          final st = AttendanceHelpers.localStatusFromLabourItem(
            item,
            selectedDate: _selectedDate,
            requireDateMatch: !_showAllDays,
          );
          if (st == null) {
            unmarkedCount++;
          } else {
            totalCost += AttendanceHelpers.labourItemCost(item);
            if (st == 'full') presentCount++;
            if (st == 'half') halfCount++;
            if (st == 'absent') absentCount++;
          }
        }

        for (final w in filteredWorkers) {
          final wid = w['id'].toString();
          final uid = (w['userId'] ?? '').toString();
          final rec = dayMap[wid] ?? (uid.isNotEmpty ? dayMap[uid] : null);
          if (rec == null) {
            unmarkedCount++;
          } else {
            final st = rec['status']?.toString();
            final ot = (rec['otHours'] as num?)?.toInt() ?? 0;
            totalCost += AppFormatters.calcDayWage(
              dailyRate: (w['dailyRate'] as num?) ?? 500,
              status: st ?? 'full',
              otHours: ot,
            );
            if (st == 'absent') {
              absentCount++;
            } else if (st == 'half') {
              halfCount++;
            } else {
              presentCount++;
            }
          }
        }

        final markAllLabourBusy = _ctrl.isAttendanceBusy(
          'mark_all_labour:$_siteId:$_selectedDate',
        );
        final markAllWorkersBusy = _ctrl.isAttendanceBusy(
          'mark_all_workers:$_siteId:$_selectedDate',
        );
        final markAllBusy = markAllLabourBusy || markAllWorkersBusy;

        return RefreshIndicator(
          onRefresh: () => _ctrl.loadSiteData(_siteId),
          child: ListView(
            padding: const EdgeInsets.all(14),
            children: [
              // Date Bar
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.chevron_left_rounded),
                          visualDensity: VisualDensity.compact,
                          onPressed: () => _shiftDay(-1),
                        ),
                        Expanded(
                          child: Center(
                            child: Text(
                              _showAllDays
                                  ? 'All recorded days (${allLabour.length})'
                                  : dateLabel,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.dark,
                              ),
                            ),
                          ),
                        ),
                        if (_selectedDate != todayIso || _showAllDays)
                          TextButton(
                            onPressed: () => setState(() {
                              _showAllDays = false;
                              _selectedDate = todayIso;
                              _selected.clear();
                            }),
                            child: const Text(
                              'Go to today',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        IconButton(
                          icon: const Icon(Icons.chevron_right_rounded),
                          visualDensity: VisualDensity.compact,
                          onPressed: () => _shiftDay(1),
                        ),
                      ],
                    ),
                    if (availableDates.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                label: Text('All days (${allLabour.length})'),
                                selected: _showAllDays,
                                selectedColor: AppColors.dark,
                                labelStyle: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: _showAllDays
                                      ? Colors.white
                                      : AppColors.textSecondary,
                                ),
                                onSelected: (_) => setState(() {
                                  _showAllDays = true;
                                  _selected.clear();
                                }),
                              ),
                            ),
                            ...availableDates.take(8).map((d) {
                              final sel = !_showAllDays && d == _selectedDate;
                              final count = allLabour
                                  .where(
                                    (item) =>
                                        AttendanceHelpers.labourItemDate(
                                          item,
                                        ) ==
                                        d,
                                  )
                                  .length;
                              return Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  label: Text(
                                    d == todayIso
                                        ? 'Today · ${AppFormatters.shortDate(d)} ($count)'
                                        : '${AppFormatters.shortDate(d)} ($count)',
                                  ),
                                  selected: sel,
                                  selectedColor: AppColors.dark,
                                  labelStyle: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: sel
                                        ? Colors.white
                                        : AppColors.textSecondary,
                                  ),
                                  onSelected: (_) {
                                    setState(() {
                                      _showAllDays = false;
                                      _selectedDate = d;
                                      _selected.clear();
                                    });
                                    if (d.length >= 7) {
                                      _ctrl.fetchLabourMonthlySalary(
                                        _siteId,
                                        month: d.substring(0, 7),
                                      );
                                    }
                                  },
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // Search
              TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v.trim()),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search by name, role or trade',
                  isDense: true,
                  filled: true,
                  fillColor: Colors.white,
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          },
                        ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Category filter
              if (staffCount + labourCount > 0) ...[
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: SegmentedBar<String>(
                    value: effectiveFilter,
                    onChanged: (v) => setState(() {
                      _categoryFilter = v;
                      _selected.clear();
                    }),
                    options: [
                      ('all', 'All (${staffCount + labourCount})'),
                      if (staffCount > 0) ('staff', 'Staff ($staffCount)'),
                      if (labourCount > 0) ('labour', 'Labour ($labourCount)'),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],

              // Select-all / bulk delete bar
              if (_selectMode)
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.primary),
                  ),
                  child: Row(
                    children: [
                      Checkbox(
                        value: allSelected
                            ? true
                            : (someSelected ? null : false),
                        tristate: true,
                        activeColor: AppColors.dark,
                        visualDensity: VisualDensity.compact,
                        onChanged: visibleKeys.isEmpty
                            ? null
                            : (_) => setState(() {
                                if (allSelected) {
                                  _selected.removeAll(visibleKeys);
                                } else {
                                  _selected.addAll(visibleKeys);
                                }
                              }),
                      ),
                      Expanded(
                        child: Text(
                          _selected.isEmpty
                              ? 'Select all (${visibleKeys.length})'
                              : '${_selected.length} selected',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.dark,
                          ),
                        ),
                      ),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.error,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                        onPressed: _selected.isEmpty || _deleting
                            ? null
                            : _deleteSelected,
                        icon: _deleting
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              )
                            : const Icon(Icons.delete_outline, size: 17),
                        label: Text(
                          'Delete${_selected.isEmpty ? '' : ' (${_selected.length})'}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // Summary + Mark All
              if (filteredLabour.isNotEmpty || filteredWorkers.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 10,
                              children: [
                                Text(
                                  '$presentCount present',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.success,
                                  ),
                                ),
                                Text(
                                  '$halfCount half',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.warning,
                                  ),
                                ),
                                Text(
                                  '$absentCount absent',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.error,
                                  ),
                                ),
                                if (unmarkedCount > 0)
                                  Text(
                                    '$unmarkedCount unmarked',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Total ${AppFormatters.inr(totalCost)}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppColors.dark,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!_showAllDays && unmarkedCount > 0 && !_selectMode)
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.success,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                          ),
                          onPressed: markAllBusy
                              ? null
                              : () async {
                                  if (filteredLabour.isNotEmpty) {
                                    await _ctrl.markAllLabourPresent(
                                      siteId: _siteId,
                                      targetDate: _selectedDate,
                                      items: filteredLabour,
                                    );
                                  }
                                  if (filteredWorkers.isNotEmpty) {
                                    await _ctrl.markAllPresent(
                                      siteId: _siteId,
                                      date: _selectedDate,
                                      workerIds: filteredWorkers
                                          .map((w) => w['id'].toString())
                                          .toList(),
                                    );
                                  }
                                },
                          child: markAllBusy
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                  ),
                                )
                              : const Text(
                                  'Mark all',
                                  style: TextStyle(fontSize: 11),
                                ),
                        ),
                    ],
                  ),
                ),

              if (filteredLabour.isEmpty && filteredWorkers.isEmpty)
                _query.isNotEmpty
                    ? const PortalEmptyState(
                        icon: Icons.search_off_rounded,
                        title: 'No matches',
                        subtitle: 'Try a different name, role or category.',
                      )
                    : PortalEmptyState(
                        icon: Icons.person_add_alt_1_outlined,
                        title: 'No staff or labour yet',
                        subtitle: 'Add staff or labour to mark attendance.',
                        action: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => _openAddSheet('staff'),
                              icon: const Icon(Icons.add, size: 16),
                              label: const Text('Add staff'),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton.icon(
                              onPressed: () => _openAddSheet('labour'),
                              icon: const Icon(Icons.add, size: 16),
                              label: const Text('Add labour'),
                            ),
                          ],
                        ),
                      )
              else ...[
                ...filteredLabour.map(
                  (item) => _selectableRow(
                    key: _labourKey(item),
                    name: AttendanceHelpers.labourDisplayName(item),
                    canDelete: _labourId(item).isNotEmpty,
                    card: LabourHazriCard(
                      ctrl: _ctrl,
                      siteId: _siteId,
                      siteName: (widget.site['name'] ?? 'Site').toString(),
                      selectedDate: _selectedDate,
                      item: item,
                      showDateBadge:
                          _showAllDays ||
                          AttendanceHelpers.labourItemDate(item) !=
                              _selectedDate,
                      requireDateMatchForStatus: !_showAllDays,
                    ),
                  ),
                ),
                if (!_showAllDays)
                  ...filteredWorkers.map((w) {
                    final wid = w['id'].toString();
                    final uid = (w['userId'] ?? '').toString();
                    final rec =
                        dayMap[wid] ?? (uid.isNotEmpty ? dayMap[uid] : null);
                    return _selectableRow(
                      key: _workerKey(w),
                      name: (w['name'] ?? 'worker').toString(),
                      canDelete: wid.isNotEmpty,
                      card: HiredWorkerHazriCard(
                        ctrl: _ctrl,
                        siteId: _siteId,
                        selectedDate: _selectedDate,
                        worker: w,
                        record: rec,
                        onOpenPayments: () => widget.onOpenPayments?.call(w),
                      ),
                    );
                  }),
              ],
            ],
          ),
        );
      }),
    );
  }
}
