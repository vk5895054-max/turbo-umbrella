import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/portal_widgets.dart';
import 'attendance_widgets.dart';
import 'manage_attendance_view.dart';
import 'projects_controller.dart';

class SiteAttendanceTab extends StatefulWidget {
  final Map<String, dynamic> site;
  const SiteAttendanceTab({super.key, required this.site});

  @override
  State<SiteAttendanceTab> createState() => _SiteAttendanceTabState();
}

class _SiteAttendanceTabState extends State<SiteAttendanceTab> {
  String _employer = 'company'; // company | subcontractor
  String _contractorFilter = 'all';
  String _month = AppFormatters.currentMonthIso();
  String _selectedDate = AppFormatters.todayIso();
  String _summaryDate = AppFormatters.todayIso();
  String _summaryFilter = 'all'; // all | present | absent | half | ot
  String _summaryCategoryFilter = 'all'; // all | staff | labour
  String _hazriCategoryFilter = 'all'; // all | staff | labour
  String _monthSumFilter = 'all'; // all | present | absent | half | ot
  bool _calendarOpen = false;
  bool _summaryOpen = false;
  bool _hazriOpen = true;
  bool _showAllHazriDays = false;

  final _ctrl = Get.find<ProjectsController>();

  String get _siteId => widget.site['id'].toString();

  @override
  void initState() {
    super.initState();
    _ctrl.fetchLabourByCategory(_siteId);
  }

