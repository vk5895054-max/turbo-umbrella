import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/portal_widgets.dart';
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
  String _summaryFilter = 'all'; // all | present | absent | half | ot
  bool _calendarOpen = false;
  bool _summaryOpen = false;
  bool _hazriOpen = true;

  final _ctrl = Get.find<ProjectsController>();

  String get _siteId => widget.site['id'].toString();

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
    final rateCtrl = TextEditingController(text: kind == 'staff' ? '1800' : '600');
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
                hintText: kind == 'staff' ? 'e.g. Priya Sharma' : 'e.g. Ramesh Yadav',
              ),
            ),
            const SizedBox(height: 10),
            const Text('Gender', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
            const SizedBox(height: 4),
            SegmentedBar<String>(
              value: gender,
              onChanged: (v) => setS(() => gender = v),
              options: const [('male', 'Male'), ('female', 'Female'), ('other', 'Other')],
            ),
            const SizedBox(height: 10),
            const Text('Payment', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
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
                labelText: payMode == 'monthly' ? 'Monthly salary (₹)' : 'Daily rate (₹)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: roleCtrl,
              decoration: InputDecoration(
                labelText: kind == 'staff' ? 'Role (optional)' : 'Trade (optional)',
                hintText: kind == 'staff' ? 'Site engineer, supervisor…' : 'Mason, painter, helper…',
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
                    'role': roleCtrl.text.trim().isEmpty
                        ? (kind == 'staff' ? 'Staff' : 'Labour')
                        : roleCtrl.text.trim(),
                    if (_employer == 'subcontractor')
                      'contractor': contractorCtrl.text.trim().isEmpty
                          ? 'Unassigned'
                          : contractorCtrl.text.trim(),
                    'dailyRate': payMode == 'monthly' ? (rate / 30).round().clamp(1, rate) : rate,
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
      subtitle: '${widget.site['name']} · ${AppFormatters.monthLongYear(_month)}',
      builder: (ctx) => StatefulBuilder(
        builder: (_, setS) => Obx(() {
          final summary = _ctrl.workerAttendanceSummary(
            siteId: _siteId,
            worker: worker,
            startDate: '$_month-01',
            endDate: '$_month-31',
          );
          final earned = summary['earned'] ?? 0;
          final allPay = (_ctrl.paymentsBySite[_siteId] ?? [])
              .where((p) => p['workerId'].toString() == wid)
              .toList()
            ..sort((a, b) => (b['date'] ?? '').toString().compareTo((a['date'] ?? '').toString()));
          final monthPay = allPay.where((p) => (p['date'] ?? '').toString().startsWith(_month)).toList();
          final taken = monthPay
              .where((p) => p['kind'] == 'advance' || p['kind'] == 'kharchi')
              .fold<int>(0, (s, p) => s + ((p['amount'] as num?)?.toInt() ?? 0));
          final finalPaid = monthPay
              .where((p) => p['kind'] == 'final')
              .fold<int>(0, (s, p) => s + ((p['amount'] as num?)?.toInt() ?? 0));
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
                  _payBox('Left', AppFormatters.inr(left), left < 0 ? AppColors.error : AppColors.success),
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
                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 8),
                    SegmentedBar<String>(
                      value: kind,
                      onChanged: (v) => setS(() => kind = v),
                      options: const [('advance', 'Advance'), ('kharchi', 'Kharchi'), ('final', 'Final')],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: amtCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Amount (₹)', isDense: true),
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
                        child: Text('Record ${kind == 'final' ? 'final payment' : kind}'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'PAYMENT HISTORY (${allPay.length})',
                style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: AppColors.textMuted),
              ),
              const SizedBox(height: 6),
              if (allPay.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Center(
                    child: Text('No advances or payments yet.', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                  ),
                )
              else
                ...allPay.map((p) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        p['kind'] == 'advance'
                            ? 'Advance (peshgi)'
                            : p['kind'] == 'kharchi'
                                ? 'Kharchi'
                                : 'Final payment',
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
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
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 17, color: AppColors.error),
                            onPressed: () => _ctrl.deleteWorkerPayment(_siteId, p['id'].toString()),
                          ),
                        ],
                      ),
                    )),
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
            Text(label.toUpperCase(), style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: AppColors.textMuted)),
            const SizedBox(height: 2),
            Text(val, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final allWorkers = _ctrl.workersBySite[_siteId] ?? [];
      final att = _ctrl.attendanceBySite[_siteId] ?? {};
      final payments = _ctrl.paymentsBySite[_siteId] ?? [];

      final contractors = allWorkers
          .where((w) => w['employer'] == 'subcontractor')
          .map((w) => (w['contractor'] ?? 'Unassigned').toString())
          .toSet()
          .toList();
      final effectiveContractor =
          contractors.contains(_contractorFilter) ? _contractorFilter : 'all';

      final workers = allWorkers.where((w) {
        if (w['employer'] != _employer) return false;
        if (_employer == 'subcontractor' &&
            effectiveContractor != 'all' &&
            (w['contractor'] ?? 'Unassigned').toString() != effectiveContractor) {
          return false;
        }
        return true;
      }).toList();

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
          (p) => p['workerId'].toString() == wid && (p['date'] ?? '').toString().startsWith(_month),
        );
        final adv = wPays
            .where((p) => p['kind'] == 'advance' || p['kind'] == 'kharchi')
            .fold<int>(0, (s, p) => s + ((p['amount'] as num?)?.toInt() ?? 0));
        final fin = wPays
            .where((p) => p['kind'] == 'final')
            .fold<int>(0, (s, p) => s + ((p['amount'] as num?)?.toInt() ?? 0));
        totalTaken += adv;
        totalLeft += (earned - adv - fin).clamp(0, 1 << 30);

        final rec = dayMap[wid];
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

      final summaryRows = workers
          .map((w) => (
                w,
                _ctrl.workerAttendanceSummary(
                  siteId: _siteId,
                  worker: w,
                  startDate: monthStart,
                  endDate: monthEnd,
                ),
              ))
          .where((pair) {
        final s = pair.$2;
        return switch (_summaryFilter) {
          'present' => (s['present'] ?? 0) > 0,
          'absent' => (s['absent'] ?? 0) > 0,
          'half' => (s['half'] ?? 0) > 0,
          'ot' => (s['otHours'] ?? 0) > 0,
          _ => true,
        };
      }).toList();

      final calCells = _calendarCells(_month);

      return ListView(
        padding: const EdgeInsets.all(14),
        children: [
          SectionCard(
            title: 'Attendance',
            hint: '${widget.site['name']} · ${_employer == 'company' ? 'Company staff & labour' : 'Subcontractor staff & labour'}',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SegmentedBar<String>(
                  value: _employer,
                  onChanged: (v) => setState(() => _employer = v),
                  options: const [
                    ('company', 'Company'),
                    ('subcontractor', 'Sub-contractor'),
                  ],
                ),
                if (_employer == 'subcontractor' && contractors.isNotEmpty) ...[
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
                              color: sel ? Colors.white : AppColors.textSecondary,
                            ),
                            onSelected: (_) => setState(() => _contractorFilter = c),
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
                        label: const Text('Add staff', style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.dark),
                        onPressed: () => _openAddWorkerSheet('labour'),
                        icon: const Icon(Icons.add_rounded, size: 17),
                        label: const Text('Add labour', style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Divider(height: 1),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _summaryMetric('This month', AppFormatters.compactInr(totalEarned)),
                    _summaryMetric('Peshgi taken', AppFormatters.compactInr(totalTaken)),
                    _summaryMetric('Left to pay', AppFormatters.compactInr(totalLeft)),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '$presentToday/${workers.length} present on ${AppFormatters.shortDate(_selectedDate)} · $markedToday marked',
                  style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                ),
              ],
            ),
          ),

          // Calendar & Worker Summary
          SectionCard(
            title: '${AppFormatters.monthLongYear(_month)} calendar',
            hint: '${workers.length} workers · tap a day for hazri',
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
                  },
                ),
                IconButton(
                  icon: Icon(_calendarOpen ? Icons.expand_less : Icons.expand_more, size: 20),
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setState(() => _calendarOpen = !_calendarOpen),
                ),
              ],
            ),
            child: Column(
              children: [
                if (_calendarOpen) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: const ['S', 'M', 'T', 'W', 'T', 'F', 'S']
                        .map((d) => Text(
                              d,
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.textMuted),
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 6),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: calCells.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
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
                        final rec = dayAtt[w['id'].toString()];
                        if (rec != null) {
                          dMarked++;
                          if (rec['status'] != 'absent') dPresent++;
                        }
                      }
                      final selected = d == _selectedDate;
                      return GestureDetector(
                        onTap: () => setState(() => _selectedDate = d),
                        child: Container(
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.dark
                                : dMarked > 0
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
                                  color: selected ? Colors.white : AppColors.dark,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Container(
                                width: 5,
                                height: 5,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: dMarked == 0
                                      ? Colors.transparent
                                      : dPresent == dMarked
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
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF9FAFB),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Selected ${AppFormatters.shortDate(_selectedDate)}',
                            style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                          ),
                          const Text(
                            'Show calendar ▾',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                InkWell(
                  onTap: () => setState(() => _summaryOpen = !_summaryOpen),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'WORKER SUMMARY · ${summaryRows.length}',
                          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.textMuted),
                        ),
                        Text(
                          _summaryOpen ? 'Hide ▴' : 'Show ▾',
                          style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_summaryOpen) ...[
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ('all', 'All'),
                        ('present', 'Present'),
                        ('absent', 'Absent'),
                        ('half', 'Half'),
                        ('ot', 'Overtime'),
                      ].map((f) {
                        final sel = _summaryFilter == f.$1;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(f.$2),
                            selected: sel,
                            onSelected: (_) => setState(() => _summaryFilter = f.$1),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 6),
                  ...summaryRows.map((pair) {
                    final w = pair.$1;
                    final s = pair.$2;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text((w['name'] ?? '').toString(),
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                                Text((w['role'] ?? '').toString(),
                                    style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
                              ],
                            ),
                          ),
                          Text('${s['present']}/${s['half']}/${s['absent']}',
                              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                          const SizedBox(width: 10),
                          Text('${s['otHours']}h',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.warning)),
                          const SizedBox(width: 10),
                          Text(AppFormatters.inr(s['earned'] ?? 0),
                              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
                        ],
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),

          // Hazri Section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'HAZRI · ${AppFormatters.mediumDate(_selectedDate)}',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.textMuted),
              ),
              TextButton(
                onPressed: () => setState(() => _hazriOpen = !_hazriOpen),
                child: Text('$markedToday/${workers.length} marked ${_hazriOpen ? '▴' : '▾'}'),
              ),
            ],
          ),
          if (_hazriOpen) ...[
            if (workers.isEmpty)
              const PortalEmptyState(
                icon: Icons.person_add_alt_1_outlined,
                title: 'No workers yet',
                subtitle: 'Add staff or labour above to start marking hazri.',
              )
            else ...[
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 10,
                        children: [
                          Text('$fullCount present', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.success)),
                          Text('$halfCount half', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.warning)),
                          Text('$absentCount absent', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.error)),
                          Text('$unmarkedCount unmarked', style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                        ],
                      ),
                    ),
                    if (unmarkedCount > 0)
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.success,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        ),
                        onPressed: () => _ctrl.markAllPresent(
                          siteId: _siteId,
                          date: _selectedDate,
                          workerIds: workers.map((w) => w['id'].toString()).toList(),
                        ),
                        child: const Text('Mark all', style: TextStyle(fontSize: 11)),
                      )
                    else
                      const Text('All marked', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.success)),
                  ],
                ),
              ),
              ...workers.map((w) {
                final wid = w['id'].toString();
                final rec = dayMap[wid];
                final st = rec?['status']?.toString();
                final ot = (rec?['otHours'] as num?)?.toInt() ?? 0;
                final dayWage = rec == null
                    ? 0
                    : AppFormatters.calcDayWage(
                        dailyRate: (w['dailyRate'] as num?) ?? 500,
                        status: st ?? 'full',
                        otHours: ot,
                      );

                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: st == 'absent' ? AppColors.error.withValues(alpha: 0.4) : AppColors.border,
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 17,
                            backgroundColor: const Color(0xFFF3F4F6),
                            child: Text(
                              AppFormatters.initials((w['name'] ?? '').toString()),
                              style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: AppColors.dark),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        (w['name'] ?? '').toString(),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    StatusPill.tone(
                                      (w['kind'] ?? 'labour').toString(),
                                      w['kind'] == 'staff' ? 'blue' : 'amber',
                                    ),
                                  ],
                                ),
                                Text(
                                  '${w['role']} · ${w['contractor'] ?? 'Company'} · ${AppFormatters.inr((w['dailyRate'] as num?) ?? 500)}/day',
                                  style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(AppFormatters.inr(dayWage),
                                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
                              Text(
                                st == null
                                    ? 'Not marked'
                                    : st == 'full'
                                        ? 'Present'
                                        : st == 'half'
                                            ? 'Half day'
                                            : 'Absent',
                                style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _hazriBtn(wid, 'full', 'Full day', st == 'full', AppColors.success),
                          const SizedBox(width: 4),
                          _hazriBtn(wid, 'half', 'Half day', st == 'half', AppColors.warning),
                          const SizedBox(width: 4),
                          _hazriBtn(wid, 'absent', 'Absent', st == 'absent', AppColors.error),
                        ],
                      ),
                      if (rec != null && st != 'absent') ...[
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Overtime', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                            Row(
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.remove_circle_outline, size: 19),
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => _ctrl.adjustOvertime(
                                    siteId: _siteId,
                                    date: _selectedDate,
                                    workerId: wid,
                                    delta: -1,
                                  ),
                                ),
                                Text('${ot}h', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                                IconButton(
                                  icon: const Icon(Icons.add_circle_outline, size: 19),
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => _ctrl.adjustOvertime(
                                    siteId: _siteId,
                                    date: _selectedDate,
                                    workerId: wid,
                                    delta: 1,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                      const Divider(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => _openWorkerPaymentsSheet(w),
                          icon: const Icon(Icons.payments_outlined, size: 16),
                          label: const Text('Payments & advances', style: TextStyle(fontSize: 12)),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ],
        ],
      );
    });
  }

  Widget _summaryMetric(String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Text(label.toUpperCase(), style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: AppColors.textMuted)),
          const SizedBox(height: 3),
          Text(value, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.dark)),
        ],
      ),
    );
  }

  Widget _hazriBtn(String wid, String value, String label, bool selected, Color activeColor) {
    return Expanded(
      child: GestureDetector(
        onTap: () => _ctrl.markAttendance(
          siteId: _siteId,
          date: _selectedDate,
          workerId: wid,
          status: value,
        ),
        child: Container(
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? activeColor : const Color(0xFFF3F4F6),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
