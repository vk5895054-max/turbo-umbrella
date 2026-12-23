import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/portal_widgets.dart';
import 'projects_controller.dart';

class AttendanceHelpers {
  AttendanceHelpers._();

  static double parseNum(dynamic value, [double fallback = 0]) {
    if (value is num) return value.toDouble();
    return double.tryParse((value ?? '').toString()) ?? fallback;
  }

  static String labourItemDate(Map<String, dynamic> item) {
    final raw = (item['date'] ?? '').toString();
    return raw.length >= 10 ? raw.substring(0, 10) : raw;
  }

  static double labourItemCost(Map<String, dynamic> item) {
    final totalCost = parseNum(item['totalCost'], -1);
    if (totalCost >= 0) return totalCost;
    final headcount = parseNum(item['headcount'], 1);
    final dailyWage = parseNum(item['dailyWage']);
    final otHours = parseNum(item['overtimeHours']);
    final otRate = parseNum(item['overtimeRate']);
    return (headcount * dailyWage) + (otHours * otRate);
  }

  static bool isStaffCategory(Map<String, dynamic> item) {
    final kind = (item['kind'] ?? '').toString().trim().toLowerCase();
    if (kind == 'staff') return true;
    if (kind == 'labour' || kind == 'labor') return false;
    final c = (item['category'] ?? '').toString().trim().toLowerCase();
    return c == 'staff' || c.startsWith('staff ') || c.contains('staff');
  }

  static String labourDisplayName(Map<String, dynamic> item) {
    final name = (item['name'] ?? item['workerName'] ?? '').toString().trim();
    if (name.isNotEmpty) return name;
    final remarks = (item['remarks'] ?? '').toString().trim();
    if (remarks.isNotEmpty) return remarks;
    final cat = (item['category'] ?? 'Labour').toString().trim();
    return cat.isNotEmpty ? cat : 'Labour';
  }

  static String? localStatusFromLabourItem(
    Map<String, dynamic> item, {
    required String selectedDate,
    bool requireDateMatch = true,
  }) {
    final itemDate = labourItemDate(item);
    if (requireDateMatch && itemDate != selectedDate) return null;
    final rawStatus = (item['status'] ?? 'full_day').toString().toLowerCase();
    if (rawStatus == 'absent') return 'absent';
    if (rawStatus == 'half_day' || rawStatus == 'half') return 'half';
    return 'full';
  }
}

class AttendanceStatusButton extends StatelessWidget {
  final String label;
  final bool selected;
  final Color activeColor;
  final bool loading;
  final bool disabled;
  final VoidCallback onTap;

