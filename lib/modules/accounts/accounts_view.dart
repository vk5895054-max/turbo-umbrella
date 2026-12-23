import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/csv_export_helper.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/portal_widgets.dart';
import '../../core/session/role_access.dart';
import '../projects/attendance_widgets.dart';
import 'accounts_controller.dart';

class AccountsView extends StatelessWidget {
  const AccountsView({super.key});

  int _toInt(dynamic v) => v is num
      ? v.round()
      : (double.tryParse((v ?? '0').toString()) ?? 0).round();

  void _copyAndNotify(String title, String text) {
    Clipboard.setData(ClipboardData(text: text));
    Get.snackbar(
      title,
      'Copied to clipboard',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  Widget _exportShareBar({
    required VoidCallback onDownloadCsv,
    required VoidCallback onShareSummary,
    required VoidCallback onShareCsv,
  }) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            ),
            onPressed: onDownloadCsv,
            icon: const Icon(Icons.download_rounded, size: 14),
            label: const Text(
              'Download CSV',
              style: TextStyle(fontSize: 10.5),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            ),
            onPressed: onShareSummary,
            icon: const Icon(Icons.share_outlined, size: 14),
            label: const Text(
              'Share summary',
              style: TextStyle(fontSize: 10.5),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            ),
            onPressed: onShareCsv,
            icon: const Icon(Icons.ios_share_rounded, size: 14),
            label: const Text(
              'Share CSV',
              style: TextStyle(fontSize: 10.5),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
    );
  }

