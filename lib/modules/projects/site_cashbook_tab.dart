import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/portal_widgets.dart';
import 'projects_controller.dart';

class SiteCashbookTab extends StatefulWidget {
  final Map<String, dynamic> site;
  const SiteCashbookTab({super.key, required this.site});

  @override
  State<SiteCashbookTab> createState() => _SiteCashbookTabState();
}

class _SiteCashbookTabState extends State<SiteCashbookTab> {
  final _ctrl = Get.find<ProjectsController>();

  String _month = 'all';
  String _kindFilter = 'all'; // all | income | expense | transfer
  String _search = '';
  String _partySearch = '';

  String get _siteId => widget.site['id'].toString();

  String _monthPrefix(dynamic date) {
    final s = (date ?? '').toString();
    return s.length >= 7 ? s.substring(0, 7) : AppFormatters.currentMonthIso();
  }

  void _openAddCashModal(String kind) {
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
    var partyId = '';
    var method = kind == 'income' ? 'bank' : 'cash';

    showPortalSheet(
      context,
      title: 'Add ${kind.toLowerCase()}',
      subtitle: '${widget.site['name']} · site cashbook',
      builder: (ctx) => StatefulBuilder(
        builder: (_, setS) => Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: amtCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Amount (₹)', isDense: true),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: dateCtrl,
                    decoration: const InputDecoration(labelText: 'Date (YYYY-MM-DD)', isDense: true),
                  ),
                ),
              ],
            ),
            if (kind != 'transfer') ...[
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: partyId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Party', isDense: true),
                items: [
                  const DropdownMenuItem(value: '', child: Text('No party')),
                  ..._ctrl.parties.map(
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
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Paid / received via', isDense: true),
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
                decoration: const InputDecoration(labelText: 'Note (optional)', isDense: true),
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
                  await _ctrl.createCashEntry({
                    'date': dateCtrl.text.trim(),
                    'kind': kind,
                    'amount': amt,
                    'category': catCtrl.text.trim(),
                    'partyId': kind != 'transfer' && partyId.isNotEmpty ? partyId : null,
                    'note': noteCtrl.text.trim(),
                    'method': method,
                    'siteId': _siteId,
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

  void _openEditCashModal(Map<String, dynamic> entry, String partyName) {
    final eid = entry['id'].toString();
    final amtCtrl = TextEditingController(text: (entry['amount'] ?? 0).toString());
    final dateCtrl = TextEditingController(text: (entry['date'] ?? '').toString());
    final catCtrl = TextEditingController(text: (entry['category'] ?? '').toString());
    final noteCtrl = TextEditingController(text: (entry['note'] ?? '').toString());
    final accNoteCtrl = TextEditingController(text: (entry['accountantNote'] ?? '').toString());
    final isClosedMonth = _ctrl.closedMonths.contains(_monthPrefix(entry['date']));

    showPortalSheet(
      context,
      title: (entry['category'] ?? 'Entry').toString(),
      subtitle: '${AppFormatters.shortDate((entry['date'] ?? '').toString())} · ${entry['method']}',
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
                  style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: AppColors.textMuted),
                ),
                Text(
                  AppFormatters.inr((entry['amount'] as num?) ?? 0),
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                ),
                Text(
                  '$partyName · ${entry['method']}',
                  style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          if (isClosedMonth)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: AppColors.warningSoft, borderRadius: BorderRadius.circular(8)),
              child: const Text(
                'Month is closed. Reopen the month in Filters to edit.',
                style: TextStyle(fontSize: 11, color: AppColors.warning, fontWeight: FontWeight.w700),
              ),
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: amtCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Amount (₹)', isDense: true),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: dateCtrl,
                  decoration: const InputDecoration(labelText: 'Date', isDense: true),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(controller: catCtrl, decoration: const InputDecoration(labelText: 'Category', isDense: true)),
          const SizedBox(height: 8),
          TextField(controller: noteCtrl, decoration: const InputDecoration(labelText: 'Note', isDense: true)),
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
                      await _ctrl.updateCashEntry(eid, {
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
            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: AppColors.textMuted),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await _ctrl.updateCashEntry(eid, {'review': 'checked', 'accountantNote': null});
                  },
                  child: const Text('Checked'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await _ctrl.updateCashEntry(eid, {'review': 'corrected', 'accountantNote': null});
                  },
                  child: const Text('Corrected'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TextField(controller: accNoteCtrl, decoration: const InputDecoration(labelText: 'Issue note…', isDense: true)),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    if (accNoteCtrl.text.trim().isEmpty) return;
                    Navigator.pop(ctx);
                    await _ctrl.updateCashEntry(eid, {
                      'review': 'note',
                      'accountantNote': accNoteCtrl.text.trim(),
                    });
                  },
                  child: const Text('Issue note'),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(foregroundColor: AppColors.error),
                onPressed: () async {
                  Navigator.pop(ctx);
                  await _ctrl.deleteCashEntry(eid);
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
              _miniBox('Opening', AppFormatters.inr((party['opening'] as num?) ?? 0), AppColors.dark),
              _miniBox('Received', AppFormatters.inr(received), AppColors.success),
              _miniBox('Paid', AppFormatters.inr(paid), AppColors.error),
              _miniBox('Balance', AppFormatters.inr(balance), balance < 0 ? AppColors.error : AppColors.dark),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.dark),
              onPressed: () {
                Navigator.pop(ctx);
                _openAddCashModal(balance > 0 ? 'income' : 'expense');
              },
              child: Text(balance > 0 ? 'Record receipt' : 'Record payment'),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'LEDGER',
            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: AppColors.textMuted),
          ),
          const SizedBox(height: 6),
          ...linked.map((e) {
            final isInc = e['kind'] == 'income';
            return ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text((e['category'] ?? '').toString(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              subtitle: Text(
                '${AppFormatters.shortDate((e['date'] ?? '').toString())} · ${e['method']}',
                style: const TextStyle(fontSize: 10),
              ),
              trailing: Text(
                '${isInc ? '+' : '−'}${AppFormatters.inr((e['amount'] as num?) ?? 0)}',
                style: TextStyle(fontWeight: FontWeight.w800, color: isInc ? AppColors.success : AppColors.error),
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
          Text(label.toUpperCase(), style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w700, color: AppColors.textMuted)),
          Text(val, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: c)),
        ],
      ),
    );
  }

  Widget _darkStat(String label, String val, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(label.toUpperCase(), style: const TextStyle(fontSize: 9, color: Colors.white54, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(val, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: color)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final siteCash = _ctrl.cashEntries
          .where((e) => e['siteId']?.toString() == _siteId)
          .toList();

      final months = <String>{
        AppFormatters.currentMonthIso(),
        ...siteCash.map((e) => _monthPrefix(e['date'])),
      }.toList()
        ..sort((a, b) => b.compareTo(a));

      final periodList = _month == 'all'
          ? siteCash
          : siteCash.where((e) => (e['date'] ?? '').toString().startsWith(_month)).toList();

      final partyMap = {for (final p in _ctrl.parties) p['id'].toString(): p};
      final q = _search.trim().toLowerCase();

      final filtered = periodList.where((e) {
        if (_kindFilter != 'all' && e['kind'] != _kindFilter) return false;
        if (q.isNotEmpty) {
          final pName = partyMap[e['partyId']?.toString() ?? '']?['name']?.toString().toLowerCase() ?? '';
          final cat = (e['category'] ?? '').toString().toLowerCase();
          final note = (e['note'] ?? '').toString().toLowerCase();
          if (!pName.contains(q) && !cat.contains(q) && !note.contains(q)) return false;
        }
        return true;
      }).toList()
        ..sort((a, b) => (b['date'] ?? '').toString().compareTo((a['date'] ?? '').toString()));

      var cashNet = 0;
      var bankNet = 0;
      for (final e in siteCash) {
        final amt = (e['amount'] as num?)?.toInt() ?? 0;
        final delta = e['kind'] == 'income' ? amt : e['kind'] == 'expense' ? -amt : 0;
        if (e['method'] == 'cash') {
          cashNet += delta;
        } else {
          bankNet += delta;
        }
      }

      final periodIn = periodList
          .where((e) => e['kind'] == 'income')
          .fold<int>(0, (s, e) => s + ((e['amount'] as num?)?.toInt() ?? 0));
      final periodOut = periodList
          .where((e) => e['kind'] == 'expense')
          .fold<int>(0, (s, e) => s + ((e['amount'] as num?)?.toInt() ?? 0));

      final partySearchQ = _partySearch.trim().toLowerCase();
      final partyRows = _ctrl.parties.map((p) {
        final pid = p['id'].toString();
        final linked = siteCash.where((e) => e['partyId']?.toString() == pid).toList();
        final rec = linked
            .where((e) => e['kind'] == 'income')
            .fold<int>(0, (s, e) => s + ((e['amount'] as num?)?.toInt() ?? 0));
        final paid = linked
            .where((e) => e['kind'] == 'expense')
            .fold<int>(0, (s, e) => s + ((e['amount'] as num?)?.toInt() ?? 0));
        final bal = ((p['opening'] as num?)?.toInt() ?? 0) - rec + paid;
        return (p, rec, paid, bal, linked);
      }).where((row) {
        if (row.$5.isEmpty) return false;
        if (partySearchQ.isEmpty) return true;
        return row.$1['name'].toString().toLowerCase().contains(partySearchQ);
      }).toList();

      return ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppColors.dark, borderRadius: BorderRadius.circular(18)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('CASH IN HAND', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white60)),
                        Text(AppFormatters.inr(cashNet), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white)),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text('BANK & UPI', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: Colors.white54)),
                        Text(AppFormatters.compactInr(bankNet), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: Colors.white)),
                      ],
                    ),
                  ],
                ),
                const Divider(color: Colors.white12, height: 20),
                Row(
                  children: [
                    _darkStat('In', AppFormatters.compactInr(periodIn), AppColors.success),
                    _darkStat('Out', AppFormatters.compactInr(periodOut), AppColors.error),
                    _darkStat('Net', AppFormatters.compactInr(periodIn - periodOut), AppColors.primary),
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
                  onPressed: () => _openAddCashModal('income'),
                  icon: const Icon(Icons.add, size: 15),
                  label: const Text('Income', style: TextStyle(fontSize: 11.5)),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.dark),
                  onPressed: () => _openAddCashModal('expense'),
                  icon: const Icon(Icons.add, size: 15),
                  label: const Text('Expense', style: TextStyle(fontSize: 11.5)),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _openAddCashModal('transfer'),
                  icon: const Icon(Icons.swap_horiz_rounded, size: 15),
                  label: const Text('Transfer', style: TextStyle(fontSize: 11.5)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: 'Filters',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  onChanged: (v) => setState(() => _search = v),
                  decoration: const InputDecoration(hintText: 'Search category, party or note', isDense: true),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: ['all', ...months].map((m) {
                      final sel = _month == m;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(m == 'all' ? 'All time' : AppFormatters.monthShortYear(m)),
                          selected: sel,
                          onSelected: (_) => setState(() => _month = m),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 8),
                SegmentedBar<String>(
                  value: _kindFilter,
                  onChanged: (v) => setState(() => _kindFilter = v),
                  options: const [('all', 'All'), ('income', 'Income'), ('expense', 'Expense'), ('transfer', 'Transfer')],
                ),
                if (_month != 'all') ...[
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _ctrl.closedMonths.contains(_month)
                            ? '${AppFormatters.monthShortYear(_month)} closed · read-only'
                            : '${AppFormatters.monthShortYear(_month)} open',
                        style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                      ),
                      TextButton(
                        onPressed: () => _ctrl.toggleCloseMonth(_month),
                        child: Text(_ctrl.closedMonths.contains(_month) ? 'Reopen' : 'Close month'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (partyRows.isNotEmpty || _partySearch.isNotEmpty)
            SectionCard(
              title: 'Party khata',
              hint: 'Who owes you, whom you owe',
              trailing: Text('${partyRows.length} parties', style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
              child: Column(
                children: [
                  TextField(
                    onChanged: (v) => setState(() => _partySearch = v),
                    decoration: const InputDecoration(hintText: 'Search party', isDense: true),
                  ),
                  const SizedBox(height: 8),
                  ...partyRows.map((row) {
                    final p = row.$1;
                    final bal = row.$4;
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      onTap: () => _openPartyModal(p, row.$2, row.$3, bal, row.$5),
                      leading: CircleAvatar(
                        radius: 16,
                        backgroundColor: const Color(0xFFF3F4F6),
                        child: Text(AppFormatters.initials(p['name'].toString()), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800)),
                      ),
                      title: Text(p['name'].toString(), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                      subtitle: Text('${p['type']} · ${row.$5.length} entries', style: const TextStyle(fontSize: 10)),
                      trailing: Text(
                        '${bal > 0 ? 'To receive ' : bal < 0 ? 'To pay ' : ''}${AppFormatters.inr(bal.abs())}',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: bal > 0 ? AppColors.success : bal < 0 ? AppColors.error : AppColors.textMuted,
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          Text(
            'TIMELINE · ${filtered.length} ENTRIES',
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.textMuted),
          ),
          const SizedBox(height: 8),
          if (filtered.isEmpty)
            const PortalEmptyState(
              icon: Icons.menu_book_outlined,
              title: 'No cashbook entries',
              subtitle: 'Record income, expenses or transfers for this site.',
            )
          else
            ...filtered.map((e) {
              final pName = partyMap[e['partyId']?.toString() ?? '']?['name']?.toString() ?? 'No party';
              final isInc = e['kind'] == 'income';
              final rev = (e['review'] ?? 'checked').toString();
              final revTone = rev == 'checked' ? 'green' : rev == 'note' ? 'amber' : 'blue';

              return InkWell(
                onTap: () => _openEditCashModal(e, pName),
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
                            Text((e['category'] ?? '').toString(), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                            Text(
                              '$pName · ${e['method']} · ${AppFormatters.shortDate((e['date'] ?? '').toString())}',
                              style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${isInc ? '+' : e['kind'] == 'expense' ? '−' : ''}${AppFormatters.inr((e['amount'] as num?) ?? 0)}',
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
        ],
      );
    });
  }
}
