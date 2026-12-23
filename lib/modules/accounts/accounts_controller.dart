import 'package:get/get.dart';

import '../../core/utils/formatters.dart';
import '../projects/attendance_widgets.dart';
import '../projects/projects_controller.dart';

class AccountsController extends GetxController {
  ProjectsController get projCtrl => Get.find<ProjectsController>();

  final selectedSiteId = 'all'.obs;
  final selectedTab =
      0.obs; // 0: Cashbook, 1: Attendance, 2: Inventory, 3: Fleet

  // Cashbook filters
  final cashMonth = 'all'.obs;
  final cashKindFilter = 'all'.obs; // all | income | expense | transfer
  final cashMethodFilter = 'all'.obs; // all | cash | bank | upi | cheque
  final cashReviewFilter = 'all'.obs; // all | checked | note | corrected
  final cashSearch = ''.obs;
  final cashFromDate = ''.obs;
  final cashToDate = ''.obs;
  final partySearch = ''.obs;

  // Attendance wage report filters
  final wagePeriod = 'month'.obs; // day | month | year
  final wageAnchorDate = AppFormatters.todayIso().obs;
  // Which attendance group is shown: company | subcontractor
  final attendanceEmployer = 'company'.obs;

  // Inventory cost filters
  final invMonth = 'all'.obs;
  final billFilter = 'all'.obs; // all | unpaid | paid | note
  final billSearch = ''.obs;
  final selectedBillIds = <String>[].obs;
  final requestsShowAll = false.obs;

  // Fleet cost filters
  final fleetMonth = 'all'.obs;
  final fleetSearch = ''.obs;

  List<Map<String, dynamic>> get activeSites {
    final sId = selectedSiteId.value;
    if (sId == 'all') return projCtrl.sites;
    return projCtrl.sites.where((s) => s['id'] == sId).toList();
  }

  Set<String> get activeSiteIds =>
      activeSites.map((s) => s['id'].toString()).toSet();

  void toggleBillSelection(String id) {
    if (selectedBillIds.contains(id)) {
      selectedBillIds.remove(id);
    } else {
      selectedBillIds.add(id);
    }
  }

  Future<void> markSelectedBillsPaid(bool paid) async {
    if (selectedBillIds.isEmpty) return;
    final ids = List<String>.from(selectedBillIds);
    await projCtrl.bulkSetBillsPaid(ids, paid);
    selectedBillIds.clear();
  }

  void shiftWagePeriod(int delta) {
    final cur = wageAnchorDate.value;
    if (wagePeriod.value == 'day') {
      final dt = DateTime.tryParse(cur) ?? DateTime.now();
      final shifted = dt.add(Duration(days: delta));
      wageAnchorDate.value =
          '${shifted.year}-${shifted.month.toString().padLeft(2, '0')}-${shifted.day.toString().padLeft(2, '0')}';
    } else if (wagePeriod.value == 'month') {
      final shiftedMonth = AppFormatters.shiftMonth(cur.substring(0, 7), delta);
      wageAnchorDate.value = '$shiftedMonth-01';
      for (final s in activeSites) {
        projCtrl.fetchLabourMonthlySalary(
          s['id'].toString(),
          month: shiftedMonth,
        );
      }
    } else {
      final y = int.tryParse(cur.substring(0, 4)) ?? DateTime.now().year;
      wageAnchorDate.value = '${y + delta}${cur.substring(4)}';
    }
  }

  int _toInt(dynamic v) => v is num
      ? v.round()
      : (double.tryParse((v ?? '0').toString()) ?? 0).round();