  void _openManageAttendance({String? date}) {
    final allWorkers = _ctrl.workersBySite[_siteId] ?? [];
    final baseLabourAll =
        _ctrl.labourByCategoryBySite[_siteId] ?? <Map<String, dynamic>>[];
    final contractors = <String>{
      ...allWorkers
          .where((w) => w['employer'] == 'subcontractor')
          .map((w) => (w['contractor'] ?? 'Unassigned').toString()),
      ...baseLabourAll
          .where((l) => (l['employer'] ?? '') == 'subcontractor')
          .map((l) => (l['contractor'] ?? 'Unassigned').toString()),
    };
    final effectiveContractor =
        _employer == 'subcontractor' && contractors.contains(_contractorFilter)
        ? _contractorFilter
        : 'all';
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ManageAttendanceView(
          site: widget.site,
          initialDate: date ?? _selectedDate,
          initialEmployer: _employer,
          initialContractor: effectiveContractor == 'all'
              ? ''
              : effectiveContractor,
          onOpenPayments: _openWorkerPaymentsSheet,
        ),
      ),
    );
  }

  void _openSummaryDateModal(
    List<String> recordedDates,
    Map<String, int> countsByDate,
  ) {
    final todayIso = AppFormatters.todayIso();
    showPortalSheet(
      context,
      title: 'Check attendance by date',
      subtitle: '${widget.site['name']} · Read-only summary',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    setState(() => _summaryDate = todayIso);
                  },
                  icon: const Icon(Icons.today_rounded, size: 16),
                  label: Text('Today (${AppFormatters.shortDate(todayIso)})'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.dark,
                  ),
                  onPressed: () async {
                    final initial =
                        DateTime.tryParse(_summaryDate) ?? DateTime.now();
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: initial,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                    );
                    if (picked != null && ctx.mounted) {
                      final iso =
                          '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
                      Navigator.pop(ctx);
                      setState(() => _summaryDate = iso);
                    }
                  },
                  icon: const Icon(Icons.calendar_month_outlined, size: 16),
                  label: const Text('Calendar'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            recordedDates.isEmpty
                ? 'NO RECORDED DATES YET'
                : 'RECORDED DATES (${recordedDates.length})',
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 6),
          if (recordedDates.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'No attendance records found yet for this site.',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
            )
          else
            ...recordedDates.map((d) {
              final selected = d == _summaryDate;
              final count = countsByDate[d] ?? 0;
              return ListTile(
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                tileColor: selected ? AppColors.primarySoft : null,
                leading: Icon(
                  Icons.event_available_rounded,
                  size: 18,
                  color: selected ? AppColors.primaryDark : AppColors.textMuted,
                ),
                title: Text(
                  AppFormatters.mediumDate(d),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                trailing: Text(
                  '$count ${count == 1 ? 'record' : 'records'}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _summaryDate = d);
                },
              );
            }),
        ],
      ),
    );
  }

  List<String?> _calendarCells(String monthIso) {
    final parts = monthIso.split('-').map(int.parse).toList();
    final first = DateTime(parts[0], parts[1], 1);
    final daysInMonth = DateTime(parts[0], parts[1] + 1, 0).day;
    final leading = first.weekday % 7; // Sunday = 0
    final cells = <String?>[
      ...List<String?>.filled(leading, null),
      for (var d = 1; d <= daysInMonth; d++)
        '$monthIso-${d.toString().padLeft(2, '0')}',
    ];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }
    return cells;
  }

  void _openAddWorkerSheet(String kind) {
    final nameCtrl = TextEditingController();
    final roleCtrl = TextEditingController();
    final rateCtrl = TextEditingController(
      text: kind == 'staff' ? '1800' : '600',
    );
    final contractorCtrl = TextEditingController(
      text: _contractorFilter == 'all' ? '' : _contractorFilter,
    );
    var gender = 'male';
    var payMode = 'daily';

    showPortalSheet(
      context,
      title: kind == 'staff' ? 'Add staff' : 'Add labour',
      subtitle:
          '${widget.site['name']} · ${_employer == 'company' ? 'Company attendance' : 'Subcontractor attendance'}',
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
            if (_employer == 'subcontractor') ...[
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
                    'employer': _employer,
                    'date': _selectedDate,
                    'role': roleCtrl.text.trim().isEmpty
                        ? (kind == 'staff' ? 'Staff' : 'Labour')
                        : roleCtrl.text.trim(),
                    if (_employer == 'subcontractor')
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

  void _openWorkerPaymentsSheet(Map<String, dynamic> worker) {
    final wid = worker['id'].toString();
    final amtCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    var kind = 'advance';

    showPortalSheet(
      context,
      title: (worker['name'] ?? '').toString(),
      subtitle:
          '${widget.site['name']} · ${AppFormatters.monthLongYear(_month)}',
      builder: (ctx) => StatefulBuilder(
        builder: (_, setS) => Obx(() {
          final summary = _ctrl.workerAttendanceSummary(
            siteId: _siteId,
            worker: worker,
            startDate: '$_month-01',
            endDate: '$_month-31',
          );
          final earned = summary['earned'] ?? 0;
          final allPay =
              (_ctrl.paymentsBySite[_siteId] ?? [])
                  .where((p) => p['workerId'].toString() == wid)
                  .toList()
                ..sort(
                  (a, b) => (b['date'] ?? '').toString().compareTo(
                    (a['date'] ?? '').toString(),
                  ),
                );
          final monthPay = allPay
              .where((p) => (p['date'] ?? '').toString().startsWith(_month))
              .toList();
          final taken = monthPay
              .where((p) => p['kind'] == 'advance' || p['kind'] == 'kharchi')
              .fold<int>(
                0,
                (s, p) => s + ((p['amount'] as num?)?.toInt() ?? 0),
              );
          final finalPaid = monthPay
              .where((p) => p['kind'] == 'final')
              .fold<int>(
                0,
                (s, p) => s + ((p['amount'] as num?)?.toInt() ?? 0),
              );
          final left = earned - taken - finalPaid;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _payBox('Wages', AppFormatters.inr(earned), AppColors.dark),
                  const SizedBox(width: 6),
                  _payBox('Taken', AppFormatters.inr(taken), AppColors.warning),
                  const SizedBox(width: 6),
                  _payBox(
                    'Left',
                    AppFormatters.inr(left),
                    left < 0 ? AppColors.error : AppColors.success,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'RECORD PAYMENT',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SegmentedBar<String>(
                      value: kind,
                      onChanged: (v) => setS(() => kind = v),
                      options: const [
                        ('advance', 'Advance'),
                        ('kharchi', 'Kharchi'),
                        ('final', 'Final'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: amtCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Amount (₹)',
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: noteCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Note (optional)',
                        hintText: 'House rent, food, final settlement…',
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          final amt = int.tryParse(amtCtrl.text.trim()) ?? 0;
                          if (amt <= 0) return;
                          amtCtrl.clear();
                          final note = noteCtrl.text.trim();
                          noteCtrl.clear();
                          await _ctrl.addWorkerPayment(_siteId, {
                            'workerId': wid,
                            'kind': kind,
                            'amount': amt,
                            'date': AppFormatters.todayIso(),
                            if (note.isNotEmpty) 'note': note,
                          });
                        },
                        child: Text(
                          'Record ${kind == 'final' ? 'final payment' : kind}',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'PAYMENT HISTORY (${allPay.length})',
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 6),
              if (allPay.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Center(
                    child: Text(
                      'No advances or payments yet.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                )
              else
                ...allPay.map(
                  (p) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      p['kind'] == 'advance'
                          ? 'Advance (peshgi)'
                          : p['kind'] == 'kharchi'
                          ? 'Kharchi'
                          : 'Final payment',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      '${AppFormatters.shortDate(p['date'].toString())}${(p['note'] ?? '').toString().isNotEmpty ? ' · ${p['note']}' : ''}',
                      style: const TextStyle(fontSize: 10.5),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          AppFormatters.inr((p['amount'] as num?) ?? 0),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            size: 17,
                            color: AppColors.error,
                          ),
                          onPressed: () => _ctrl.deleteWorkerPayment(
                            _siteId,
                            p['id'].toString(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        }),
      ),
    );
  }

  Widget _payBox(String label, String val, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFF9FAFB),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Text(
              label.toUpperCase(),
              style: const TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              val,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ───────────────────────── Monthly worker summary ─────────────────────────

  List<Map<String, dynamic>> _monthlyRows(
    List<Map<String, dynamic>> workers,
    Map att,
    List<Map<String, dynamic>> monthLabour,
  ) {
    final rows = <Map<String, dynamic>>[];

    // Hired workers (staff + labour with attendance records)
    for (final w in workers) {
      final wid = w['id'].toString();
      final uid = (w['userId'] ?? '').toString();
      int p = 0, h = 0, a = 0;
      double ot = 0;

      att.forEach((date, dayMap) {
        if (!date.toString().startsWith(_month) || dayMap is! Map) return;
        final rec = dayMap[wid] ?? (uid.isNotEmpty ? dayMap[uid] : null);
        if (rec == null) return;
        switch (rec['status']) {
          case 'absent':
            a++;
            break;
          case 'half':
            h++;
            break;
          default:
            p++;
        }
        ot += (rec['otHours'] as num?)?.toDouble() ?? 0;
      });

      final summary = _ctrl.workerAttendanceSummary(
        siteId: _siteId,
        worker: w,
        startDate: '$_month-01',
        endDate: '$_month-31',
      );

      rows.add({
        'worker': w,
        'name': (w['name'] ?? 'Worker').toString(),
        'role': (w['role'] ?? (w['kind'] == 'staff' ? 'Staff' : 'Labour'))
            .toString(),
        'p': p,
        'h': h,
        'a': a,
        'ot': ot,
        'amount': ((summary['earned'] ?? 0) as num).toDouble(),
      });
    }

    // Staff & labour records (grouped by name + role + employer/contractor)
    final grouped = <String, Map<String, dynamic>>{};
    for (final item in monthLabour) {
      final name = AttendanceHelpers.labourDisplayName(item);
      final date = AttendanceHelpers.labourItemDate(item);
      final category = (item['category'] ?? 'Labour').toString();
      final employer = (item['employer'] ?? 'company').toString();
      final contractor = (item['contractor'] ?? '').toString().trim();
      final roleLabel = employer == 'subcontractor' && contractor.isNotEmpty
          ? '$category · $contractor'
          : category;
      final groupKey = '$name||$category||$employer||$contractor';
      final st =
          AttendanceHelpers.localStatusFromLabourItem(
            item,
            selectedDate: date,
            requireDateMatch: false,
          ) ??
          'full';
      final g = grouped.putIfAbsent(
        groupKey,
        () => {
          'name': name,
          'role': roleLabel,
          'p': 0,
          'h': 0,
          'a': 0,
          'ot': 0.0,
          'amount': 0.0,
        },
      );
      if (st == 'absent') {
        g['a'] = (g['a'] as int) + 1;
      } else if (st == 'half') {
        g['h'] = (g['h'] as int) + 1;
      } else {
        g['p'] = (g['p'] as int) + 1;
      }
      g['ot'] =
          (g['ot'] as double) +
          AttendanceHelpers.parseNum(item['overtimeHours']).toDouble();
      g['amount'] =
          (g['amount'] as double) +
          AttendanceHelpers.labourItemCost(item).toDouble();
    }
    rows.addAll(grouped.values);
    return rows;
  }

  String _fmtHours(double v) =>
      v <= 0 ? '-' : '${v == v.roundToDouble() ? v.toInt() : v}h';

  Widget _buildMonthlySummary(List<Map<String, dynamic>> all) {
    final rows = all.where((r) {
      switch (_monthSumFilter) {
        case 'present':
          return (r['p'] as int) > 0;
        case 'absent':
          return (r['a'] as int) > 0;
        case 'half':
          return (r['h'] as int) > 0;
        case 'ot':
          return (r['ot'] as double) > 0;
        default:
          return true;
      }
    }).toList();

    final totalP = rows.fold<int>(0, (s, r) => s + (r['p'] as int));
    final totalH = rows.fold<int>(0, (s, r) => s + (r['h'] as int));
    final totalA = rows.fold<int>(0, (s, r) => s + (r['a'] as int));
    final totalOt = rows.fold<double>(0, (s, r) => s + (r['ot'] as double));
    final totalAmt = rows.fold<double>(
      0,
      (s, r) => s + (r['amount'] as double),
    );

    const headStyle = TextStyle(
      fontSize: 10.5,
      fontWeight: FontWeight.w800,
      color: AppColors.textMuted,
    );

    Widget cell(
      Widget child, {
      int flex = 1,
      Alignment align = Alignment.centerRight,
    }) => Expanded(
      flex: flex,
      child: Align(alignment: align, child: child),
    );

    const filters = [
      ('all', 'All'),
      ('present', 'Present'),
      ('absent', 'Absent'),
      ('half', 'Half'),
      ('ot', 'Overtime'),
    ];

    return SectionCard(
      title: 'Worker summary',
      hint: '${AppFormatters.monthLongYear(_month)} · ${rows.length} workers',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: filters.map((f) {
                final sel = _monthSumFilter == f.$1;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(f.$2),
                    selected: sel,
                    showCheckmark: false,
                    shape: const StadiumBorder(),
                    selectedColor: AppColors.primarySoft,
                    side: BorderSide(
                      color: sel ? AppColors.primary : AppColors.border,
                    ),
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: sel ? AppColors.dark : AppColors.textSecondary,
                    ),
                    onSelected: (_) => setState(() => _monthSumFilter = f.$1),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 10),

          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                cell(
                  const Text('WORKER', style: headStyle),
                  flex: 5,
                  align: Alignment.centerLeft,
                ),
                cell(const Text('P / H / A', style: headStyle), flex: 3),
                cell(const Text('OT', style: headStyle), flex: 2),
                cell(const Text('AMOUNT', style: headStyle), flex: 3),
              ],
            ),
          ),

          if (rows.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  'No records for this filter.',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              ),
            )
          else
            ...rows.map((r) {
              final ot = r['ot'] as double;
              final worker = r['worker'] as Map<String, dynamic>?;
              return InkWell(
                onTap: worker == null
                    ? null
                    : () => _openWorkerPaymentsSheet(worker),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: AppColors.border)),
                  ),
                  child: Row(
                    children: [
                      cell(
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 16,
                              backgroundColor: const Color(0xFFF3F4F6),
                              child: Text(
                                AppFormatters.initials(r['name'].toString()),
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    r['name'].toString(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    r['role'].toString(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        flex: 5,
                        align: Alignment.centerLeft,
                      ),
                      cell(
                        Text(
                          '${r['p']}/${r['h']}/${r['a']}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        flex: 3,
                      ),
                      cell(
                        Text(
                          _fmtHours(ot),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: ot > 0
                                ? AppColors.warning
                                : AppColors.textMuted,
                          ),
                        ),
                        flex: 2,
                      ),
                      cell(
                        Text(
                          AppFormatters.inr(r['amount'] as double),
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.dark,
                          ),
                        ),
                        flex: 3,
                      ),
                    ],
                  ),
                ),
              );
            }),

          // Totals
          if (rows.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  cell(
                    const Text(
                      'TOTAL',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    flex: 5,
                    align: Alignment.centerLeft,
                  ),
                  cell(
                    Text(
                      '$totalP/$totalH/$totalA',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    flex: 3,
                  ),
                  cell(
                    Text(
                      _fmtHours(totalOt),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    flex: 2,
                  ),
                  cell(
                    Text(
                      AppFormatters.inr(totalAmt),
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    flex: 3,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // ─────────────────────────────────── Build ────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final allWorkers = _ctrl.workersBySite[_siteId] ?? [];
      final att = _ctrl.attendanceBySite[_siteId] ?? {};
      final payments = _ctrl.paymentsBySite[_siteId] ?? [];
      final baseLabourAll =
          _ctrl.labourByCategoryBySite[_siteId] ?? <Map<String, dynamic>>[];

      final contractors = <String>{
        ...allWorkers
            .where((w) => w['employer'] == 'subcontractor')
            .map((w) => (w['contractor'] ?? 'Unassigned').toString()),
        ...baseLabourAll
            .where((l) => (l['employer'] ?? '') == 'subcontractor')
            .map((l) => (l['contractor'] ?? 'Unassigned').toString()),
      }.toList();
      final effectiveContractor = contractors.contains(_contractorFilter)
          ? _contractorFilter
          : 'all';

      final allLabour = baseLabourAll.where((item) {
        final emp = (item['employer'] ?? 'company').toString();
        if (emp != _employer) return false;
        if (_employer == 'subcontractor' &&
            effectiveContractor != 'all' &&
            (item['contractor'] ?? 'Unassigned').toString() !=
                effectiveContractor) {
          return false;
        }
        return true;
      }).toList();

      final workers = allWorkers.where((w) {
        if (w['employer'] != _employer) return false;
        if (_employer == 'subcontractor' &&
            effectiveContractor != 'all' &&
            (w['contractor'] ?? 'Unassigned').toString() !=
                effectiveContractor) {
          return false;
        }
        if (_hazriCategoryFilter != 'all') {
          final kind = (w['kind'] ?? 'labour').toString();
          if (kind != _hazriCategoryFilter) return false;
        }
        return true;
      }).toList();

      final monthLabour = allLabour
          .where(
            (item) => AttendanceHelpers.labourItemDate(item).startsWith(_month),
          )
          .toList();
      final dateLabour = allLabour
          .where(
            (item) => AttendanceHelpers.labourItemDate(item) == _selectedDate,
          )
          .toList();
      List<Map<String, dynamic>> rosterForDate(String targetDate) {
        final sorted = [...allLabour]
          ..sort((a, b) {
            final dateCmp = AttendanceHelpers.labourItemDate(
              b,
            ).compareTo(AttendanceHelpers.labourItemDate(a));
            if (dateCmp != 0) return dateCmp;
            return (b['createdAt'] ?? '').toString().compareTo(
              (a['createdAt'] ?? '').toString(),
            );
          });
        final result = <Map<String, dynamic>>[];
        final seen = <String>{};
        for (final item in sorted) {
          if (AttendanceHelpers.labourItemDate(item) != targetDate) continue;
          if (seen.add(_ctrl.labourItemIdentity(item))) result.add(item);
        }
        for (final item in sorted) {
          if (AttendanceHelpers.labourItemDate(item) == targetDate) continue;
          if (seen.add(_ctrl.labourItemIdentity(item))) result.add(item);
        }
        return result;
      }

      final rosterForSelectedDate = rosterForDate(_selectedDate);
      final activeLabourSource = _showAllHazriDays
          ? ([...allLabour]..sort((a, b) {
              final dateCmp = AttendanceHelpers.labourItemDate(
                b,
              ).compareTo(AttendanceHelpers.labourItemDate(a));
              if (dateCmp != 0) return dateCmp;
              return (b['createdAt'] ?? '').toString().compareTo(
                (a['createdAt'] ?? '').toString(),
              );
            }))
          : rosterForSelectedDate;

      final monthLabourCost = monthLabour.fold<double>(
        0,
        (sum, item) => sum + AttendanceHelpers.labourItemCost(item),
      );
      final dateLabourHeadcount = dateLabour.fold<int>(
        0,
        (sum, item) =>
            sum + AttendanceHelpers.parseNum(item['headcount'], 1).toInt(),
      );
      final dateLabourCost = dateLabour.fold<double>(
        0,
        (sum, item) => sum + AttendanceHelpers.labourItemCost(item),
      );

      final dayMap = att[_selectedDate] ?? {};
      final monthStart = '$_month-01';
      final monthEnd = '$_month-31';

      var totalEarned = 0;
      var totalTaken = 0;
      var totalLeft = 0;
      var presentToday = 0;
      var markedToday = 0;
      var fullCount = 0;
      var halfCount = 0;
      var absentCount = 0;
      var unmarkedCount = 0;

      for (final w in workers) {
        final wid = w['id'].toString();
        final summary = _ctrl.workerAttendanceSummary(
          siteId: _siteId,
          worker: w,
          startDate: monthStart,
          endDate: monthEnd,
        );
        final earned = summary['earned'] ?? 0;
        totalEarned += earned;

        final wPays = payments.where(
          (p) =>
              p['workerId'].toString() == wid &&
              (p['date'] ?? '').toString().startsWith(_month),
        );
        final adv = wPays
            .where((p) => p['kind'] == 'advance' || p['kind'] == 'kharchi')
            .fold<int>(0, (s, p) => s + ((p['amount'] as num?)?.toInt() ?? 0));
        final fin = wPays
            .where((p) => p['kind'] == 'final')
            .fold<int>(0, (s, p) => s + ((p['amount'] as num?)?.toInt() ?? 0));
        totalTaken += adv;
        totalLeft += (earned - adv - fin).clamp(0, 1 << 30);

        final uid = (w['userId'] ?? '').toString();
        final rec = dayMap[wid] ?? (uid.isNotEmpty ? dayMap[uid] : null);
        if (rec == null) {
          unmarkedCount++;
        } else {
          markedToday++;
          final st = rec['status'];
          if (st == 'absent') {
            absentCount++;
          } else {
            presentToday++;
            if (st == 'full') fullCount++;
            if (st == 'half') halfCount++;
          }
        }
      }

      final summaryDateAtt = att[_summaryDate] ?? {};
      final summaryDayEntries = <Map<String, dynamic>>[];

      for (final item in allLabour) {
        if (AttendanceHelpers.labourItemDate(item) != _summaryDate) continue;
        final st =
            AttendanceHelpers.localStatusFromLabourItem(
              item,
              selectedDate: _summaryDate,
              requireDateMatch: false,
            ) ??
            'full';
        summaryDayEntries.add({
          'name': AttendanceHelpers.labourDisplayName(item),
          'category': (item['category'] ?? 'Labour').toString(),
          'isStaff': AttendanceHelpers.isStaffCategory(item),
          'status': st,
          'otHours': AttendanceHelpers.parseNum(item['overtimeHours']),
          'headcount': AttendanceHelpers.parseNum(item['headcount'], 1).toInt(),
          'dailyWage': AttendanceHelpers.parseNum(item['dailyWage']),
          'totalCost': AttendanceHelpers.labourItemCost(item),
        });
      }

      for (final w in allWorkers) {
        if (w['employer'] != _employer) continue;
        if (_employer == 'subcontractor' &&
            effectiveContractor != 'all' &&
            (w['contractor'] ?? 'Unassigned').toString() !=
                effectiveContractor) {
          continue;
        }
        final wid = w['id'].toString();
        final uid = (w['userId'] ?? '').toString();
        final rec =
            summaryDateAtt[wid] ??
            (uid.isNotEmpty ? summaryDateAtt[uid] : null);
        if (rec == null) continue;
        final st = (rec['status'] ?? 'full').toString();
        final ot = (rec['otHours'] as num?)?.toInt() ?? 0;
        final dailyRate = (w['dailyRate'] as num?) ?? 500;
        final isStaff = (w['kind'] ?? 'labour').toString() == 'staff';
        summaryDayEntries.add({
          'name': (w['name'] ?? 'Worker').toString(),
          'category': (w['role'] ?? (isStaff ? 'Staff' : 'Labour')).toString(),
          'isStaff': isStaff,
          'status': st,
          'otHours': ot.toDouble(),
          'headcount': 1,
          'dailyWage': dailyRate.toDouble(),
          'totalCost': AppFormatters.calcDayWage(
            dailyRate: dailyRate,
            status: st,
            otHours: ot,
          ).toDouble(),
        });
      }

      final summaryStaffCount = summaryDayEntries
          .where((e) => e['isStaff'] == true)
          .length;
      final summaryLabourCount = summaryDayEntries
          .where((e) => e['isStaff'] != true)
          .length;
      final effectiveSummaryCat =
          (_summaryCategoryFilter == 'staff' && summaryStaffCount == 0) ||
              (_summaryCategoryFilter == 'labour' && summaryLabourCount == 0)
          ? 'all'
          : _summaryCategoryFilter;

      final summaryByCategory = summaryDayEntries.where((e) {
        if (effectiveSummaryCat == 'staff') return e['isStaff'] == true;
        if (effectiveSummaryCat == 'labour') return e['isStaff'] != true;
        return true;
      }).toList();

      final summaryPresentCount = summaryByCategory
          .where((e) => e['status'] == 'full')
          .length;
      final summaryHalfCount = summaryByCategory
          .where((e) => e['status'] == 'half')
          .length;
      final summaryAbsentCount = summaryByCategory
          .where((e) => e['status'] == 'absent')
          .length;
      final summaryOtCount = summaryByCategory
          .where((e) => ((e['otHours'] as num?)?.toDouble() ?? 0) > 0)
          .length;
      final summaryTotalOtHours = summaryByCategory.fold<double>(
        0,
        (sum, e) => sum + ((e['otHours'] as num?)?.toDouble() ?? 0),
      );
      final summaryTotalCost = summaryByCategory.fold<double>(
        0,
        (sum, e) => sum + ((e['totalCost'] as num?)?.toDouble() ?? 0),
      );

      final summaryRows = summaryByCategory.where((e) {
        final st = e['status'];
        final ot = (e['otHours'] as num?)?.toDouble() ?? 0;
        return switch (_summaryFilter) {
          'present' => st == 'full',
          'absent' => st == 'absent',
          'half' => st == 'half',
          'ot' => ot > 0,
          _ => true,
        };
      }).toList();

      final summaryDateCounts = <String, int>{};
      for (final item in allLabour) {
        final d = AttendanceHelpers.labourItemDate(item);
        if (d.isNotEmpty) {
          summaryDateCounts[d] = (summaryDateCounts[d] ?? 0) + 1;
        }
      }
      att.forEach((d, dayEntries) {
        if (dayEntries.isNotEmpty) {
          summaryDateCounts[d] =
              (summaryDateCounts[d] ?? 0) + dayEntries.length;
        }
      });
      final summaryRecordedDates = summaryDateCounts.keys.toList()
        ..sort((a, b) => b.compareTo(a));

      final calCells = _calendarCells(_month);

      final staffLabourCount = activeLabourSource
          .where(AttendanceHelpers.isStaffCategory)
          .fold<int>(
            0,
            (sum, item) =>
                sum + AttendanceHelpers.parseNum(item['headcount'], 1).toInt(),
          );
      final workerLabourCount = activeLabourSource
          .where((item) => !AttendanceHelpers.isStaffCategory(item))
          .fold<int>(
            0,
            (sum, item) =>
                sum + AttendanceHelpers.parseNum(item['headcount'], 1).toInt(),
          );
      final effectiveCategoryFilter =
          (_hazriCategoryFilter == 'staff' &&
                  staffLabourCount == 0 &&
                  workers.isEmpty) ||
              (_hazriCategoryFilter == 'labour' &&
                  workerLabourCount == 0 &&
                  workers.isEmpty)
          ? 'all'
          : _hazriCategoryFilter;

      final filteredLabour = activeLabourSource.where((item) {
        if (effectiveCategoryFilter == 'staff') {
          return AttendanceHelpers.isStaffCategory(item);
        }
        if (effectiveCategoryFilter == 'labour') {
          return !AttendanceHelpers.isStaffCategory(item);
        }
        return true;
      }).toList();

      final availableLabourDates =
          allLabour
              .map(AttendanceHelpers.labourItemDate)
              .where((d) => d.isNotEmpty)
              .toSet()
              .toList()
            ..sort((a, b) => b.compareTo(a));

      final salaryMap = _ctrl.labourSalaryBySite['$_siteId|$_month'];
      final rawSalaryItems = salaryMap?['items'];
      final salaryItems =
          (rawSalaryItems is List
                  ? rawSalaryItems.whereType<Map>().map(
                      (e) => Map<String, dynamic>.from(e),
                    )
                  : <Map<String, dynamic>>[])
              .where((it) {
                final emp = (it['employer'] ?? 'company').toString();
                if (emp != _employer) return false;
                if (_employer == 'subcontractor' &&
                    effectiveContractor != 'all' &&
                    (it['contractor'] ?? 'Unassigned').toString() !=
                        effectiveContractor) {
                  return false;
                }
                return true;
              })
              .toList();
      final labourMonthPayable = salaryItems.isNotEmpty
          ? salaryItems.fold<double>(
              0,
              (sum, it) =>
                  sum + AttendanceHelpers.parseNum(it['payableSalary']),
            )
          : monthLabourCost;
      final labourMonthTaken = salaryItems.fold<double>(
        0,
        (sum, it) => sum + AttendanceHelpers.parseNum(it['taken']),
      );
      final labourMonthFinal = salaryItems.fold<double>(
        0,
        (sum, it) => sum + AttendanceHelpers.parseNum(it['finalPaid']),
      );
      final labourMonthLeft = salaryItems.isNotEmpty
          ? salaryItems.fold<double>(
              0,
              (sum, it) => sum + AttendanceHelpers.parseNum(it['left']),
            )
          : (labourMonthPayable - labourMonthTaken - labourMonthFinal);

      return RefreshIndicator(
        onRefresh: () => _ctrl.loadSiteData(_siteId),
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            SectionCard(
              title: 'Attendance',
              hint:
                  '${widget.site['name']} · ${_employer == 'company' ? 'Company staff & labour' : 'Subcontractor staff & labour'}',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SegmentedBar<String>(
                    value: _employer,
                    onChanged: (v) => setState(() {
                      _employer = v;
                      if (v == 'company') _contractorFilter = 'all';
                    }),
                    options: const [
                      ('company', 'Company'),
                      ('subcontractor', 'Sub-contractor'),
                    ],
                  ),
                  if (_employer == 'subcontractor' &&
                      contractors.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: ['all', ...contractors].map((c) {
                          final sel = effectiveContractor == c;
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: Text(c == 'all' ? 'All contractors' : c),
                              selected: sel,
                              selectedColor: AppColors.dark,
                              labelStyle: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: sel
                                    ? Colors.white
                                    : AppColors.textSecondary,
                              ),
                              onSelected: (_) =>
                                  setState(() => _contractorFilter = c),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            backgroundColor: AppColors.primarySoft,
                            foregroundColor: AppColors.dark,
                            side: const BorderSide(color: AppColors.primary),
                          ),
                          onPressed: () => _openAddWorkerSheet('staff'),
                          icon: const Icon(Icons.add_rounded, size: 17),
                          label: const Text(
                            'Add staff',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.dark,
                          ),
                          onPressed: () => _openAddWorkerSheet('labour'),
                          icon: const Icon(Icons.add_rounded, size: 17),
                          label: const Text(
                            'Add labour',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.dark,
                      ),
                      onPressed: () => _openManageAttendance(),
                      icon: const Icon(Icons.fact_check_outlined, size: 18),
                      label: const Text(
                        'Manage attendance',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Divider(height: 1),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _summaryMetric(
                        'This month',
                        AppFormatters.compactInr(
                          totalEarned + labourMonthPayable.round(),
                        ),
                      ),
                      _summaryMetric(
                        'Peshgi taken',
                        AppFormatters.compactInr(
                          totalTaken + labourMonthTaken.round(),
                        ),
                      ),
                      _summaryMetric(
                        'Left to pay',
                        AppFormatters.compactInr(
                          totalLeft + labourMonthLeft.round(),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Builder(
                    builder: (_) {
                      final dateLabourPresent = dateLabour.where((item) {
                        final st = AttendanceHelpers.localStatusFromLabourItem(
                          item,
                          selectedDate: _selectedDate,
                          requireDateMatch: false,
                        );
                        return st != null && st != 'absent';
                      }).length;
                      final presentTotal = presentToday + dateLabourPresent;
                      final todayTotal = workers.length + dateLabour.length;
                      return Text(
                        todayTotal == 0 && allLabour.isNotEmpty
                            ? '0 logged on ${AppFormatters.shortDate(_selectedDate)} · ${allLabour.length} staff/labour records'
                            : '$presentTotal/$todayTotal present on ${AppFormatters.shortDate(_selectedDate)} · ${markedToday + dateLabour.length} marked'
                                  '${dateLabourCost > 0 ? ' · ${AppFormatters.inr(dateLabourCost)}' : ''}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            // Monthly worker summary (P/H/A, OT, amount)
            _buildMonthlySummary(_monthlyRows(workers, att, monthLabour)),

            // Calendar & Worker Summary
            SectionCard(
              title: '${AppFormatters.monthLongYear(_month)} calendar',
              hint:
                  '${workers.length + allLabour.length} workers · tap a day for hazri',
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left_rounded, size: 18),
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      final nextM = AppFormatters.shiftMonth(_month, -1);
                      setState(() {
                        _month = nextM;
                        _selectedDate = nextM == AppFormatters.currentMonthIso()
                            ? AppFormatters.todayIso()
                            : '$nextM-01';
                      });
                      _ctrl.fetchLabourMonthlySalary(_siteId, month: nextM);
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right_rounded, size: 18),
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      final nextM = AppFormatters.shiftMonth(_month, 1);
                      setState(() {
                        _month = nextM;
                        _selectedDate = nextM == AppFormatters.currentMonthIso()
                            ? AppFormatters.todayIso()
                            : '$nextM-01';
                      });
                      _ctrl.fetchLabourMonthlySalary(_siteId, month: nextM);
                    },
                  ),
                  IconButton(
                    icon: Icon(
                      _calendarOpen ? Icons.expand_less : Icons.expand_more,
                      size: 20,
                    ),
                    visualDensity: VisualDensity.compact,
                    onPressed: () =>
                        setState(() => _calendarOpen = !_calendarOpen),
                  ),
                ],
              ),
              child: Column(
                children: [
                  if (_calendarOpen) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: const ['S', 'M', 'T', 'W', 'T', 'F', 'S']
                          .map(
                            (d) => Text(
                              d,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textMuted,
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 6),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: calCells.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 7,
                            mainAxisSpacing: 4,
                            crossAxisSpacing: 4,
                            childAspectRatio: 1.05,
                          ),
                      itemBuilder: (_, idx) {
                        final d = calCells[idx];
                        if (d == null) return const SizedBox.shrink();
                        final dayAtt = att[d] ?? {};
                        var dMarked = 0;
                        var dPresent = 0;
                        for (final w in workers) {
                          final wid = w['id'].toString();
                          final uid = (w['userId'] ?? '').toString();
                          final rec =
                              dayAtt[wid] ??
                              (uid.isNotEmpty ? dayAtt[uid] : null);
                          if (rec != null) {
                            dMarked++;
                            if (rec['status'] != 'absent') dPresent++;
                          }
                        }
                        final dLabour = allLabour
                            .where(
                              (item) =>
                                  AttendanceHelpers.labourItemDate(item) == d,
                            )
                            .length;
                        final hasActivity = dMarked > 0 || dLabour > 0;
                        final selected = d == _selectedDate;
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedDate = d;
                              _showAllHazriDays = false;
                            });
                            _openManageAttendance(date: d);
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppColors.dark
                                  : hasActivity
                                  ? const Color(0xFFF3F4F6)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '${int.parse(d.substring(8))}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: selected
                                        ? Colors.white
                                        : AppColors.dark,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Container(
                                  width: 5,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: !hasActivity
                                        ? Colors.transparent
                                        : (dMarked == 0 || dPresent == dMarked)
                                        ? AppColors.success
                                        : AppColors.warning,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ] else
                    InkWell(
                      onTap: () => setState(() => _calendarOpen = true),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF9FAFB),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Selected ${AppFormatters.shortDate(_selectedDate)}'
                              '${_selectedDate == AppFormatters.todayIso() ? ' (Today)' : ''}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const Text(
                              'Show calendar ▾',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  // InkWell(
                  //   onTap: () => setState(() => _summaryOpen = !_summaryOpen),
                  //   borderRadius: BorderRadius.circular(10),
                  //   child: Container(
                  //     padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  //     decoration: BoxDecoration(
                  //       color: const Color(0xFFF9FAFB),
                  //       borderRadius: BorderRadius.circular(10),
                  //     ),
                  //     child: Row(
                  //       mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  //       children: [
                  //         Text(
                  //           'WORKER SUMMARY · ${AppFormatters.shortDate(_summaryDate).toUpperCase()} · ${summaryByCategory.length}',
                  //           style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.textMuted),
                  //         ),
                  //         Text(
                  //           _summaryOpen ? 'Hide ▴' : 'Show ▾',
                  //           style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
                  //         ),
                  //       ],
                  //     ),
                  //   ),
                  // ),
                  if (_summaryOpen) ...[
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () => _openSummaryDateModal(
                        summaryRecordedDates,
                        summaryDateCounts,
                      ),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.calendar_today_outlined,
                              size: 14,
                              color: AppColors.primaryDark,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Date: ${AppFormatters.mediumDate(_summaryDate)}${_summaryDate == AppFormatters.todayIso() ? ' (Today)' : ''}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.dark,
                                ),
                              ),
                            ),
                            const Text(
                              'Change date ▾',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (summaryDayEntries.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      SegmentedBar<String>(
                        value: effectiveSummaryCat,
                        onChanged: (v) =>
                            setState(() => _summaryCategoryFilter = v),
                        options: [
                          ('all', 'All (${summaryDayEntries.length})'),
                          if (summaryStaffCount > 0)
                            ('staff', 'Staff ($summaryStaffCount)'),
                          if (summaryLabourCount > 0)
                            ('labour', 'Labour ($summaryLabourCount)'),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF9FAFB),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Wrap(
                                spacing: 10,
                                runSpacing: 4,
                                children: [
                                  Text(
                                    '$summaryPresentCount present',
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.success,
                                    ),
                                  ),
                                  Text(
                                    '$summaryHalfCount half',
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.warning,
                                    ),
                                  ),
                                  Text(
                                    '$summaryAbsentCount absent',
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.error,
                                    ),
                                  ),
                                  Text(
                                    'OT $summaryOtCount (${summaryTotalOtHours == summaryTotalOtHours.roundToDouble() ? summaryTotalOtHours.toInt() : summaryTotalOtHours}h)',
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.info,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              AppFormatters.inr(summaryTotalCost),
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.dark,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children:
                            [
                              ('all', 'All (${summaryByCategory.length})'),
                              ('present', 'Present ($summaryPresentCount)'),
                              ('half', 'Half ($summaryHalfCount)'),
                              ('absent', 'Absent ($summaryAbsentCount)'),
                              ('ot', 'Overtime ($summaryOtCount)'),
                            ].map((f) {
                              final sel = _summaryFilter == f.$1;
                              return Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  label: Text(f.$2),
                                  selected: sel,
                                  onSelected: (_) =>
                                      setState(() => _summaryFilter = f.$1),
                                ),
                              );
                            }).toList(),
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (summaryRows.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF9FAFB),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          children: [
                            Text(
                              summaryDayEntries.isEmpty
                                  ? 'No attendance recorded on ${AppFormatters.mediumDate(_summaryDate)}.'
                                  : 'No ${_summaryFilter == 'all' ? '' : '$_summaryFilter '}records for this category.',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textMuted,
                              ),
                            ),
                            if (summaryDayEntries.isEmpty &&
                                summaryRecordedDates.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                children: [
                                  OutlinedButton.icon(
                                    onPressed: () => _openSummaryDateModal(
                                      summaryRecordedDates,
                                      summaryDateCounts,
                                    ),
                                    icon: const Icon(
                                      Icons.date_range_outlined,
                                      size: 15,
                                    ),
                                    label: Text(
                                      'Check ${AppFormatters.shortDate(summaryRecordedDates.first)} (${summaryDateCounts[summaryRecordedDates.first]})',
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      )
                    else
                      ...summaryRows.map((entry) {
                        final st = entry['status'].toString();
                        final isStaff = entry['isStaff'] == true;
                        final ot = (entry['otHours'] as num?)?.toDouble() ?? 0;
                        final headcount =
                            (entry['headcount'] as num?)?.toInt() ?? 1;
                        final wage =
                            (entry['dailyWage'] as num?)?.toDouble() ?? 0;
                        final cost =
                            (entry['totalCost'] as num?)?.toDouble() ?? 0;
                        final statusTone = st == 'absent'
                            ? 'red'
                            : st == 'half'
                            ? 'amber'
                            : 'green';
                        final statusText = st == 'absent'
                            ? 'Absent'
                            : st == 'half'
                            ? 'Half day'
                            : 'Present';
                        return Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF9FAFB),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            entry['name'].toString(),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        StatusPill.tone(
                                          isStaff ? 'Staff' : 'Labour',
                                          isStaff ? 'blue' : 'amber',
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      [
                                        entry['category'].toString(),
                                        if (headcount > 1) '$headcount workers',
                                        '${AppFormatters.inr(wage)}/day',
                                        if (ot > 0)
                                          'OT ${ot == ot.roundToDouble() ? ot.toInt() : ot}h',
                                      ].join(' · '),
                                      style: const TextStyle(
                                        fontSize: 10,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  StatusPill.tone(statusText, statusTone),
                                  const SizedBox(height: 3),
                                  Text(
                                    AppFormatters.inr(cost),
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.dark,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      }),
                  ],
                ],
              ),
            ),

            // Hazri Section
            // Row(
            //   mainAxisAlignment: MainAxisAlignment.spaceBetween,
            //   children: [
            //     Expanded(
            //       child: Text(
            //         _showAllHazriDays
            //             ? 'HAZRI · ALL DAYS'
            //             : 'HAZRI · ${AppFormatters.mediumDate(_selectedDate)}',
            //         maxLines: 1,
            //         overflow: TextOverflow.ellipsis,
            //         style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.textMuted),
            //       ),
            //     ),
            //     Row(
            //       mainAxisSize: MainAxisSize.min,
            //       children: [
            //         TextButton(
            //           style: TextButton.styleFrom(
            //             visualDensity: VisualDensity.compact,
            //             padding: const EdgeInsets.symmetric(horizontal: 6),
            //           ),
            //           onPressed: () => _openManageAttendance(),
            //           child: const Text('Manage attendance', style: TextStyle(fontSize: 11.5)),
            //         ),
            //         TextButton(
            //           style: TextButton.styleFrom(
            //             visualDensity: VisualDensity.compact,
            //             padding: const EdgeInsets.symmetric(horizontal: 6),
            //           ),
            //           onPressed: () => setState(() => _hazriOpen = !_hazriOpen),
            //           child: Text(
            //             workers.isEmpty && activeLabourSource.isNotEmpty
            //                 ? '${activeLabourSource.length} staff/labour ${_hazriOpen ? '▴' : '▾'}'
            //                 : '$markedToday/${workers.length} marked ${_hazriOpen ? '▴' : '▾'}',
            //             style: const TextStyle(fontSize: 11.5),
            //           ),
            //         ),
            //       ],
            //     ),
            //   ],
            // ),

            // if (availableLabourDates.isNotEmpty) ...[
            //   SingleChildScrollView(
            //     scrollDirection: Axis.horizontal,
            //     child: Row(
            //       children: [
            //         Padding(
            //           padding: const EdgeInsets.only(right: 6, bottom: 6),
            //           child: ChoiceChip(
            //             label: Text('All days (${allLabour.length})'),
            //             selected: _showAllHazriDays,
            //             selectedColor: AppColors.dark,
            //             labelStyle: TextStyle(
            //               fontSize: 10.5,
            //               fontWeight: FontWeight.w700,
            //               color: _showAllHazriDays
            //                   ? Colors.white
            //                   : AppColors.textSecondary,
            //             ),
            //             onSelected: (_) =>
            //                 setState(() => _showAllHazriDays = true),
            //           ),
            //         ),
            //         ...availableLabourDates.take(8).map((d) {
            //           final sel = !_showAllHazriDays && d == _selectedDate;
            //           final count = allLabour
            //               .where((item) => AttendanceHelpers.labourItemDate(item) == d)
            //               .length;
            //           return Padding(
            //             padding: const EdgeInsets.only(right: 6, bottom: 6),
            //             child: ChoiceChip(
            //               label: Text('${AppFormatters.shortDate(d)} ($count)'),
            //               selected: sel,
            //               selectedColor: AppColors.dark,
            //               labelStyle: TextStyle(
            //                 fontSize: 10.5,
            //                 fontWeight: FontWeight.w700,
            //                 color: sel ? Colors.white : AppColors.textSecondary,
            //               ),
            //               onSelected: (_) {
            //                 setState(() {
            //                   _showAllHazriDays = false;
            //                   _selectedDate = d;
            //                   if (d.length >= 7) _month = d.substring(0, 7);
            //                 });
            //                 if (d.length >= 7) {
            //                   _ctrl.fetchLabourMonthlySalary(
            //                     _siteId,
            //                     month: d.substring(0, 7),
            //                   );
            //                 }
            //               },
            //             ),
            //           );
            //         }),
            //       ],
            //     ),
            //   ),
            // ],

            // if (activeLabourSource.isNotEmpty)
            // Container(
            //   margin: const EdgeInsets.only(top: 2, bottom: 8),
            //   padding: const EdgeInsets.all(4),
            //   decoration: BoxDecoration(
            //     color: const Color(0xFFF3F4F6),
            //     borderRadius: BorderRadius.circular(10),
            //   ),
            //   child: SegmentedBar<String>(
            //     value: effectiveCategoryFilter,
            //     onChanged: (v) => setState(() => _hazriCategoryFilter = v),
            //     options: [
            //       ('all', 'All (${staffLabourCount + workerLabourCount})'),
            //       if (staffLabourCount > 0) ('staff', 'Staff ($staffLabourCount)'),
            //       if (workerLabourCount > 0) ('labour', 'Labour ($workerLabourCount)'),
            //     ],
            //   ),
            // ),

            // if (_hazriOpen) ...[
            //   if (workers.isEmpty && filteredLabour.isEmpty)
            //     const PortalEmptyState(
            //       icon: Icons.person_add_alt_1_outlined,
            //       title: 'No workers yet',
            //       subtitle: 'Add staff or labour above to start marking hazri.',
            //     )
            //   else ...[
            //     if (filteredLabour.isNotEmpty) ...[
            //       Builder(builder: (_) {
            //         final filteredHeadcount = filteredLabour.fold<int>(
            //           0,
            //           (sum, item) =>
            //               sum + AttendanceHelpers.parseNum(item['headcount'], 1).toInt(),
            //         );
            //         final markedLabourItems = filteredLabour.where((item) =>
            //             _showAllHazriDays ||
            //             AttendanceHelpers.labourItemDate(item) == _selectedDate);
            //         final filteredTotalCost = markedLabourItems.fold<double>(
            //           0,
            //           (sum, item) => sum + AttendanceHelpers.labourItemCost(item),
            //         );
            //         final unmarkedLabourCount = _showAllHazriDays
            //             ? 0
            //             : filteredLabour
            //                 .where((item) =>
            //                     AttendanceHelpers.labourItemDate(item) != _selectedDate)
            //                 .length;
            //         final markAllLabourBusy = _ctrl.isAttendanceBusy(
            //           'mark_all_labour:$_siteId:$_selectedDate',
            //         );
            //         return Container(
            //           margin: const EdgeInsets.only(bottom: 10),
            //           padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            //           decoration: BoxDecoration(
            //             color: Colors.white,
            //             borderRadius: BorderRadius.circular(12),
            //             border: Border.all(color: AppColors.border),
            //           ),
            //           child: Row(
            //             mainAxisAlignment: MainAxisAlignment.spaceBetween,
            //             children: [
            //               Expanded(
            //                 child: Column(
            //                   crossAxisAlignment: CrossAxisAlignment.start,
            //                   children: [
            //                     Text(
            //                       '${filteredLabour.length} staff/labour · $filteredHeadcount headcount',
            //                       style: const TextStyle(
            //                         fontSize: 11.5,
            //                         fontWeight: FontWeight.w700,
            //                         color: AppColors.textSecondary,
            //                       ),
            //                     ),
            //                     Text(
            //                       'Total ${AppFormatters.inr(filteredTotalCost)}',
            //                       style: const TextStyle(
            //                         fontSize: 12,
            //                         fontWeight: FontWeight.w800,
            //                         color: AppColors.dark,
            //                       ),
            //                     ),
            //                   ],
            //                 ),
            //               ),
            //               if (!_showAllHazriDays && unmarkedLabourCount > 0)
            //                 ElevatedButton(
            //                   style: ElevatedButton.styleFrom(
            //                     backgroundColor: AppColors.success,
            //                     padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            //                   ),
            //                   onPressed: markAllLabourBusy
            //                       ? null
            //                       : () => _ctrl.markAllLabourPresent(
            //                             siteId: _siteId,
            //                             targetDate: _selectedDate,
            //                             items: filteredLabour,
            //                           ),
            //                   child: markAllLabourBusy
            //                       ? const SizedBox(
            //                           width: 14,
            //                           height: 14,
            //                           child: CircularProgressIndicator(
            //                             strokeWidth: 2,
            //                             valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            //                           ),
            //                         )
            //                       : const Text('Mark all', style: TextStyle(fontSize: 11)),
            //                 ),
            //             ],
            //           ),
            //         );
            //       }),
            //       ...filteredLabour.map(
            //         (item) => LabourHazriCard(
            //           ctrl: _ctrl,
            //           siteId: _siteId,
            //           siteName: (widget.site['name'] ?? 'Site').toString(),
            //           selectedDate: _selectedDate,
            //           item: item,
            //           showDateBadge: _showAllHazriDays ||
            //               AttendanceHelpers.labourItemDate(item) != _selectedDate,
            //           requireDateMatchForStatus: !_showAllHazriDays,
            //         ),
            //       ),
            //     ],
            //     if (workers.isNotEmpty) ...[
            //       Container(
            //         margin: const EdgeInsets.only(bottom: 10),
            //         padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            //         decoration: BoxDecoration(
            //           color: Colors.white,
            //           borderRadius: BorderRadius.circular(12),
            //           border: Border.all(color: AppColors.border),
            //         ),
            //         child: Row(
            //           children: [
            //             Expanded(
            //               child: Wrap(
            //                 spacing: 10,
            //                 children: [
            //                   Text('$fullCount present', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.success)),
            //                   Text('$halfCount half', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.warning)),
            //                   Text('$absentCount absent', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.error)),
            //                   Text('$unmarkedCount unmarked', style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
            //                 ],
            //               ),
            //             ),
            //             if (unmarkedCount > 0)
            //               Builder(builder: (_) {
            //                 final markAllWorkersBusy = _ctrl.isAttendanceBusy(
            //                   'mark_all_workers:$_siteId:$_selectedDate',
            //                 );
            //                 return ElevatedButton(
            //                   style: ElevatedButton.styleFrom(
            //                     backgroundColor: AppColors.success,
            //                     padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            //                   ),
            //                   onPressed: markAllWorkersBusy
            //                       ? null
            //                       : () => _ctrl.markAllPresent(
            //                             siteId: _siteId,
            //                             date: _selectedDate,
            //                             workerIds: workers.map((w) => w['id'].toString()).toList(),
            //                           ),
            //                   child: markAllWorkersBusy
            //                       ? const SizedBox(
            //                           width: 14,
            //                           height: 14,
            //                           child: CircularProgressIndicator(
            //                             strokeWidth: 2,
            //                             valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            //                           ),
            //                         )
            //                       : const Text('Mark all', style: TextStyle(fontSize: 11)),
            //                 );
            //               })
            //             else
            //               const Text('All marked', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.success)),
            //           ],
            //         ),
            //       ),
            //       ...workers.map((w) {
            //         final wid = w['id'].toString();
            //         final uid = (w['userId'] ?? '').toString();
            //         final rec = dayMap[wid] ?? (uid.isNotEmpty ? dayMap[uid] : null);
            //         return HiredWorkerHazriCard(
            //           ctrl: _ctrl,
            //           siteId: _siteId,
            //           selectedDate: _selectedDate,
            //           worker: w,
            //           record: rec,
            //           onOpenPayments: () => _openWorkerPaymentsSheet(w),
            //         );
            //       }),
            //     ],
            //   ],
            // ],
          ],
        ),
      );
    });
  }

  Widget _summaryMetric(String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: AppColors.dark,
            ),
          ),
        ],
      ),
    );
  }
}