  const AttendanceStatusButton({
    super.key,
    required this.label,
    required this.selected,
    required this.activeColor,
    this.loading = false,
    this.disabled = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final spinnerColor = selected ? Colors.white : activeColor;
    return Expanded(
      child: GestureDetector(
        onTap: (loading || disabled) ? null : onTap,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 120),
          opacity: (disabled && !loading) ? 0.55 : 1.0,
          child: Container(
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? activeColor : const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(8),
            ),
            child: loading
                ? SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(spinnerColor),
                    ),
                  )
                : Text(
                    label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : AppColors.textSecondary,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class LabourHazriCard extends StatelessWidget {
  final ProjectsController ctrl;
  final String siteId;
  final String siteName;
  final String selectedDate;
  final Map<String, dynamic> item;
  final bool showDateBadge;
  final bool compact;
  final bool allowMarkAttendance;
  final bool requireDateMatchForStatus;

  const LabourHazriCard({
    super.key,
    required this.ctrl,
    required this.siteId,
    this.siteName = 'Site',
    required this.selectedDate,
    required this.item,
    this.showDateBadge = false,
    this.compact = false,
    this.allowMarkAttendance = true,
    this.requireDateMatchForStatus = true,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final name = AttendanceHelpers.labourDisplayName(item);
      final category = (item['category'] ?? 'Labour').toString();
      final isStaff = AttendanceHelpers.isStaffCategory(item);
      final employer = (item['employer'] ?? 'company').toString();
      final contractor = (item['contractor'] ?? '').toString().trim();
      final employerLabel = employer == 'subcontractor'
          ? (contractor.isNotEmpty ? contractor : 'Sub-contractor')
          : 'Company';
      final accentColor = isStaff ? AppColors.primary : AppColors.warning;
      final headcount = AttendanceHelpers.parseNum(
        item['headcount'],
        1,
      ).toInt();
      final dailyWage = AttendanceHelpers.parseNum(item['dailyWage']);
      final otHours = AttendanceHelpers.parseNum(item['overtimeHours']);
      final totalCost = AttendanceHelpers.labourItemCost(item);
      final itemDate = AttendanceHelpers.labourItemDate(item);
      final isForSelectedDate =
          !requireDateMatchForStatus || itemDate == selectedDate;
      final dateText = itemDate.isNotEmpty
          ? AppFormatters.shortDate(itemDate)
          : '';
      final activeMonth = selectedDate.length >= 7
          ? selectedDate.substring(0, 7)
          : AppFormatters.currentMonthIso();

      final salaryInfo = ctrl.labourSalaryForItem(siteId, activeMonth, item);
      final monthlySalary = AttendanceHelpers.parseNum(
        salaryInfo?['monthlySalary'],
        dailyWage * 30 * headcount,
      );
      final payableSalary = AttendanceHelpers.parseNum(
        salaryInfo?['payableSalary'],
        monthlySalary,
      );
      final takenThisMonth = AttendanceHelpers.parseNum(salaryInfo?['taken']);
      final finalPaidThisMonth = AttendanceHelpers.parseNum(
        salaryInfo?['finalPaid'],
      );
      final leftThisMonth = salaryInfo != null
          ? AttendanceHelpers.parseNum(salaryInfo['left'])
          : (payableSalary - takenThisMonth - finalPaidThisMonth);

      final genderRaw = (salaryInfo?['gender'] ?? item['gender'] ?? '')
          .toString()
          .trim();
      final genderLabel = genderRaw.isEmpty
          ? null
          : '${genderRaw[0].toUpperCase()}${genderRaw.substring(1).toLowerCase()}';

      final st = AttendanceHelpers.localStatusFromLabourItem(
        item,
        selectedDate: selectedDate,
        requireDateMatch: requireDateMatchForStatus && allowMarkAttendance,
      );

      final statusLabel = st == null
          ? 'Not marked'
          : st == 'full'
          ? 'Present'
          : st == 'half'
          ? 'Half day'
          : 'Absent';
      final statusColor = st == null
          ? AppColors.textMuted
          : st == 'full'
          ? AppColors.success
          : st == 'half'
          ? AppColors.warning
          : AppColors.error;

      final baseKey = ctrl.labourBusyBaseKey(item);
      final fullBusy = ctrl.isAttendanceBusy('$baseKey:full');
      final halfBusy = ctrl.isAttendanceBusy('$baseKey:half');
      final absentBusy = ctrl.isAttendanceBusy('$baseKey:absent');
      final otBusy = ctrl.isAttendanceBusy('$baseKey:ot');
      final anyBusy = ctrl.isAttendancePrefixBusy('$baseKey:');
      final markDate = requireDateMatchForStatus ? selectedDate : itemDate;

      return Container(
        margin: EdgeInsets.only(bottom: compact ? 6 : 10),
        padding: EdgeInsets.all(compact ? 10 : 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(compact ? 10 : 14),
          border: Border.all(
            color: st == 'absent'
                ? AppColors.error.withValues(alpha: 0.4)
                : AppColors.border,
          ),
        ),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: compact ? 16 : 17,
                  backgroundColor: accentColor.withValues(alpha: 0.12),
                  child: Text(
                    AppFormatters.initials(name),
                    style: TextStyle(
                      fontSize: compact ? 10 : 10.5,
                      fontWeight: FontWeight.w800,
                      color: accentColor,
                    ),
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
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: compact ? 12.5 : 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          StatusPill.tone(
                            isStaff ? 'STAFF' : 'LABOUR',
                            isStaff ? 'blue' : 'amber',
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [
                          category,
                          employerLabel,
                          if (headcount > 1) '$headcount workers',
                          if (otHours > 0 &&
                              (isForSelectedDate || !allowMarkAttendance))
                            '${otHours == otHours.roundToDouble() ? otHours.toInt() : otHours}h OT',
                          if (showDateBadge && dateText.isNotEmpty) dateText,
                        ].join(' · '),
                        style: TextStyle(
                          fontSize: compact ? 10 : 10.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        [
                          if (genderLabel != null) genderLabel,
                          '${AppFormatters.inr(dailyWage)}/day',
                          '${AppFormatters.inr(monthlySalary)}/month',
                        ].join(' · '),
                        style: TextStyle(
                          fontSize: compact ? 10 : 10.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      AppFormatters.inr(st == null ? 0 : totalCost),
                      style: TextStyle(
                        fontSize: compact ? 12 : 12.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.dark,
                      ),
                    ),
                    Text(
                      statusLabel,
                      style: TextStyle(
                        fontSize: compact ? 9 : 10,
                        fontWeight: FontWeight.w600,
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (allowMarkAttendance) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  AttendanceStatusButton(
                    label: 'Full day',
                    selected: st == 'full',
                    activeColor: AppColors.success,
                    loading: fullBusy,
                    disabled: anyBusy,
                    onTap: () => ctrl.markLabourAttendance(
                      siteId: siteId,
                      item: item,
                      targetDate: markDate,
                      status: 'full',
                    ),
                  ),
                  const SizedBox(width: 4),
                  AttendanceStatusButton(
                    label: 'Half day',
                    selected: st == 'half',
                    activeColor: AppColors.warning,
                    loading: halfBusy,
                    disabled: anyBusy,
                    onTap: () => ctrl.markLabourAttendance(
                      siteId: siteId,
                      item: item,
                      targetDate: markDate,
                      status: 'half',
                    ),
                  ),
                  const SizedBox(width: 4),
                  AttendanceStatusButton(
                    label: 'Absent',
                    selected: st == 'absent',
                    activeColor: AppColors.error,
                    loading: absentBusy,
                    disabled: anyBusy,
                    onTap: () => ctrl.markLabourAttendance(
                      siteId: siteId,
                      item: item,
                      targetDate: markDate,
                      status: 'absent',
                    ),
                  ),
                ],
              ),
              if (isForSelectedDate && st != null && st != 'absent') ...[
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Overtime',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.remove_circle_outline,
                            size: 19,
                          ),
                          visualDensity: VisualDensity.compact,
                          onPressed: anyBusy
                              ? null
                              : () => ctrl.adjustLabourOvertime(
                                  siteId: siteId,
                                  item: item,
                                  targetDate: markDate,
                                  delta: -1,
                                ),
                        ),
                        if (otBusy)
                          const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        else
                          Text(
                            '${otHours == otHours.roundToDouble() ? otHours.toInt() : otHours}h',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline, size: 19),
                          visualDensity: VisualDensity.compact,
                          onPressed: anyBusy
                              ? null
                              : () => ctrl.adjustLabourOvertime(
                                  siteId: siteId,
                                  item: item,
                                  targetDate: markDate,
                                  delta: 1,
                                ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Took ${AppFormatters.inr(takenThisMonth)} this month',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      '${AppFormatters.inr(leftThisMonth)} left',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: leftThisMonth < 0
                            ? AppColors.error
                            : AppColors.dark,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => showLabourPaymentsSheet(
                    context,
                    ctrl: ctrl,
                    siteId: siteId,
                    siteName: siteName,
                    month: activeMonth,
                    item: item,
                  ),
                  icon: const Icon(
                    Icons.account_balance_wallet_outlined,
                    size: 16,
                  ),
                  label: const Text(
                    'Payments & advances',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    });
  }
}

void showLabourPaymentsSheet(
  BuildContext context, {
  required ProjectsController ctrl,
  required String siteId,
  required String siteName,
  required String month,
  required Map<String, dynamic> item,
}) {
  final amtCtrl = TextEditingController();
  final noteCtrl = TextEditingController();
  var kind = 'advance';
  var submitting = false;
  String? deletingId;

  ctrl.fetchLabourMonthlySalary(siteId, month: month);

  final fallbackName = AttendanceHelpers.labourDisplayName(item);
  final fallbackCategory = (item['category'] ?? 'Labour').toString();
  final fallbackWage = AttendanceHelpers.parseNum(item['dailyWage']);
  final fallbackHeadcount = AttendanceHelpers.parseNum(
    item['headcount'],
    1,
  ).toInt();
  final workerKey = ctrl.labourItemIdentity(item);

  Widget payBox(String label, String val, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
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
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              val,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  showPortalSheet(
    context,
    title: fallbackName,
    subtitle: '$siteName · ${AppFormatters.monthLongYear(month)}',
    builder: (ctx) => StatefulBuilder(
      builder: (_, setS) => Obx(() {
        final salaryInfo = ctrl.labourSalaryForItem(siteId, month, item);
        final dailyWage = AttendanceHelpers.parseNum(
          salaryInfo?['dailyWage'],
          fallbackWage,
        );
        final headcount = AttendanceHelpers.parseNum(
          salaryInfo?['headcount'],
          fallbackHeadcount.toDouble(),
        ).toInt();
        final monthlySalary = AttendanceHelpers.parseNum(
          salaryInfo?['monthlySalary'],
          dailyWage * 30 * headcount,
        );
        final payableSalary = AttendanceHelpers.parseNum(
          salaryInfo?['payableSalary'],
          monthlySalary,
        );
        final earnedWages = AttendanceHelpers.parseNum(
          salaryInfo?['earnedWages'],
        );
        final presentDays = (salaryInfo?['presentDays'] as num?)?.toInt() ?? 0;
        final taken = AttendanceHelpers.parseNum(salaryInfo?['taken']);
        final left = salaryInfo != null
            ? AttendanceHelpers.parseNum(salaryInfo['left'])
            : payableSalary;
        final rawPayments = salaryInfo?['payments'];
        final allPay = rawPayments is List
            ? rawPayments
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList()
            : <Map<String, dynamic>>[];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                payBox(
                  'Wages',
                  AppFormatters.inr(payableSalary),
                  AppColors.dark,
                ),
                const SizedBox(width: 6),
                payBox('Taken', AppFormatters.inr(taken), AppColors.warning),
                const SizedBox(width: 6),
                payBox(
                  'Left',
                  AppFormatters.inr(left),
                  left < 0 ? AppColors.error : AppColors.success,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${AppFormatters.inr(dailyWage)}/day · ${AppFormatters.inr(monthlySalary)}/month · Earned ${AppFormatters.inr(earnedWages)} ($presentDays present)',
              style: const TextStyle(
                fontSize: 10.5,
                color: AppColors.textMuted,
              ),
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
                      hintText: '0',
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
                      onPressed: submitting
                          ? null
                          : () async {
                              final amt =
                                  int.tryParse(amtCtrl.text.trim()) ?? 0;
                              if (amt <= 0) return;
                              setS(() => submitting = true);
                              final note = noteCtrl.text.trim();
                              amtCtrl.clear();
                              noteCtrl.clear();
                              await ctrl.addLabourPayment(siteId, month, {
                                'workerKey': workerKey,
                                'workerName': fallbackName,
                                'category': fallbackCategory,
                                'kind': kind,
                                'amount': amt,
                                'date': AppFormatters.todayIso(),
                                if (note.isNotEmpty) 'note': note,
                              });
                              if (ctx.mounted) setS(() => submitting = false);
                            },
                      child: submitting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              'Record ${kind == 'final' ? 'final payment' : kind}',
                            ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'PAYMENT HISTORY',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textMuted,
                  ),
                ),
                Text(
                  '${allPay.length}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (allPay.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Center(
                  child: Text(
                    'No advances or payments yet.',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                ),
              )
            else
              ...allPay.map((p) {
                final pid = p['id'].toString();
                final isDeleting = deletingId == pid;
                return ListTile(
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
                      if (isDeleting)
                        const Padding(
                          padding: EdgeInsets.all(10),
                          child: SizedBox(
                            width: 15,
                            height: 15,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      else
                        IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            size: 17,
                            color: AppColors.error,
                          ),
                          onPressed: () async {
                            setS(() => deletingId = pid);
                            await ctrl.deleteLabourPayment(siteId, month, pid);
                            if (ctx.mounted) setS(() => deletingId = null);
                          },
                        ),
                    ],
                  ),
                );
              }),
            const SizedBox(height: 8),
            const Center(
              child: Text(
                'Full payment history · final payment due on settlement',
                style: TextStyle(fontSize: 10.5, color: AppColors.textMuted),
              ),
            ),
          ],
        );
      }),
    ),
  );
}

class HiredWorkerHazriCard extends StatelessWidget {
  final ProjectsController ctrl;
  final String siteId;
  final String selectedDate;
  final Map<String, dynamic> worker;
  final Map<String, dynamic>? record;
  final VoidCallback onOpenPayments;

  const HiredWorkerHazriCard({
    super.key,
    required this.ctrl,
    required this.siteId,
    required this.selectedDate,
    required this.worker,
    required this.record,
    required this.onOpenPayments,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final wid = worker['id'].toString();
      final st = record?['status']?.toString();
      final ot = (record?['otHours'] as num?)?.toInt() ?? 0;
      final dayWage = record == null
          ? 0
          : AppFormatters.calcDayWage(
              dailyRate: (worker['dailyRate'] as num?) ?? 500,
              status: st ?? 'full',
              otHours: ot,
            );

      final fullBusy = ctrl.isAttendanceBusy('worker:$wid:full');
      final halfBusy = ctrl.isAttendanceBusy('worker:$wid:half');
      final absentBusy = ctrl.isAttendanceBusy('worker:$wid:absent');
      final otBusy = ctrl.isAttendanceBusy('worker:$wid:ot');
      final anyBusy = ctrl.isAttendancePrefixBusy('worker:$wid:');

      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: st == 'absent'
                ? AppColors.error.withValues(alpha: 0.4)
                : AppColors.border,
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
                    AppFormatters.initials((worker['name'] ?? '').toString()),
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.dark,
                    ),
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
                              (worker['name'] ?? '').toString(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          StatusPill.tone(
                            (worker['kind'] ?? 'labour').toString(),
                            worker['kind'] == 'staff' ? 'blue' : 'amber',
                          ),
                        ],
                      ),
                      Text(
                        '${worker['role']} · ${worker['contractor'] ?? 'Company'} · ${AppFormatters.inr((worker['dailyRate'] as num?) ?? 500)}/day',
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      AppFormatters.inr(dayWage),
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      st == null
                          ? 'Not marked'
                          : st == 'full'
                          ? 'Present'
                          : st == 'half'
                          ? 'Half day'
                          : 'Absent',
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                AttendanceStatusButton(
                  label: 'Full day',
                  selected: st == 'full',
                  activeColor: AppColors.success,
                  loading: fullBusy,
                  disabled: anyBusy,
                  onTap: () => ctrl.markAttendance(
                    siteId: siteId,
                    date: selectedDate,
                    workerId: wid,
                    status: 'full',
                  ),
                ),
                const SizedBox(width: 4),
                AttendanceStatusButton(
                  label: 'Half day',
                  selected: st == 'half',
                  activeColor: AppColors.warning,
                  loading: halfBusy,
                  disabled: anyBusy,
                  onTap: () => ctrl.markAttendance(
                    siteId: siteId,
                    date: selectedDate,
                    workerId: wid,
                    status: 'half',
                  ),
                ),
                const SizedBox(width: 4),
                AttendanceStatusButton(
                  label: 'Absent',
                  selected: st == 'absent',
                  activeColor: AppColors.error,
                  loading: absentBusy,
                  disabled: anyBusy,
                  onTap: () => ctrl.markAttendance(
                    siteId: siteId,
                    date: selectedDate,
                    workerId: wid,
                    status: 'absent',
                  ),
                ),
              ],
            ),
            if (record != null && st != 'absent') ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Overtime',
                    style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline, size: 19),
                        visualDensity: VisualDensity.compact,
                        onPressed: anyBusy
                            ? null
                            : () => ctrl.adjustOvertime(
                                siteId: siteId,
                                date: selectedDate,
                                workerId: wid,
                                delta: -1,
                              ),
                      ),
                      if (otBusy)
                        const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else
                        Text(
                          '${ot}h',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline, size: 19),
                        visualDensity: VisualDensity.compact,
                        onPressed: anyBusy
                            ? null
                            : () => ctrl.adjustOvertime(
                                siteId: siteId,
                                date: selectedDate,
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
                onPressed: onOpenPayments,
                icon: const Icon(Icons.payments_outlined, size: 16),
                label: const Text(
                  'Payments & advances',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}