  String _csvRow(List<Object?> cols) => cols
      .map((c) => '"${(c ?? '').toString().replaceAll('"', '""')}"')
      .join(',');

  /// Normalises who a worker/labour record belongs to.
  ///
  /// Records marked as subcontractor (or carrying a contractor name) must not
  /// appear under "Company staff & labour".
  String _employerFor(Map<String, dynamic> item) {
    final raw = (item['employer'] ?? '').toString().trim().toLowerCase();
    final contractor = (item['contractor'] ?? '').toString().trim();
    if (raw == 'company') return 'company';
    if (raw.contains('sub') || raw == 'contractor' || contractor.isNotEmpty) {
      return 'subcontractor';
    }
    return 'company';
  }

  List<Map<String, dynamic>> buildAttendanceReportRows({
    required List<Map<String, dynamic>> sites,
    required String startDate,
    required String endDate,
  }) {
    final rows = <Map<String, dynamic>>[];
    final attMap = projCtrl.attendanceBySite;
    final isSingleDay = startDate == endDate;
    final monthKey = startDate.length >= 7
        ? startDate.substring(0, 7)
        : AppFormatters.currentMonthIso();

    for (final s in sites) {
      final sid = s['id'].toString();
      final siteName = (s['name'] ?? 'Site').toString();
      final workers = projCtrl.workersBySite[sid] ?? const [];
      final pays = projCtrl.paymentsBySite[sid] ?? const [];
      final siteAtt = attMap[sid] ?? const {};

      for (final w in workers) {
        final wid = w['id'].toString();
        final uid = (w['userId'] ?? '').toString();
        var present = 0;
        var half = 0;
        var absent = 0;
        var ot = 0.0;
        var dayStatus = 'unmarked';

        siteAtt.forEach((date, dayEntries) {
          if (date.compareTo(startDate) < 0 || date.compareTo(endDate) > 0)
            return;
          final rec =
              dayEntries[wid] ?? (uid.isNotEmpty ? dayEntries[uid] : null);
          if (rec == null) return;
          final st = (rec['status'] ?? 'full').toString();
          if (isSingleDay && date == startDate) dayStatus = st;
          if (st == 'absent') {
            absent++;
          } else {
            if (st == 'half') {
              half++;
            } else {
              present++;
            }
            ot += AttendanceHelpers.parseNum(rec['otHours']);
          }
        });

        final sum = projCtrl.workerAttendanceSummary(
          siteId: sid,
          worker: w,
          startDate: startDate,
          endDate: endDate,
        );
        final earned = _toInt(sum['earned']);
        final taken = pays
            .where(
              (p) =>
                  p['workerId']?.toString() == wid &&
                  (p['date'] ?? '').toString().compareTo(startDate) >= 0 &&
                  (p['date'] ?? '').toString().compareTo(endDate) <= 0,
            )
            .fold<int>(0, (acc, p) => acc + _toInt(p['amount']));

        rows.add({
          'siteId': sid,
          'siteName': siteName,
          'employer': _employerFor(w),
          'contractor': (w['contractor'] ?? '').toString(),
          'kind': (w['kind'] ?? 'labour').toString(),
          'name': (w['name'] ?? 'Worker').toString(),
          'role': (w['role'] ?? (w['kind'] == 'staff' ? 'Staff' : 'Labour'))
              .toString(),
          'dailyRate': _toInt(w['dailyRate']),
          'present': present,
          'half': half,
          'absent': absent,
          'otHours': ot,
          'earned': earned,
          'taken': taken,
          'due': (earned - taken).clamp(0, 1 << 30),
          'dayStatus': dayStatus,
        });
      }

      // Company staff & labour logged via /sites/:siteId/labour
      final allLabour = projCtrl.labourByCategoryBySite[sid] ?? const [];
      final grouped = <String, Map<String, dynamic>>{};

      // Seed roster members so unmarked workers remain visible in daily/period reports.
      for (final template in projCtrl.allDistinctLabourRoster(sid)) {
        final identity = projCtrl.labourItemIdentity(template);
        final isStaff = AttendanceHelpers.isStaffCategory(template);
        grouped[identity] = {
          'siteId': sid,
          'siteName': siteName,
          'employer': _employerFor(template),
          'contractor': (template['contractor'] ?? '').toString(),
          'kind': isStaff ? 'staff' : 'labour',
          'name': AttendanceHelpers.labourDisplayName(template),
          'role': (template['category'] ?? (isStaff ? 'Staff' : 'Labour'))
              .toString(),
          'dailyRate': AttendanceHelpers.parseNum(
            template['dailyWage'],
          ).round(),
          'present': 0,
          'half': 0,
          'absent': 0,
          'otHours': 0.0,
          'earned': 0,
          'taken': 0,
          'due': 0,
          'dayStatus': 'unmarked',
          '_template': template,
        };
      }

      for (final item in allLabour) {
        final d = AttendanceHelpers.labourItemDate(item);
        if (d.compareTo(startDate) < 0 || d.compareTo(endDate) > 0) continue;
        final identity = projCtrl.labourItemIdentity(item);
        final isStaff = AttendanceHelpers.isStaffCategory(item);
        final g = grouped.putIfAbsent(
          identity,
          () => {
            'siteId': sid,
            'siteName': siteName,
            'employer': _employerFor(item),
            'contractor': (item['contractor'] ?? '').toString(),
            'kind': isStaff ? 'staff' : 'labour',
            'name': AttendanceHelpers.labourDisplayName(item),
            'role': (item['category'] ?? (isStaff ? 'Staff' : 'Labour'))
                .toString(),
            'dailyRate': AttendanceHelpers.parseNum(item['dailyWage']).round(),
            'present': 0,
            'half': 0,
            'absent': 0,
            'otHours': 0.0,
            'earned': 0,
            'taken': 0,
            'due': 0,
            'dayStatus': 'unmarked',
            '_template': item,
          },
        );
        final hc = AttendanceHelpers.parseNum(item['headcount'], 1).round();
        final headcount = hc <= 0 ? 1 : hc;
        final st =
            AttendanceHelpers.localStatusFromLabourItem(
              item,
              selectedDate: d,
              requireDateMatch: false,
            ) ??
            'full';
        if (isSingleDay && d == startDate) g['dayStatus'] = st;
        if (st == 'absent') {
          g['absent'] = (g['absent'] as int) + headcount;
        } else {
          if (st == 'half') {
            g['half'] = (g['half'] as int) + headcount;
          } else {
            g['present'] = (g['present'] as int) + headcount;
          }
          g['otHours'] =
              (g['otHours'] as double) +
              AttendanceHelpers.parseNum(item['overtimeHours']);
          g['earned'] =
              (g['earned'] as int) +
              AttendanceHelpers.labourItemCost(item).round();
        }
      }

      for (final g in grouped.values) {
        final template = g.remove('_template') as Map<String, dynamic>?;
        var taken = 0;
        if (template != null &&
            startDate.substring(0, 7) == endDate.substring(0, 7)) {
          final sal = projCtrl.labourSalaryForItem(sid, monthKey, template);
          if (sal != null) {
            taken =
                AttendanceHelpers.parseNum(sal['taken']).round() +
                AttendanceHelpers.parseNum(sal['finalPaid']).round();
          }
        }
        final earned = g['earned'] as int;
        g['taken'] = taken;
        g['due'] = (earned - taken).clamp(0, 1 << 30);
        rows.add(g);
      }
    }
    return rows;
  }

  String buildAttendanceCsv(
    List<Map<String, dynamic>> rows, {
    required String periodLabel,
  }) {
    final totalEarned = rows.fold<int>(0, (s, r) => s + _toInt(r['earned']));
    final totalTaken = rows.fold<int>(0, (s, r) => s + _toInt(r['taken']));
    final totalDue = rows.fold<int>(0, (s, r) => s + _toInt(r['due']));
    final totalPresent = rows.fold<int>(0, (s, r) => s + _toInt(r['present']));
    final totalHalf = rows.fold<int>(0, (s, r) => s + _toInt(r['half']));
    final totalAbsent = rows.fold<int>(0, (s, r) => s + _toInt(r['absent']));
    final totalOt = rows.fold<double>(
      0,
      (s, r) => s + AttendanceHelpers.parseNum(r['otHours']),
    );

    final lines = <String>[
      _csvRow(['Attendance & Wage Report', periodLabel]),
      _csvRow([
        'Summary',
        'Workers: ${rows.length}',
        'P: $totalPresent',
        'H: $totalHalf',
        'A: $totalAbsent',
        'OT: ${totalOt.toStringAsFixed(1)}h',
        'Earned: $totalEarned',
        'Taken: $totalTaken',
        'Due: $totalDue',
      ]),
      '',
      _csvRow([
        'Site',
        'Group',
        'Type',
        'Name',
        'Category/Role',
        'Daily Rate',
        'Present',
        'Half',
        'Absent',
        'OT Hours',
        'Earned (INR)',
        'Taken/Advance (INR)',
        'Due (INR)',
        'Status',
      ]),
    ];
    for (final r in rows) {
      lines.add(
        _csvRow([
          r['siteName'],
          r['employer'] == 'company'
              ? 'Company'
              : (r['contractor'] ?? 'Sub-contractor'),
          r['kind'],
          r['name'],
          r['role'],
          r['dailyRate'],
          r['present'],
          r['half'],
          r['absent'],
          r['otHours'],
          r['earned'],
          r['taken'],
          r['due'],
          r['dayStatus'],
        ]),
      );
    }
    return lines.join('\n');
  }

  String buildAttendanceSummaryText(
    List<Map<String, dynamic>> rows, {
    required String periodLabel,
  }) {
    final companyRows = rows.where((r) => r['employer'] == 'company').toList();
    final subRows = rows.where((r) => r['employer'] != 'company').toList();
    final totalEarned = rows.fold<int>(0, (s, r) => s + _toInt(r['earned']));
    final totalTaken = rows.fold<int>(0, (s, r) => s + _toInt(r['taken']));
    final totalDue = rows.fold<int>(0, (s, r) => s + _toInt(r['due']));
    final totalP = rows.fold<int>(0, (s, r) => s + _toInt(r['present']));
    final totalH = rows.fold<int>(0, (s, r) => s + _toInt(r['half']));
    final totalA = rows.fold<int>(0, (s, r) => s + _toInt(r['absent']));
    final totalOt = rows.fold<double>(
      0,
      (s, r) => s + AttendanceHelpers.parseNum(r['otHours']),
    );

    final buf = StringBuffer()
      ..writeln('ATTENDANCE & WAGES SUMMARY · $periodLabel')
      ..writeln(
        'People: ${rows.length} (Company: ${companyRows.length}, Subcontractor: ${subRows.length})',
      )
      ..writeln(
        'Attendance: $totalP Full · $totalH Half · $totalA Absent · ${totalOt.toStringAsFixed(1)}h OT',
      )
      ..writeln(
        'Wages: ${AppFormatters.inr(totalEarned)} Earned · ${AppFormatters.inr(totalTaken)} Taken · ${AppFormatters.inr(totalDue)} Due',
      )
      ..writeln('');
    for (final r in rows.take(25)) {
      buf.writeln(
        '• ${r['name']} (${r['role']} · ${r['siteName']}): '
        'P:${r['present']} H:${r['half']} A:${r['absent']} · ${AppFormatters.inr(_toInt(r['earned']))}',
      );
    }
    if (rows.length > 25) {
      buf.writeln('...and ${rows.length - 25} more');
    }
    return buf.toString().trim();
  }

  String buildCashbookCsv(
    List<Map<String, dynamic>> entries, {
    String? periodLabel,
    int? cashInHand,
    int? bankNet,
    int? periodIn,
    int? periodOut,
  }) {
    final partiesMap = {
      for (final p in projCtrl.parties)
        p['id'].toString(): p['name'].toString(),
    };
    final siteMap = {
      for (final s in projCtrl.sites) s['id'].toString(): s['name'].toString(),
    };
    final lines = <String>[
      if (periodLabel != null) _csvRow(['Cashbook Report', periodLabel]),
      if (cashInHand != null &&
          bankNet != null &&
          periodIn != null &&
          periodOut != null)
        _csvRow([
          'Summary',
          'Cash in hand: $cashInHand',
          'Bank/UPI: $bankNet',
          'In: $periodIn',
          'Out: $periodOut',
          'Net: ${periodIn - periodOut}',
        ]),
      if (periodLabel != null) '',
      _csvRow([
        'Site',
        'Date',
        'Type',
        'Category',
        'Party',
        'Method',
        'Amount (INR)',
        'Note',
        'Review',
      ]),
    ];
    for (final e in entries) {
      final party =
          partiesMap[e['partyId']?.toString() ?? ''] ??
          ((e['partyName'] ?? '').toString().trim().isNotEmpty
              ? e['partyName'].toString()
              : 'No party');
      final siteName = siteMap[e['siteId']?.toString() ?? ''] ?? 'Site';
      lines.add(
        _csvRow([
          siteName,
          e['date'] ?? '',
          e['kind'] ?? '',
          e['category'] ?? '',
          party,
          e['method'] ?? '',
          _toInt(e['amount']),
          e['note'] ?? '',
          e['review'] ?? 'checked',
        ]),
      );
    }
    return lines.join('\n');
  }

  String buildCashbookSummaryText(
    List<Map<String, dynamic>> entries, {
    required String periodLabel,
    required int cashInHand,
    required int bankNet,
    required int periodIn,
    required int periodOut,
  }) {
    final partiesMap = {
      for (final p in projCtrl.parties)
        p['id'].toString(): p['name'].toString(),
    };
    final buf = StringBuffer()
      ..writeln('CASHBOOK SUMMARY · $periodLabel')
      ..writeln(
        'Cash in hand: ${AppFormatters.inr(cashInHand)} · Bank & UPI: ${AppFormatters.inr(bankNet)}',
      )
      ..writeln(
        'In: ${AppFormatters.inr(periodIn)} · Out: ${AppFormatters.inr(periodOut)} · Net: ${AppFormatters.inr(periodIn - periodOut)}',
      )
      ..writeln('Entries: ${entries.length}')
      ..writeln('');
    for (final e in entries.take(20)) {
      final party =
          partiesMap[e['partyId']?.toString() ?? ''] ??
          ((e['partyName'] ?? '').toString().trim().isNotEmpty
              ? e['partyName'].toString()
              : 'No party');
      final sign = e['kind'] == 'income'
          ? '+'
          : e['kind'] == 'expense'
          ? '-'
          : '';
      buf.writeln(
        '• ${e['date']} · ${e['category']} ($party · ${e['method']}): $sign${AppFormatters.inr(_toInt(e['amount']))}',
      );
    }
    if (entries.length > 20) {
      buf.writeln('...and ${entries.length - 20} more entries');
    }
    return buf.toString().trim();
  }

  String buildInventoryBillsCsv(
    List<(Map<String, dynamic>, Map<String, dynamic>)> bills,
  ) {
    final lines = <String>[
      _csvRow([
        'Site',
        'Date',
        'Item',
        'Supplier/Party',
        'Qty',
        'Unit',
        'Base Amount',
        'GST %',
        'Transport',
        'Total (INR)',
        'Status',
      ]),
    ];
    for (final r in bills) {
      final siteName = (r.$1['name'] ?? 'Site').toString();
      final e = r.$2;
      final amt = _toInt(e['amount']);
      final gst = _toInt(e['gstRate']);
      final transp = _toInt(e['transport']);
      final total = AppFormatters.calcBillTotal(
        amount: amt,
        gstRate: gst,
        transport: transp,
      );
      lines.add(
        _csvRow([
          siteName,
          e['date'] ?? '',
          e['itemName'] ?? '',
          e['partyName'] ?? '',
          e['qty'] ?? 0,
          e['unit'] ?? '',
          amt,
          gst,
          transp,
          total,
          e['billPaid'] == true ? 'Paid' : 'Pending',
        ]),
      );
    }
    return lines.join('\n');
  }
}