  void _openAddCashModal(
    BuildContext context,
    AccountsController ctrl,
    String kind,
  ) {
    final amtCtrl = TextEditingController();
    final dateCtrl = TextEditingController(text: AppFormatters.todayIso());
    final catCtrl = TextEditingController(
      text: kind == 'income'
          ? 'Client payment'
          : kind == 'expense'
          ? 'Material'
          : 'Bank deposit',
    );
    final noteCtrl = TextEditingController(
      text: kind == 'transfer' ? 'Cash → Bank' : '',
    );
    var siteId = ctrl.activeSites.isNotEmpty
        ? ctrl.activeSites.first['id'].toString()
        : 'skyview-towers';
    var partyId = '';
    var method = kind == 'income' ? 'bank' : 'cash';

    showPortalSheet(
      context,
      title: 'Add ${kind.toLowerCase()}',
      subtitle: 'One line in the site cashbook',
      builder: (ctx) => StatefulBuilder(
        builder: (_, setS) => Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: amtCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Amount (₹)',
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: dateCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Date (YYYY-MM-DD)',
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: siteId,
              decoration: const InputDecoration(
                labelText: 'Site',
                isDense: true,
              ),
              items: ctrl.projCtrl.sites
                  .map(
                    (s) => DropdownMenuItem(
                      value: s['id'].toString(),
                      child: Text(s['name'].toString()),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setS(() => siteId = v ?? siteId),
            ),
            if (kind != 'transfer') ...[
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: partyId,
                decoration: const InputDecoration(
                  labelText: 'Party',
                  isDense: true,
                ),
                items: [
                  const DropdownMenuItem(value: '', child: Text('No party')),
                  ...ctrl.projCtrl.parties.map(
                    (p) => DropdownMenuItem(
                      value: p['id'].toString(),
                      child: Text(p['name'].toString()),
                    ),
                  ),
                ],
                onChanged: (v) => setS(() => partyId = v ?? ''),
              ),
            ],
            const SizedBox(height: 10),
            TextField(
              controller: catCtrl,
              decoration: InputDecoration(
                labelText: kind == 'transfer' ? 'Transfer details' : 'Category',
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: method,
              decoration: const InputDecoration(
                labelText: 'Paid / received via',
                isDense: true,
              ),
              items: const [
                DropdownMenuItem(value: 'cash', child: Text('Cash')),
                DropdownMenuItem(value: 'bank', child: Text('Bank')),
                DropdownMenuItem(value: 'upi', child: Text('UPI')),
                DropdownMenuItem(value: 'cheque', child: Text('Cheque')),
              ],
              onChanged: (v) => setS(() => method = v ?? method),
            ),
            if (kind != 'transfer') ...[
              const SizedBox(height: 10),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(
                  labelText: 'Note (optional)',
                  isDense: true,
                ),
              ),
            ],
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  final amt = int.tryParse(amtCtrl.text.trim()) ?? 0;
                  if (amt <= 0) return;
                  Navigator.pop(ctx);
                  await ctrl.projCtrl.createCashEntry({
                    'date': dateCtrl.text.trim(),
                    'kind': kind,
                    'amount': amt,
                    'category': catCtrl.text.trim(),
                    'partyId': kind != 'transfer' && partyId.isNotEmpty
                        ? partyId
                        : null,
                    'note': noteCtrl.text.trim(),
                    'method': method,
                    'siteId': siteId,
                  });
                },
                child: const Text('Save entry'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openEditCashModal(
    BuildContext context,
    AccountsController ctrl,
    Map<String, dynamic> entry,
    String partyName,
  ) {
    final eid = entry['id'].toString();
    final amtCtrl = TextEditingController(
      text: (entry['amount'] ?? 0).toString(),
    );
    final dateCtrl = TextEditingController(
      text: (entry['date'] ?? '').toString(),
    );
    final catCtrl = TextEditingController(
      text: (entry['category'] ?? '').toString(),
    );
    final noteCtrl = TextEditingController(
      text: (entry['note'] ?? '').toString(),
    );
    final accNoteCtrl = TextEditingController(
      text: (entry['accountantNote'] ?? '').toString(),
    );
    final isClosedMonth = ctrl.projCtrl.closedMonths.contains(
      (entry['date'] ?? '').toString().substring(0, 7),
    );

    showPortalSheet(
      context,
      title: (entry['category'] ?? 'Entry').toString(),
      subtitle:
          '${AppFormatters.shortDate(entry['date'].toString())} · ${entry['method']}',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (entry['kind'] ?? '').toString().toUpperCase(),
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textMuted,
                  ),
                ),
                Text(
                  AppFormatters.inr(_toInt(entry['amount'])),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  '$partyName · ${entry['method']}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (isClosedMonth)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.warningSoft,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Month is closed. Reopen the month in Filters to edit.',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.warning,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: amtCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Amount (₹)',
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: dateCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Date',
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: catCtrl,
            decoration: const InputDecoration(
              labelText: 'Category',
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: noteCtrl,
            decoration: const InputDecoration(labelText: 'Note', isDense: true),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.dark),
              onPressed: isClosedMonth
                  ? null
                  : () async {
                      final amt = int.tryParse(amtCtrl.text.trim()) ?? 0;
                      if (amt <= 0) return;
                      Navigator.pop(ctx);
                      await ctrl.projCtrl.updateCashEntry(eid, {
                        'amount': amt,
                        'date': dateCtrl.text.trim(),
                        'category': catCtrl.text.trim(),
                        'note': noteCtrl.text.trim(),
                      });
                    },
              child: const Text('Save changes'),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'ACCOUNTANT REVIEW',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await ctrl.projCtrl.updateCashEntry(eid, {
                      'review': 'checked',
                      'accountantNote': null,
                    });
                  },
                  child: const Text('Checked'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await ctrl.projCtrl.updateCashEntry(eid, {
                      'review': 'corrected',
                      'accountantNote': null,
                    });
                  },
                  child: const Text('Corrected'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TextField(
            controller: accNoteCtrl,
            decoration: const InputDecoration(
              labelText: 'Issue note…',
              isDense: true,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    if (accNoteCtrl.text.trim().isEmpty) return;
                    Navigator.pop(ctx);
                    await ctrl.projCtrl.updateCashEntry(eid, {
                      'review': 'note',
                      'accountantNote': accNoteCtrl.text.trim(),
                    });
                  },
                  child: const Text('Issue note'),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                ),
                onPressed: () async {
                  Navigator.pop(ctx);
                  await ctrl.projCtrl.deleteCashEntry(eid);
                },
                icon: const Icon(Icons.delete_outline, size: 17),
                label: const Text('Delete'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openPartyModal(
    BuildContext context,
    AccountsController ctrl,
    Map<String, dynamic> party,
    int received,
    int paid,
    int balance,
    List<Map<String, dynamic>> linked,
  ) {
    showPortalSheet(
      context,
      title: party['name'].toString(),
      subtitle: 'Khata · ${party['type']}',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.4,
            children: [
              _miniBox(
                'Opening',
                AppFormatters.inr(_toInt(party['opening'])),
                AppColors.dark,
              ),
              _miniBox(
                'Received',
                AppFormatters.inr(received),
                AppColors.success,
              ),
              _miniBox('Paid', AppFormatters.inr(paid), AppColors.error),
              _miniBox(
                'Balance',
                AppFormatters.inr(balance),
                balance < 0 ? AppColors.error : AppColors.dark,
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.dark),
              onPressed: () {
                Navigator.pop(ctx);
                _openAddCashModal(
                  context,
                  ctrl,
                  balance > 0 ? 'income' : 'expense',
                );
              },
              child: Text(balance > 0 ? 'Record receipt' : 'Record payment'),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'LEDGER',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 6),
          ...linked.map((e) {
            final isInc = e['kind'] == 'income';
            return ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(
                (e['category'] ?? '').toString(),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                '${AppFormatters.shortDate(e['date'].toString())} · ${e['method']}',
                style: const TextStyle(fontSize: 10),
              ),
              trailing: Text(
                '${isInc ? '+' : '−'}${AppFormatters.inr(_toInt(e['amount']))}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: isInc ? AppColors.success : AppColors.error,
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _miniBox(String label, String val, Color c) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textMuted,
            ),
          ),
          Text(
            val,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: c,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.isRegistered<AccountsController>()
        ? Get.find<AccountsController>()
        : Get.put(AccountsController());

    return Obx(() {
      final sites = ctrl.projCtrl.sites;
      final activeSiteIds = ctrl.activeSiteIds;
      final tab = ctrl.selectedTab.value;
      final roleAccess = Get.isRegistered<RoleAccess>()
          ? Get.find<RoleAccess>()
          : null;
      final isAccountant = roleAccess?.role.value == 'accountant';
      const sectionTitles = ['Cashbook', 'Attendance', 'Inventory', 'Fleet'];

      // Global summary KPIs
      final curMonth = AppFormatters.currentMonthIso();
      var wagesThisMonth = 0;
      var totalOnSiteToday = 0;
      var markedToday = 0;
      var presentToday = 0;
      final today = AppFormatters.todayIso();
      for (final s in ctrl.activeSites) {
        final sid = s['id'].toString();
        final workers = ctrl.projCtrl.workersBySite[sid] ?? [];
        for (final w in workers) {
          wagesThisMonth +=
              ctrl.projCtrl.workerAttendanceSummary(
                siteId: sid,
                worker: w,
                startDate: '$curMonth-01',
                endDate: '$curMonth-31',
              )['earned'] ??
              0;
        }
        for (final item
            in ctrl.projCtrl.labourByCategoryBySite[sid] ?? const []) {
          if (AttendanceHelpers.labourItemDate(item).startsWith(curMonth)) {
            wagesThisMonth += AttendanceHelpers.labourItemCost(item).round();
          }
        }
        final dayStats = ctrl.projCtrl.siteDayAttendanceStats(sid, today);
        totalOnSiteToday += (dayStats['total'] as int?) ?? 0;
        markedToday += (dayStats['marked'] as int?) ?? 0;
        presentToday += (dayStats['present'] as int?) ?? 0;
      }

      var unpaidBillsTotal = 0;
      var unpaidBillsCount = 0;
      for (final sid in activeSiteIds) {
        for (final inv in ctrl.projCtrl.inventoryBySite[sid] ?? []) {
          if (inv['kind'] == 'received' && inv['billPaid'] != true) {
            unpaidBillsCount++;
            unpaidBillsTotal += AppFormatters.calcBillTotal(
              amount: _toInt(inv['amount']),
              gstRate: _toInt(inv['gstRate']),
              transport: _toInt(inv['transport']),
            );
          }
        }
      }

      return Scaffold(
        backgroundColor: AppColors.background,
        body: Column(
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isAccountant
                                ? sectionTitles[tab.clamp(0, 3)]
                                : 'Accounts',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: AppColors.dark,
                            ),
                          ),
                          Text(
                            isAccountant
                                ? 'Company-wide site accounts'
                                : 'Site accounts profile',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '${ctrl.activeSites.length} site${ctrl.activeSites.length == 1 ? '' : 's'}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _sitePill(ctrl, 'all', 'All sites'),
                        ...sites.map(
                          (s) => _sitePill(
                            ctrl,
                            s['id'].toString(),
                            s['name'].toString(),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (!isAccountant)
                    Row(
                      children:
                          [
                            (0, 'Cashbook', Icons.menu_book_outlined),
                            (1, 'Attendance', Icons.people_outline_rounded),
                            (2, 'Inventory', Icons.inventory_2_outlined),
                            (3, 'Fleet', Icons.build_outlined),
                          ].map((t) {
                            final sel = tab == t.$1;
                            return Expanded(
                              child: GestureDetector(
                                onTap: () => ctrl.selectedTab.value = t.$1,
                                child: Container(
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 2,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: sel
                                        ? AppColors.primarySoft
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: sel
                                          ? AppColors.primary
                                          : AppColors.border,
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      Icon(
                                        t.$3,
                                        size: 15,
                                        color: sel
                                            ? AppColors.primaryDark
                                            : AppColors.textMuted,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        t.$2,
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w800,
                                          color: sel
                                              ? AppColors.dark
                                              : AppColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                    ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(14),
                children: [
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        _topKpi(
                          'Wages',
                          AppFormatters.compactInr(wagesThisMonth),
                          AppFormatters.monthShortYear(curMonth),
                          () => ctrl.selectedTab.value = 1,
                        ),
                        const SizedBox(width: 6),
                        _topKpi(
                          'Bills due',
                          AppFormatters.compactInr(unpaidBillsTotal),
                          '$unpaidBillsCount bills',
                          () => ctrl.selectedTab.value = 2,
                          valueColor: unpaidBillsTotal > 0
                              ? AppColors.error
                              : null,
                        ),
                        const SizedBox(width: 6),
                        _topKpi(
                          'On site',
                          totalOnSiteToday == 0
                              ? '—'
                              : '$presentToday/$totalOnSiteToday',
                          totalOnSiteToday == 0
                              ? 'No workers'
                              : '$markedToday/$totalOnSiteToday marked today',
                          () => ctrl.selectedTab.value = 1,
                        ),
                      ],
                    ),
                  ),
                  if (tab == 0)
                    ..._buildCashbookTab(context, ctrl, activeSiteIds),
                  if (tab == 1) ..._buildAttendanceTab(context, ctrl),
                  if (tab == 2)
                    ..._buildInventoryTab(context, ctrl, activeSiteIds),
                  if (tab == 3) ..._buildFleetTab(context, ctrl, activeSiteIds),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _sitePill(AccountsController ctrl, String id, String label) {
    final sel = ctrl.selectedSiteId.value == id;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label),
        selected: sel,
        selectedColor: AppColors.dark,
        labelStyle: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: sel ? Colors.white : AppColors.textSecondary,
        ),
        onSelected: (_) => ctrl.selectedSiteId.value = id,
      ),
    );
  }

  Widget _topKpi(
    String label,
    String val,
    String hint,
    VoidCallback onTap, {
    Color? valueColor,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFFF9FAFB),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label.toUpperCase(),
                style: const TextStyle(
                  fontSize: 8.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                val,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: valueColor ?? AppColors.dark,
                ),
              ),
              Text(
                hint,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 9.5,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildCashbookTab(
    BuildContext context,
    AccountsController ctrl,
    Set<String> activeSiteIds,
  ) {
    final allSiteCash = ctrl.projCtrl.cashEntries
        .where((e) => activeSiteIds.contains(e['siteId']?.toString()))
        .toList();
    final months = <String>{
      AppFormatters.currentMonthIso(),
      ...allSiteCash.map((e) => (e['date'] ?? '').toString().substring(0, 7)),
    }.toList()..sort((a, b) => b.compareTo(a));

    final selMonth = ctrl.cashMonth.value;
    final periodList = selMonth == 'all'
        ? allSiteCash
        : allSiteCash
              .where((e) => (e['date'] ?? '').toString().startsWith(selMonth))
              .toList();

    final q = ctrl.cashSearch.value.trim().toLowerCase();
    final partyMap = {
      for (final p in ctrl.projCtrl.parties) p['id'].toString(): p,
    };

    final filtered =
        periodList.where((e) {
          if (ctrl.cashKindFilter.value != 'all' &&
              e['kind'] != ctrl.cashKindFilter.value)
            return false;
          if (ctrl.cashMethodFilter.value != 'all' &&
              e['method'] != ctrl.cashMethodFilter.value)
            return false;
          if (ctrl.cashReviewFilter.value != 'all' &&
              e['review'] != ctrl.cashReviewFilter.value)
            return false;
          if (q.isNotEmpty) {
            final pName =
                partyMap[e['partyId']?.toString() ?? '']?['name']
                    ?.toString()
                    .toLowerCase() ??
                '';
            final cat = (e['category'] ?? '').toString().toLowerCase();
            final note = (e['note'] ?? '').toString().toLowerCase();
            if (!pName.contains(q) && !cat.contains(q) && !note.contains(q))
              return false;
          }
          return true;
        }).toList()..sort(
          (a, b) => (b['date'] ?? '').toString().compareTo(
            (a['date'] ?? '').toString(),
          ),
        );

    var cashNet = 0;
    var bankNet = 0;
    for (final e in allSiteCash) {
      final amt = _toInt(e['amount']);
      final delta = e['kind'] == 'income'
          ? amt
          : e['kind'] == 'expense'
          ? -amt
          : 0;
      if (e['method'] == 'cash') {
        cashNet += delta;
      } else {
        bankNet += delta;
      }
    }
    // Opening cash will be fetched from backend API; using 0 as default
    final cashInHand = cashNet;

    final periodIn = periodList
        .where((e) => e['kind'] == 'income')
        .fold<int>(0, (s, e) => s + _toInt(e['amount']));
    final periodOut = periodList
        .where((e) => e['kind'] == 'expense')
        .fold<int>(0, (s, e) => s + _toInt(e['amount']));

    final partySearchQ = ctrl.partySearch.value.trim().toLowerCase();
    final partyRows = ctrl.projCtrl.parties
        .map((p) {
          final pid = p['id'].toString();
          final linked = allSiteCash.where((e) => e['partyId'] == pid).toList();
          final rec = linked
              .where((e) => e['kind'] == 'income')
              .fold<int>(0, (s, e) => s + _toInt(e['amount']));
          final paid = linked
              .where((e) => e['kind'] == 'expense')
              .fold<int>(0, (s, e) => s + _toInt(e['amount']));
          final bal = _toInt(p['opening']) - rec + paid;
          return (p, rec, paid, bal, linked);
        })
        .where((row) {
          if (row.$5.isEmpty) return false;
          if (partySearchQ.isEmpty) return true;
          return row.$1['name'].toString().toLowerCase().contains(partySearchQ);
        })
        .toList();

    return [
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.dark,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'CASH IN HAND',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Colors.white60,
                      ),
                    ),
                    Text(
                      AppFormatters.inr(cashInHand),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'BANK & UPI',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: Colors.white54,
                      ),
                    ),
                    Text(
                      AppFormatters.compactInr(bankNet),
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const Divider(color: Colors.white12, height: 20),
            Row(
              children: [
                _darkStat(
                  'In',
                  AppFormatters.compactInr(periodIn),
                  AppColors.success,
                ),
                _darkStat(
                  'Out',
                  AppFormatters.compactInr(periodOut),
                  AppColors.error,
                ),
                _darkStat(
                  'Net',
                  AppFormatters.compactInr(periodIn - periodOut),
                  AppColors.primary,
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: () => _openAddCashModal(context, ctrl, 'income'),
              icon: const Icon(Icons.add, size: 15),
              label: const Text('Income', style: TextStyle(fontSize: 11.5)),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.dark),
              onPressed: () => _openAddCashModal(context, ctrl, 'expense'),
              icon: const Icon(Icons.add, size: 15),
              label: const Text('Expense', style: TextStyle(fontSize: 11.5)),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => _openAddCashModal(context, ctrl, 'transfer'),
              icon: const Icon(Icons.swap_horiz_rounded, size: 15),
              label: const Text('Transfer', style: TextStyle(fontSize: 11.5)),
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),
      _exportShareBar(
        onDownloadCsv: () {
          final periodLabel = selMonth == 'all'
              ? 'All time'
              : AppFormatters.monthLongYear(selMonth);
          CsvExportHelper.downloadCsv(
            fileName: 'cashbook_${selMonth}_${ctrl.selectedSiteId.value}.csv',
            csvContent: ctrl.buildCashbookCsv(
              filtered,
              periodLabel: periodLabel,
              cashInHand: cashInHand,
              bankNet: bankNet,
              periodIn: periodIn,
              periodOut: periodOut,
            ),
          );
        },
        onShareSummary: () {
          final periodLabel = selMonth == 'all'
              ? 'All time'
              : AppFormatters.monthLongYear(selMonth);
          CsvExportHelper.shareSummary(
            title: 'Cashbook Summary ($periodLabel)',
            summaryText: ctrl.buildCashbookSummaryText(
              filtered,
              periodLabel: periodLabel,
              cashInHand: cashInHand,
              bankNet: bankNet,
              periodIn: periodIn,
              periodOut: periodOut,
            ),
          );
        },
        onShareCsv: () {
          final periodLabel = selMonth == 'all'
              ? 'All time'
              : AppFormatters.monthLongYear(selMonth);
          CsvExportHelper.shareCsvWithDetails(
            title: 'Cashbook CSV & Details ($periodLabel)',
            summaryText: ctrl.buildCashbookSummaryText(
              filtered,
              periodLabel: periodLabel,
              cashInHand: cashInHand,
              bankNet: bankNet,
              periodIn: periodIn,
              periodOut: periodOut,
            ),
            fileName: 'cashbook_${selMonth}_${ctrl.selectedSiteId.value}.csv',
            csvContent: ctrl.buildCashbookCsv(
              filtered,
              periodLabel: periodLabel,
              cashInHand: cashInHand,
              bankNet: bankNet,
              periodIn: periodIn,
              periodOut: periodOut,
            ),
          );
        },
      ),
      const SizedBox(height: 12),
      SectionCard(
        title: 'Filters',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              onChanged: (v) => ctrl.cashSearch.value = v,
              decoration: const InputDecoration(
                hintText: 'Search category, party or note',
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['all', ...months].map((m) {
                  final sel = selMonth == m;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(
                        m == 'all'
                            ? 'All time'
                            : AppFormatters.monthShortYear(m),
                      ),
                      selected: sel,
                      onSelected: (_) => ctrl.cashMonth.value = m,
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 8),
            SegmentedBar<String>(
              value: ctrl.cashKindFilter.value,
              onChanged: (v) => ctrl.cashKindFilter.value = v,
              options: const [
                ('all', 'All'),
                ('income', 'Income'),
                ('expense', 'Expense'),
                ('transfer', 'Transfer'),
              ],
            ),
            if (selMonth != 'all') ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    ctrl.projCtrl.closedMonths.contains(selMonth)
                        ? '${AppFormatters.monthShortYear(selMonth)} closed · read-only'
                        : '${AppFormatters.monthShortYear(selMonth)} open',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
                  TextButton(
                    onPressed: () => ctrl.projCtrl.toggleCloseMonth(selMonth),
                    child: Text(
                      ctrl.projCtrl.closedMonths.contains(selMonth)
                          ? 'Reopen'
                          : 'Close month',
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
      SectionCard(
        title: 'Party khata',
        hint: 'Who owes you, whom you owe',
        trailing: Text(
          '${partyRows.length} parties',
          style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
        ),
        child: Column(
          children: [
            TextField(
              onChanged: (v) => ctrl.partySearch.value = v,
              decoration: const InputDecoration(
                hintText: 'Search party',
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            ...partyRows.map((row) {
              final p = row.$1;
              final bal = row.$4;
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                onTap: () => _openPartyModal(
                  context,
                  ctrl,
                  p,
                  row.$2,
                  row.$3,
                  bal,
                  row.$5,
                ),
                leading: CircleAvatar(
                  radius: 16,
                  backgroundColor: const Color(0xFFF3F4F6),
                  child: Text(
                    AppFormatters.initials(p['name'].toString()),
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                title: Text(
                  p['name'].toString(),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  '${p['type']} · ${row.$5.length} entries',
                  style: const TextStyle(fontSize: 10),
                ),
                trailing: Text(
                  '${bal > 0
                      ? 'To receive '
                      : bal < 0
                      ? 'To pay '
                      : ''}${AppFormatters.inr(bal.abs())}',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: bal > 0
                        ? AppColors.success
                        : bal < 0
                        ? AppColors.error
                        : AppColors.textMuted,
                  ),
                ),
              );
            }),
          ],
        ),
      ),
      Text(
        'TIMELINE · ${filtered.length} ENTRIES',
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: AppColors.textMuted,
        ),
      ),
      const SizedBox(height: 8),
      ...filtered.map((e) {
        final pName =
            partyMap[e['partyId']?.toString() ?? '']?['name']?.toString() ??
            'No party';
        final isInc = e['kind'] == 'income';
        final rev = (e['review'] ?? 'checked').toString();
        final revTone = rev == 'checked'
            ? 'green'
            : rev == 'note'
            ? 'amber'
            : 'blue';

        return InkWell(
          onTap: () => _openEditCashModal(context, ctrl, e, pName),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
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
                      Text(
                        (e['category'] ?? '').toString(),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '$pName · ${e['method']} · ${AppFormatters.shortDate(e['date'].toString())}',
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
                      '${isInc
                          ? '+'
                          : e['kind'] == 'expense'
                          ? '−'
                          : ''}${AppFormatters.inr(_toInt(e['amount']))}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: isInc ? AppColors.success : AppColors.error,
                      ),
                    ),
                    const SizedBox(height: 3),
                    StatusPill.tone(rev, revTone),
                  ],
                ),
              ],
            ),
          ),
        );
      }),
    ];
  }

  List<Widget> _buildAttendanceTab(
    BuildContext context,
    AccountsController ctrl,
  ) {
    final anchor = ctrl.wageAnchorDate.value;
    final period = ctrl.wagePeriod.value;
    final start = period == 'day'
        ? anchor
        : period == 'month'
        ? '${anchor.substring(0, 7)}-01'
        : '${anchor.substring(0, 4)}-01-01';
    final end = period == 'day'
        ? anchor
        : period == 'month'
        ? '${anchor.substring(0, 7)}-31'
        : '${anchor.substring(0, 4)}-12-31';
    final periodLabel = period == 'day'
        ? AppFormatters.mediumDate(anchor)
        : period == 'month'
        ? AppFormatters.monthLongYear(anchor.substring(0, 7))
        : anchor.substring(0, 4);

    final allRows = ctrl.buildAttendanceReportRows(
      sites: ctrl.activeSites,
      startDate: start,
      endDate: end,
    );
    final companyRows = allRows
        .where((r) => r['employer'] == 'company')
        .toList();
    final subRows = allRows.where((r) => r['employer'] != 'company').toList();

    final compTotal = companyRows.fold<int>(
      0,
      (s, r) => s + _toInt(r['earned']),
    );
    final subTotal = subRows.fold<int>(0, (s, r) => s + _toInt(r['earned']));
    final totalPresent = allRows.fold<int>(
      0,
      (s, r) => s + _toInt(r['present']),
    );
    final totalHalf = allRows.fold<int>(0, (s, r) => s + _toInt(r['half']));
    final totalAbsent = allRows.fold<int>(0, (s, r) => s + _toInt(r['absent']));
    final totalDue = allRows.fold<int>(0, (s, r) => s + _toInt(r['due']));
    final csvSlug = period == 'day'
        ? anchor
        : period == 'month'
        ? anchor.substring(0, 7)
        : anchor.substring(0, 4);

    return [
      SectionCard(
        title: 'Wage & attendance report',
        hint: '${allRows.length} staff & labour · $periodLabel',
        child: Column(
          children: [
            SegmentedBar<String>(
              value: period,
              onChanged: (v) => ctrl.wagePeriod.value = v,
              options: const [
                ('day', 'Daily'),
                ('month', 'Monthly'),
                ('year', 'Yearly'),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => ctrl.shiftWagePeriod(-1),
                ),
                Text(
                  periodLabel,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () => ctrl.shiftWagePeriod(1),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: _miniBox(
                    'Present / Half',
                    '$totalPresent P · $totalHalf H',
                    AppColors.success,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _miniBox(
                    'Absent',
                    '$totalAbsent A',
                    totalAbsent > 0 ? AppColors.error : AppColors.textMuted,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _miniBox(
                    'Net due',
                    AppFormatters.compactInr(totalDue),
                    AppColors.dark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _exportShareBar(
              onDownloadCsv: () => CsvExportHelper.downloadCsv(
                fileName: 'attendance_$csvSlug.csv',
                csvContent: ctrl.buildAttendanceCsv(
                  allRows,
                  periodLabel: periodLabel,
                ),
              ),
              onShareSummary: () => CsvExportHelper.shareSummary(
                title: 'Attendance & Wages ($periodLabel)',
                summaryText: ctrl.buildAttendanceSummaryText(
                  allRows,
                  periodLabel: periodLabel,
                ),
              ),
              onShareCsv: () => CsvExportHelper.shareCsvWithDetails(
                title: 'Attendance & Wages CSV ($periodLabel)',
                summaryText: ctrl.buildAttendanceSummaryText(
                  allRows,
                  periodLabel: periodLabel,
                ),
                fileName: 'attendance_$csvSlug.csv',
                csvContent: ctrl.buildAttendanceCsv(
                  allRows,
                  periodLabel: periodLabel,
                ),
              ),
            ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: SegmentedBar<String>(
          value: ctrl.attendanceEmployer.value,
          onChanged: (v) => ctrl.attendanceEmployer.value = v,
          options: [
            ('company', 'Company (${companyRows.length})'),
            ('subcontractor', 'Subcontractor (${subRows.length})'),
          ],
        ),
      ),
      if (ctrl.attendanceEmployer.value == 'company')
        SectionCard(
          title: 'Company staff & labour',
          hint: '${companyRows.length} people',
          trailing: Text(
            AppFormatters.inr(compTotal),
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
          ),
          child: companyRows.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    'No company staff or labour found for selected sites.',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                )
              : Column(
                  children: companyRows.map((r) {
                    final earned = _toInt(r['earned']);
                    final due = _toInt(r['due']);
                    final p = _toInt(r['present']);
                    final h = _toInt(r['half']);
                    final a = _toInt(r['absent']);
                    final ot = AttendanceHelpers.parseNum(r['otHours']);
                    final daySt = (r['dayStatus'] ?? 'unmarked').toString();
                    final otPart = ot > 0
                        ? ' · ${ot == ot.roundToDouble() ? ot.toInt() : ot}h OT'
                        : '';
                    final attSub = period == 'day'
                        ? (daySt == 'full'
                              ? 'Present$otPart'
                              : daySt == 'half'
                              ? 'Half day$otPart'
                              : daySt == 'absent'
                              ? 'Absent'
                              : 'Not marked')
                        : 'P:$p · H:$h · A:$a$otPart';
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Row(
                        children: [
                          Flexible(
                            child: Text(
                              r['name'].toString(),
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          StatusPill.tone(
                            r['kind'] == 'staff' ? 'Staff' : 'Labour',
                            r['kind'] == 'staff' ? 'blue' : 'amber',
                          ),
                        ],
                      ),
                      subtitle: Text(
                        '${r['role']} · ${r['siteName']} · $attSub',
                        style: const TextStyle(fontSize: 10.5),
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            AppFormatters.inr(earned),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            due > 0
                                ? '${AppFormatters.compactInr(due)} due'
                                : (earned > 0 ? 'Settled' : attSub),
                            style: TextStyle(
                              fontSize: 10,
                              color: due > 0
                                  ? AppColors.warning
                                  : daySt == 'absent'
                                  ? AppColors.error
                                  : AppColors.success,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
        ),
      if (ctrl.attendanceEmployer.value != 'company')
        SectionCard(
          title: 'Sub-contractor staff & labour',
          hint: '${subRows.length} people',
          trailing: Text(
            AppFormatters.inr(subTotal),
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
          ),
          child: subRows.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    'No sub-contractor workers on selected sites.',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                )
              : Column(
                  children: subRows.map((r) {
                    final earned = _toInt(r['earned']);
                    final p = _toInt(r['present']);
                    final h = _toInt(r['half']);
                    final a = _toInt(r['absent']);
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        r['name'].toString(),
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        '${(r['contractor'] ?? '').toString().isNotEmpty ? r['contractor'] : 'Contractor'} · ${r['role']} · ${r['siteName']} · P:$p H:$h A:$a',
                        style: const TextStyle(fontSize: 10.5),
                      ),
                      trailing: Text(
                        AppFormatters.inr(earned),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    );
                  }).toList(),
                ),
        ),
    ];
  }

  List<Widget> _buildInventoryTab(
    BuildContext context,
    AccountsController ctrl,
    Set<String> activeSiteIds,
  ) {
    final received = <(Map<String, dynamic>, Map<String, dynamic>)>[];
    final requests = <(Map<String, dynamic>, Map<String, dynamic>)>[];

    for (final s in ctrl.activeSites) {
      final sid = s['id'].toString();
      for (final inv in ctrl.projCtrl.inventoryBySite[sid] ?? []) {
        if (inv['kind'] == 'received') received.add((s, inv));
      }
      for (final rq in ctrl.projCtrl.requestsBySite[sid] ?? []) {
        requests.add((s, rq));
      }
    }

    final pendingBills = received
        .where((r) => r.$2['billPaid'] != true)
        .toList();
    final paidBills = received.where((r) => r.$2['billPaid'] == true).toList();
    final pendingTotal = pendingBills.fold<int>(
      0,
      (s, r) =>
          s +
          AppFormatters.calcBillTotal(
            amount: _toInt(r.$2['amount']),
            gstRate: _toInt(r.$2['gstRate']),
            transport: _toInt(r.$2['transport']),
          ),
    );
    final paidTotal = paidBills.fold<int>(
      0,
      (s, r) =>
          s +
          AppFormatters.calcBillTotal(
            amount: _toInt(r.$2['amount']),
            gstRate: _toInt(r.$2['gstRate']),
            transport: _toInt(r.$2['transport']),
          ),
    );

    final billFilter = ctrl.billFilter.value;
    final filteredBills =
        (billFilter == 'unpaid'
                ? pendingBills
                : billFilter == 'paid'
                ? paidBills
                : received)
            .where((r) {
              final q = ctrl.billSearch.value.trim().toLowerCase();
              if (q.isEmpty) return true;
              return r.$2['itemName'].toString().toLowerCase().contains(q) ||
                  r.$2['partyName'].toString().toLowerCase().contains(q);
            })
            .toList();

    return [
      SectionCard(
        title: 'Inventory cost & bills',
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _miniBox(
                    'Pending bill',
                    AppFormatters.compactInr(pendingTotal),
                    AppColors.warning,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _miniBox(
                    'Paid bill',
                    AppFormatters.compactInr(paidTotal),
                    AppColors.success,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _exportShareBar(
              onDownloadCsv: () => CsvExportHelper.downloadCsv(
                fileName: 'inventory_bills_${ctrl.selectedSiteId.value}.csv',
                csvContent: ctrl.buildInventoryBillsCsv(filteredBills),
              ),
              onShareSummary: () => CsvExportHelper.shareSummary(
                title: 'Inventory Bills Summary',
                summaryText:
                    'INVENTORY BILLS SUMMARY\nPending: ${AppFormatters.inr(pendingTotal)} (${pendingBills.length} bills)\nPaid: ${AppFormatters.inr(paidTotal)} (${paidBills.length} bills)',
              ),
              onShareCsv: () => CsvExportHelper.shareCsvWithDetails(
                title: 'Inventory Bills CSV & Details',
                summaryText:
                    'INVENTORY BILLS SUMMARY\nPending: ${AppFormatters.inr(pendingTotal)} (${pendingBills.length} bills)\nPaid: ${AppFormatters.inr(paidTotal)} (${paidBills.length} bills)',
                fileName: 'inventory_bills_${ctrl.selectedSiteId.value}.csv',
                csvContent: ctrl.buildInventoryBillsCsv(filteredBills),
              ),
            ),
          ],
        ),
      ),
      SectionCard(
        title: 'Supplier bills',
        trailing: Text(
          '${filteredBills.length}',
          style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
        ),
        child: Column(
          children: [
            TextField(
              onChanged: (v) => ctrl.billSearch.value = v,
              decoration: const InputDecoration(
                hintText: 'Search item or supplier',
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            SegmentedBar<String>(
              value: billFilter,
              onChanged: (v) => ctrl.billFilter.value = v,
              options: [
                ('all', 'All (${received.length})'),
                ('unpaid', 'Unpaid (${pendingBills.length})'),
                ('paid', 'Paid (${paidBills.length})'),
              ],
            ),
            if (ctrl.selectedBillIds.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    '${ctrl.selectedBillIds.length} selected',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => ctrl.markSelectedBillsPaid(true),
                    child: const Text('Mark paid'),
                  ),
                  TextButton(
                    onPressed: () => ctrl.markSelectedBillsPaid(false),
                    child: const Text('Mark unpaid'),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 6),
            ...filteredBills.map((r) {
              final e = r.$2;
              final eid = e['id'].toString();
              final isPaid = e['billPaid'] == true;
              final total = AppFormatters.calcBillTotal(
                amount: _toInt(e['amount']),
                gstRate: _toInt(e['gstRate']),
                transport: _toInt(e['transport']),
              );
              final selected = ctrl.selectedBillIds.contains(eid);

              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Checkbox(
                  value: selected,
                  onChanged: (_) => ctrl.toggleBillSelection(eid),
                ),
                title: Text(
                  e['itemName'].toString(),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  '${e['partyName']} · ${AppFormatters.shortDate(e['date'].toString())} · ${r.$1['name']}',
                  style: const TextStyle(fontSize: 10.5),
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      AppFormatters.inr(total),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    GestureDetector(
                      onTap: () =>
                          ctrl.projCtrl.bulkSetBillsPaid([eid], !isPaid),
                      child: StatusPill.tone(
                        isPaid ? 'Paid' : 'Pending',
                        isPaid ? 'green' : 'amber',
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
      SectionCard(
        title: 'Pending requests',
        trailing: Text(
          '${requests.length}',
          style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
        ),
        child: Column(
          children: requests.map((r) {
            final siteId = r.$1['id'].toString();
            final req = r.$2;
            final st = req['status'].toString();
            return ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                req['item'].toString(),
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                '${r.$1['name']} · ${req['requestedBy']} · ${req['qty']} ${req['unit']}',
                style: const TextStyle(fontSize: 10.5),
              ),
              trailing: st == 'received'
                  ? StatusPill.tone('received', 'gray')
                  : OutlinedButton(
                      onPressed: () => ctrl.projCtrl.advanceMaterialRequest(
                        siteId,
                        req['id'].toString(),
                        (st == 'pending' || st == 'urgent')
                            ? 'ordered'
                            : 'received',
                      ),
                      child: Text(
                        (st == 'pending' || st == 'urgent')
                            ? 'Order'
                            : 'Receive',
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
            );
          }).toList(),
        ),
      ),
    ];
  }

  List<Widget> _buildFleetTab(
    BuildContext context,
    AccountsController ctrl,
    Set<String> activeSiteIds,
  ) {
    final machines = ctrl.projCtrl.fleetMachines
        .where((m) => activeSiteIds.contains(m['siteId']))
        .toList();
    final q = ctrl.fleetSearch.value.trim().toLowerCase();
    final filtered = q.isEmpty
        ? machines
        : machines
              .where(
                (m) =>
                    m['name'].toString().toLowerCase().contains(q) ||
                    m['type'].toString().toLowerCase().contains(q),
              )
              .toList();

    return [
      SectionCard(
        title: 'Fleet cost',
        hint: 'Diesel, repairs and service by machine',
        child: TextField(
          onChanged: (v) => ctrl.fleetSearch.value = v,
          decoration: const InputDecoration(
            hintText: 'Search machine, type or driver',
            isDense: true,
          ),
        ),
      ),
      ...['Machinery', 'Equipment'].map((cat) {
        final catMachines = filtered
            .where((m) => m['category'] == cat)
            .toList();
        return SectionCard(
          title: cat,
          hint: '${catMachines.length} on these sites',
          child: Column(
            children: catMachines.map((m) {
              final sid = m['siteId'].toString();
              final mid = m['id'].toString();
              final logs = (ctrl.projCtrl.fleetLogsBySite[sid] ?? [])
                  .where((l) => l['machineId'] == mid)
                  .toList();
              final diesel = logs
                  .where((l) => l['kind'] == 'fuel')
                  .fold<int>(0, (s, l) => s + _toInt(l['amount']));
              final repair = logs
                  .where(
                    (l) =>
                        l['kind'] == 'repair' ||
                        l['kind'] == 'issue' ||
                        l['kind'] == 'parts',
                  )
                  .fold<int>(0, (s, l) => s + _toInt(l['amount']));
              final service = logs
                  .where((l) => l['kind'] == 'service')
                  .fold<int>(0, (s, l) => s + _toInt(l['amount']));
              return ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  m['name'].toString(),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  'Diesel ${AppFormatters.compactInr(diesel)} · Repair ${AppFormatters.compactInr(repair)} · Service ${AppFormatters.compactInr(service)}',
                  style: const TextStyle(fontSize: 10.5),
                ),
                trailing: Text(
                  AppFormatters.compactInr(diesel + repair + service),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                  ),
                ),
              );
            }).toList(),
          ),
        );
      }),
    ];
  }

  Widget _darkStat(String label, String val, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              fontSize: 9,
              color: Colors.white54,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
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
    );
  }
}
