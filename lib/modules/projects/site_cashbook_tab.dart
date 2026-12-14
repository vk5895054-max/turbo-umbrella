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

  String _month = AppFormatters.currentMonthIso();
  String _kindFilter = 'all'; // all | income | expense
  String _search = '';
  String _partySearch = '';
  bool _partiesOpen = true;
  bool _timelineOpen = true;
  bool _busy = false;

  String get _siteId => widget.site['id'].toString();

  static const _commonCategories = [
    'Client payment',
    'Running bill',
    'Material advance',
    'Material',
    'Labour',
    'Wages',
    'Advance (peshgi)',
    'Fuel',
    'Equipment',
    'Transport',
    'Site expenses',
    'Bank deposit',
  ];

  static const _methodLabels = {
    'cash': 'Cash',
    'bank': 'Bank',
    'upi': 'UPI',
    'cheque': 'Cheque',
  };

  static const _partyTypeLabels = {
    'client': 'Client',
    'supplier': 'Supplier',
    'contractor': 'Contractor',
    'worker': 'Worker',
    'other': 'Party',
  };

  void _showMsg(String text, {bool isError = false}) {
    Get.snackbar(
      isError ? 'Error' : 'Cashbook',
      text,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: isError ? AppColors.errorSoft : AppColors.dark,
      colorText: isError ? AppColors.error : Colors.white,
    );
  }

  Future<void> _runMutation(
    Future<Map<String, dynamic>> Function() action,
    String okMsg,
  ) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final res = await action();
      if (res['success'] == false) {
        _showMsg((res['message'] ?? 'Operation failed').toString(), isError: true);
      } else {
        _showMsg(okMsg);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  int _toInt(dynamic v) =>
      v is num ? v.round() : (double.tryParse((v ?? '0').toString()) ?? 0).round();

  String _monthPrefix(dynamic date) {
    final s = (date ?? '').toString();
    return s.length >= 7 ? s.substring(0, 7) : AppFormatters.currentMonthIso();
  }

  String _formatMethod(dynamic m) {
    final v = (m ?? 'cash').toString().toLowerCase();
    return _methodLabels[v] ?? v;
  }

  void _openAddCashModal(String initialKind, {String? presetPartyId}) {
    var kind = initialKind;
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
    final newPartyCtrl = TextEditingController();
    var partyId = presetPartyId ?? '';
    var newPartyType = 'other';
    var method = kind == 'income' ? 'bank' : 'cash';

    showPortalSheet(
      context,
      title: kind == 'income'
          ? 'Receive amount'
          : kind == 'expense'
              ? 'Expense amount'
              : 'Transfer entry',
      subtitle: '${widget.site['name']} · one line in the cashbook',
      builder: (ctx) => StatefulBuilder(
        builder: (_, setS) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SegmentedBar<String>(
              value: kind,
              onChanged: (v) => setS(() {
                kind = v;
                catCtrl.text = v == 'income'
                    ? 'Client payment'
                    : v == 'expense'
                        ? 'Material'
                        : 'Bank deposit';
                method = v == 'income' ? 'bank' : 'cash';
                if (v == 'transfer' && noteCtrl.text.isEmpty) {
                  noteCtrl.text = 'Cash → Bank';
                }
              }),
              options: const [('income', 'Received'), ('expense', 'Expense'), ('transfer', 'Transfer')],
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
                  const DropdownMenuItem(value: '__new', child: Text('+ New party')),
                ],
                onChanged: (v) => setS(() => partyId = v ?? ''),
              ),
              if (partyId == '__new') ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: newPartyCtrl,
                        decoration: const InputDecoration(
                          labelText: 'New party name',
                          hintText: 'Client, supplier, contractor…',
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: newPartyType,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Type', isDense: true),
                        items: _partyTypeLabels.entries
                            .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                            .toList(),
                        onChanged: (v) => setS(() => newPartyType = v ?? 'other'),
                      ),
                    ),
                  ],
                ),
              ],
            ],
            const SizedBox(height: 10),
            TextField(
              controller: catCtrl,
              decoration: InputDecoration(
                labelText: kind == 'transfer' ? 'Transfer details' : 'Category',
                isDense: true,
              ),
            ),
            const SizedBox(height: 6),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _commonCategories.take(7).map((cat) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ActionChip(
                      label: Text(cat, style: const TextStyle(fontSize: 10.5)),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => setS(() => catCtrl.text = cat),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: method,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Paid / received via', isDense: true),
              items: _methodLabels.entries
                  .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                  .toList(),
              onChanged: (v) => setS(() => method = v ?? method),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: noteCtrl,
              decoration: const InputDecoration(
                labelText: 'Note (optional)',
                hintText: 'Running bill 12 — Block A',
                isDense: true,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      final amt = int.tryParse(amtCtrl.text.trim()) ?? 0;
                      if (amt <= 0) {
                        _showMsg('Enter an amount greater than ₹0', isError: true);
                        return;
                      }
                      final dateVal = dateCtrl.text.trim().isEmpty
                          ? AppFormatters.todayIso()
                          : dateCtrl.text.trim();
                      final mPrefix = _monthPrefix(dateVal);
                      if (_ctrl.closedMonths.contains(mPrefix)) {
                        _showMsg('${AppFormatters.monthShortYear(mPrefix)} is closed — reopen it first', isError: true);
                        return;
                      }
                      if (partyId == '__new' && newPartyCtrl.text.trim().isEmpty) {
                        _showMsg('Enter a name for the new party', isError: true);
                        return;
                      }
                      Navigator.pop(ctx);

                      String? resolvedPartyId = (kind != 'transfer' && partyId.isNotEmpty && partyId != '__new')
                          ? partyId
                          : null;
                      String? resolvedPartyName;
                      if (kind != 'transfer' && partyId == '__new') {
                        final partyRes = await _ctrl.createParty({
                          'name': newPartyCtrl.text.trim(),
                          'type': newPartyType,
                          'siteId': _siteId,
                        });
                        if (partyRes['data'] is Map) {
                          final pData = partyRes['data'] as Map;
                          resolvedPartyId = pData['id']?.toString();
                          resolvedPartyName = pData['name']?.toString();
                        }
                      } else if (resolvedPartyId != null) {
                        final existingP = _ctrl.parties.firstWhereOrNull((p) => p['id'].toString() == resolvedPartyId);
                        resolvedPartyName = existingP?['name']?.toString();
                      }

                      await _runMutation(
                        () => _ctrl.createCashEntry({
                          'date': dateVal,
                          'kind': kind,
                          'amount': amt,
                          'category': catCtrl.text.trim().isEmpty
                              ? (kind == 'income' ? 'Client payment' : 'Material')
                              : catCtrl.text.trim(),
                          if (resolvedPartyId != null) 'partyId': resolvedPartyId,
                          if (resolvedPartyName != null) 'partyName': resolvedPartyName,
                          'note': noteCtrl.text.trim(),
                          'method': method,
                          'siteId': _siteId,
                        }),
                        'Entry ₹${AppFormatters.formatNumber(amt)} recorded',
                      );
                    },
                    child: const Text('Save entry'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _openEditCashModal(Map<String, dynamic> entry, String partyName) {
    final eid = entry['id'].toString();
    var kind = (entry['kind'] ?? 'expense').toString();
    var partyId = (entry['partyId'] ?? '').toString();
    if (!_ctrl.parties.any((p) => p['id'].toString() == partyId)) {
      partyId = '';
    }
    var method = _methodLabels.containsKey((entry['method'] ?? '').toString())
        ? entry['method'].toString()
        : 'cash';

    final amtCtrl = TextEditingController(text: (entry['amount'] ?? 0).toString());
    final dateCtrl = TextEditingController(text: (entry['date'] ?? '').toString());
    final catCtrl = TextEditingController(text: (entry['category'] ?? '').toString());
    final noteCtrl = TextEditingController(text: (entry['note'] ?? '').toString());
    final accNoteCtrl = TextEditingController(text: (entry['accountantNote'] ?? '').toString());
    final isClosedMonth = _ctrl.closedMonths.contains(_monthPrefix(entry['date']));

    showPortalSheet(
      context,
      title: (entry['category'] ?? 'Entry').toString(),
      subtitle: '${AppFormatters.shortDate((entry['date'] ?? '').toString())} · ${_formatMethod(entry['method'])}',
      builder: (ctx) => StatefulBuilder(
        builder: (_, setS) {
          final rev = (entry['review'] ?? 'checked').toString();
          final revTone = rev == 'checked' ? 'green' : rev == 'note' ? 'amber' : 'blue';
          final edits = _ctrl.cashEdits.where((ed) => ed['entryId']?.toString() == eid).toList();

          return Column(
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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          kind == 'income' ? 'RECEIVED' : kind == 'expense' ? 'EXPENSE' : 'TRANSFER',
                          style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: AppColors.textMuted),
                        ),
                        StatusPill.tone(rev == 'note' ? 'Issue note' : rev, revTone),
                      ],
                    ),
                    Text(
                      AppFormatters.inr((entry['amount'] as num?) ?? 0),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: kind == 'income' ? AppColors.success : kind == 'expense' ? AppColors.error : AppColors.dark,
                      ),
                    ),
                    Text(
                      '$partyName · ${_formatMethod(entry['method'])}',
                      style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                    ),
                    if ((entry['note'] ?? '').toString().isNotEmpty)
                      Text(
                        entry['note'].toString(),
                        style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                      ),
                  ],
                ),
              ),
              if (isClosedMonth)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(top: 8),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: AppColors.warningSoft, borderRadius: BorderRadius.circular(8)),
                  child: const Text(
                    'Month is closed. Reopen the month in Filters to edit or delete.',
                    style: TextStyle(fontSize: 11, color: AppColors.warning, fontWeight: FontWeight.w700),
                  ),
                ),
              const SizedBox(height: 10),
              SegmentedBar<String>(
                value: kind,
                onChanged: (v) => setS(() => kind = v),
                options: const [('income', 'Received'), ('expense', 'Expense'), ('transfer', 'Transfer')],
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
                      decoration: const InputDecoration(labelText: 'Date (YYYY-MM-DD)', isDense: true),
                    ),
                  ),
                ],
              ),
              if (kind != 'transfer') ...[
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: partyId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Party', isDense: true),
                  items: [
                    const DropdownMenuItem(value: '', child: Text('No party')),
                    ..._ctrl.parties.map(
                      (p) => DropdownMenuItem(value: p['id'].toString(), child: Text(p['name'].toString())),
                    ),
                  ],
                  onChanged: (v) => setS(() => partyId = v ?? ''),
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextField(controller: catCtrl, decoration: const InputDecoration(labelText: 'Category', isDense: true)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: method,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Method', isDense: true),
                      items: _methodLabels.entries
                          .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                          .toList(),
                      onChanged: (v) => setS(() => method = v ?? method),
                    ),
                  ),
                ],
              ),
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
                          if (amt <= 0) {
                            _showMsg('Enter a valid amount', isError: true);
                            return;
                          }
                          final pObj = _ctrl.parties.firstWhereOrNull((p) => p['id'].toString() == partyId);
                          Navigator.pop(ctx);
                          await _runMutation(
                            () => _ctrl.updateCashEntry(eid, {
                              'kind': kind,
                              'amount': amt,
                              'date': dateCtrl.text.trim(),
                              'category': catCtrl.text.trim(),
                              'method': method,
                              'partyId': kind != 'transfer' && partyId.isNotEmpty ? partyId : null,
                              'partyName': (kind != 'transfer' && pObj != null)
                                  ? pObj['name']?.toString()
                                  : null,
                              'note': noteCtrl.text.trim(),
                            }),
                            'Entry updated',
                          );
                        },
                  child: const Text('Save changes'),
                ),
              ),
              if (edits.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                  'EDIT HISTORY',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.textMuted),
                ),
                const SizedBox(height: 4),
                ...edits.take(4).map((ed) {
                  final atStr = (ed['at'] ?? '').toString();
                  final d = atStr.length >= 10 ? AppFormatters.shortDate(atStr.substring(0, 10)) : '';
                  return Text(
                    '${d.isNotEmpty ? '$d · ' : ''}${ed['summary']}',
                    style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary),
                  );
                }),
              ],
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
                        await _runMutation(
                          () => _ctrl.updateCashEntry(eid, {'review': 'checked', 'accountantNote': null}),
                          'Entry marked checked',
                        );
                      },
                      child: const Text('Mark checked'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        Navigator.pop(ctx);
                        await _runMutation(
                          () => _ctrl.updateCashEntry(eid, {'review': 'corrected', 'accountantNote': null}),
                          'Entry marked corrected',
                        );
                      },
                      child: const Text('Mark corrected'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              TextField(
                controller: accNoteCtrl,
                decoration: const InputDecoration(labelText: 'Issue note for accountant…', isDense: true),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        if (accNoteCtrl.text.trim().isEmpty) {
                          _showMsg('Write the issue note first', isError: true);
                          return;
                        }
                        Navigator.pop(ctx);
                        await _runMutation(
                          () => _ctrl.updateCashEntry(eid, {
                            'review': 'note',
                            'accountantNote': accNoteCtrl.text.trim(),
                          }),
                          'Issue note sent to accountant',
                        );
                      },
                      child: const Text('Issue note'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: AppColors.error),
                    onPressed: isClosedMonth
                        ? null
                        : () async {
                            Navigator.pop(ctx);
                            await _runMutation(
                              () => _ctrl.deleteCashEntry(eid),
                              'Entry deleted',
                            );
                          },
                    icon: const Icon(Icons.delete_outline, size: 17),
                    label: const Text('Delete'),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  void _openPartyFormSheet({Map<String, dynamic>? existing}) {
    final isEdit = existing != null;
    final nameCtrl = TextEditingController(text: (existing?['name'] ?? '').toString());
    final openingCtrl = TextEditingController(text: ((existing?['opening'] as num?)?.toInt() ?? 0).toString());
    final phoneCtrl = TextEditingController(text: (existing?['phone'] ?? '').toString());
    var type = _partyTypeLabels.containsKey((existing?['type'] ?? '').toString())
        ? existing!['type'].toString()
        : 'other';

    showPortalSheet(
      context,
      title: isEdit ? 'Edit party' : 'Add party',
      subtitle: 'Khata contact for ${widget.site['name']}',
      builder: (ctx) => StatefulBuilder(
        builder: (_, setS) => Column(
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Party name', hintText: 'Client, supplier, contractor…', isDense: true),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: type,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Type', isDense: true),
                    items: _partyTypeLabels.entries
                        .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                        .toList(),
                    onChanged: (v) => setS(() => type = v ?? 'other'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: openingCtrl,
                    keyboardType: const TextInputType.numberWithOptions(signed: true),
                    decoration: const InputDecoration(labelText: 'Opening balance (₹)', isDense: true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Phone (optional)', isDense: true),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                if (isEdit) ...[
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: AppColors.error),
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await _runMutation(
                        () => _ctrl.deleteParty(existing['id'].toString()),
                        '${existing['name']} deleted',
                      );
                    },
                    icon: const Icon(Icons.delete_outline, size: 17),
                    label: const Text('Delete'),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      final name = nameCtrl.text.trim();
                      if (name.isEmpty) {
                        _showMsg('Enter party name', isError: true);
                        return;
                      }
                      final body = <String, dynamic>{
                        'name': name,
                        'type': type,
                        'opening': int.tryParse(openingCtrl.text.trim()) ?? 0,
                        if (phoneCtrl.text.trim().isNotEmpty) 'phone': phoneCtrl.text.trim(),
                        'siteId': _siteId,
                      };
                      Navigator.pop(ctx);
                      if (isEdit) {
                        await _runMutation(
                          () => _ctrl.updateParty(existing['id'].toString(), body),
                          '$name updated',
                        );
                      } else {
                        await _runMutation(
                          () => _ctrl.createParty(body),
                          '$name added to parties',
                        );
                      }
                    },
                    child: Text(isEdit ? 'Save changes' : 'Create party'),
                  ),
                ),
              ],
            ),
          ],
        ),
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
    final pid = party['id'].toString();
    showPortalSheet(
      context,
      title: party['name'].toString(),
      subtitle: '${_partyTypeLabels[party['type']] ?? party['type']} · khata',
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
              _miniBox('Opening', AppFormatters.inr(_toInt(party['opening'])), AppColors.dark),
              _miniBox('Received', AppFormatters.inr(received), AppColors.success),
              _miniBox('Paid', AppFormatters.inr(paid), AppColors.error),
              _miniBox('Balance', AppFormatters.inr(balance), balance < 0 ? AppColors.error : AppColors.dark),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: balance > 0
                  ? AppColors.successSoft
                  : balance < 0
                      ? AppColors.errorSoft
                      : const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              balance > 0
                  ? '${party['name']} has to pay ${AppFormatters.inr(balance)}'
                  : balance < 0
                      ? 'You have to pay ${AppFormatters.inr(balance.abs())}'
                      : 'Khata settled',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: balance > 0
                    ? AppColors.success
                    : balance < 0
                        ? AppColors.error
                        : AppColors.textMuted,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.dark),
                  onPressed: () {
                    Navigator.pop(ctx);
                    _openAddCashModal(balance > 0 ? 'income' : 'expense', presetPartyId: pid);
                  },
                  child: Text(balance > 0 ? 'Record receipt' : 'Record payment'),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  _openPartyFormSheet(existing: party);
                },
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: const Text('Edit'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'LEDGER',
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: AppColors.textMuted),
              ),
              Text('${linked.length} entries', style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted)),
            ],
          ),
          const SizedBox(height: 6),
          if (linked.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('No entries linked to this party yet.', style: TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
            )
          else
            ...linked.map((e) {
              final isInc = e['kind'] == 'income';
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                onTap: () {
                  Navigator.pop(ctx);
                  _openEditCashModal(e, party['name'].toString());
                },
                title: Text((e['category'] ?? '').toString(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                subtitle: Text(
                  '${AppFormatters.shortDate((e['date'] ?? '').toString())} · ${_formatMethod(e['method'])}',
                  style: const TextStyle(fontSize: 10),
                ),
                trailing: Text(
                  '${isInc ? '+' : '−'}${AppFormatters.inr(_toInt(e['amount']))}',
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
          .toList()
        ..sort((a, b) => (b['date'] ?? '').toString().compareTo((a['date'] ?? '').toString()));

      final months = <String>{
        AppFormatters.currentMonthIso(),
        ...siteCash.map((e) => _monthPrefix(e['date'])),
      }.toList()
        ..sort((a, b) => b.compareTo(a));

      final effectiveMonth = (_month == 'all' || months.contains(_month)) ? _month : 'all';

      final periodAll = effectiveMonth == 'all'
          ? siteCash
          : siteCash.where((e) => (e['date'] ?? '').toString().startsWith(effectiveMonth)).toList();
      final periodNonTransfer = periodAll.where((e) => e['kind'] != 'transfer').toList();

      final partyMap = {for (final p in _ctrl.parties) p['id'].toString(): p};
      final q = _search.trim().toLowerCase();

      final filtered = periodAll.where((e) {
        if (_kindFilter != 'all' && e['kind'] != _kindFilter) return false;
        if (q.isNotEmpty) {
          final pName = (partyMap[e['partyId']?.toString() ?? '']?['name'] ?? e['partyName'] ?? '')
              .toString()
              .toLowerCase();
          final cat = (e['category'] ?? '').toString().toLowerCase();
          final note = (e['note'] ?? '').toString().toLowerCase();
          if (!pName.contains(q) && !cat.contains(q) && !note.contains(q)) return false;
        }
        return true;
      }).toList()
        ..sort((a, b) => (b['date'] ?? '').toString().compareTo((a['date'] ?? '').toString()));

      // Group filtered timeline entries by date (matching HTML prototype)
      final groupedByDate = <String, List<Map<String, dynamic>>>{};
      for (final item in filtered) {
        final d = (item['date'] ?? AppFormatters.todayIso()).toString();
        groupedByDate.putIfAbsent(d, () => []).add(item);
      }
      final dateGroups = groupedByDate.entries.toList()
        ..sort((a, b) => b.key.compareTo(a.key));

      var cashNet = 0;
      var bankNet = 0;
      for (final e in siteCash) {
        final amt = _toInt(e['amount']);
        final delta = e['kind'] == 'income' ? amt : e['kind'] == 'expense' ? -amt : 0;
        if (e['method'] == 'cash') {
          cashNet += delta;
        } else {
          bankNet += delta;
        }
      }

      final periodIn = periodNonTransfer
          .where((e) => e['kind'] == 'income')
          .fold<int>(0, (s, e) => s + _toInt(e['amount']));
      final periodOut = periodNonTransfer
          .where((e) => e['kind'] == 'expense')
          .fold<int>(0, (s, e) => s + _toInt(e['amount']));

      var checkedCount = 0;
      var noteCount = 0;
      var correctedCount = 0;
      for (final e in periodNonTransfer) {
        final r = (e['review'] ?? 'checked').toString();
        if (r == 'note') {
          noteCount++;
        } else if (r == 'corrected') {
          correctedCount++;
        } else {
          checkedCount++;
        }
      }

      final partySearchQ = _partySearch.trim().toLowerCase();
      final partyRows = _ctrl.parties.map((p) {
        final pid = p['id'].toString();
        final pLower = p['name'].toString().toLowerCase();
        final linked = siteCash
            .where((e) =>
                e['partyId']?.toString() == pid ||
                (e['partyId'] == null && (e['partyName'] ?? '').toString().toLowerCase() == pLower))
            .toList();
        final rec = linked
            .where((e) => e['kind'] == 'income')
            .fold<int>(0, (s, e) => s + _toInt(e['amount']));
        final paid = linked
            .where((e) => e['kind'] == 'expense')
            .fold<int>(0, (s, e) => s + _toInt(e['amount']));
        final bal = _toInt(p['opening']) - rec + paid;
        return (p, rec, paid, bal, linked);
      }).where((row) {
        if (partySearchQ.isEmpty) return true;
        return row.$1['name'].toString().toLowerCase().contains(partySearchQ);
      }).toList()
        ..sort((a, b) => b.$4.abs().compareTo(a.$4.abs()));

      return RefreshIndicator(
        onRefresh: () => _ctrl.fetchProjects(),
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            if (_busy) const LinearProgressIndicator(minHeight: 2),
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
                          const Text('Cash balance from site entries', style: TextStyle(fontSize: 10, color: Colors.white54)),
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
                      _darkStat('Received', AppFormatters.compactInr(periodIn), AppColors.success),
                      _darkStat('Expense', AppFormatters.compactInr(periodOut), AppColors.error),
                      _darkStat('Net', AppFormatters.compactInr(periodIn - periodOut),
                          periodIn - periodOut < 0 ? AppColors.error : AppColors.primary),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Center(
                    child: Text(
                      effectiveMonth == 'all' ? 'All time' : AppFormatters.monthShortYear(effectiveMonth),
                      style: const TextStyle(fontSize: 9.5, color: Colors.white38),
                    ),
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
                    icon: const Icon(Icons.south_west_rounded, size: 15),
                    label: const Text('Receive', style: TextStyle(fontSize: 11.5)),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.dark),
                    onPressed: () => _openAddCashModal('expense'),
                    icon: const Icon(Icons.north_east_rounded, size: 15),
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
              trailing: Text('${filtered.length} entries', style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted)),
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
                        final sel = effectiveMonth == m;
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
                    options: const [
                      ('all', 'All'),
                      ('income', 'Received'),
                      ('expense', 'Expense'),
                      ('transfer', 'Transfer'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$checkedCount checked · $noteCount issue ${noteCount == 1 ? 'note' : 'notes'} · $correctedCount corrected',
                    style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted),
                  ),
                  if (effectiveMonth != 'all') ...[
                    const Divider(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _ctrl.closedMonths.contains(effectiveMonth)
                              ? '${AppFormatters.monthShortYear(effectiveMonth)} closed · read-only'
                              : '${AppFormatters.monthShortYear(effectiveMonth)} open',
                          style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                        ),
                        TextButton(
                          onPressed: () => _runMutation(
                            () => _ctrl.toggleCloseMonth(effectiveMonth),
                            _ctrl.closedMonths.contains(effectiveMonth)
                                ? '${AppFormatters.monthShortYear(effectiveMonth)} closed'
                                : '${AppFormatters.monthShortYear(effectiveMonth)} reopened',
                          ),
                          child: Text(_ctrl.closedMonths.contains(effectiveMonth) ? 'Reopen' : 'Close month'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            SectionCard(
              title: 'Party khata',
              hint: 'Opening + received − paid',
              trailing: TextButton.icon(
                onPressed: () => _openPartyFormSheet(),
                icon: const Icon(Icons.add, size: 15),
                label: Text('Add (${partyRows.length})', style: const TextStyle(fontSize: 11)),
              ),
              child: Column(
                children: [
                  InkWell(
                    onTap: () => setState(() => _partiesOpen = !_partiesOpen),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'PARTY BALANCES · ${partyRows.length}',
                            style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: AppColors.textMuted),
                          ),
                          Text(
                            _partiesOpen ? 'Hide ▴' : 'Show ▾',
                            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_partiesOpen) ...[
                    const SizedBox(height: 8),
                    TextField(
                      onChanged: (v) => setState(() => _partySearch = v),
                      decoration: const InputDecoration(hintText: 'Search party', isDense: true),
                    ),
                    const SizedBox(height: 8),
                    if (partyRows.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          'Add a party or link an entry to open its khata.',
                          style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                        ),
                      )
                    else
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
                          subtitle: Text('${_partyTypeLabels[p['type']] ?? p['type']} · ${row.$5.length} entries', style: const TextStyle(fontSize: 10)),
                          trailing: Text(
                            bal > 0
                                ? 'To receive ${AppFormatters.inr(bal)}'
                                : bal < 0
                                    ? 'To pay ${AppFormatters.inr(bal.abs())}'
                                    : 'Settled ₹0',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: bal > 0 ? AppColors.success : bal < 0 ? AppColors.error : AppColors.textMuted,
                            ),
                          ),
                        );
                      }),
                  ],
                ],
              ),
            ),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'TIMELINE · ${filtered.length} ENTRIES',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.textMuted),
                ),
                Text(
                  effectiveMonth == 'all' ? 'All time' : AppFormatters.monthShortYear(effectiveMonth),
                  style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted),
                ),
              ],
            ),
            const SizedBox(height: 6),
            InkWell(
              onTap: () => setState(() => _timelineOpen = !_timelineOpen),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'ENTRIES · ${dateGroups.length} ${dateGroups.length == 1 ? 'DAY' : 'DAYS'}',
                      style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: AppColors.textMuted),
                    ),
                    Text(
                      _timelineOpen ? 'Hide ▴' : 'Show ▾',
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
            if (_timelineOpen) ...[
              if (dateGroups.isEmpty)
                const PortalEmptyState(
                  icon: Icons.menu_book_outlined,
                  title: 'No cashbook entries',
                  subtitle: 'Record income, expenses or transfers from backend for this site.',
                )
              else
                ...dateGroups.map((group) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 4, top: 4, bottom: 5),
                        child: Text(
                          AppFormatters.mediumDate(group.key),
                          style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.textMuted),
                        ),
                      ),
                      Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          children: List.generate(group.value.length, (i) {
                            final e = group.value[i];
                            final pName = (partyMap[e['partyId']?.toString() ?? '']?['name'] ??
                                    ((e['partyName'] ?? '').toString().isNotEmpty ? e['partyName'] : 'No party'))
                                .toString();
                            final kind = (e['kind'] ?? 'expense').toString();
                            final isInc = kind == 'income';
                            final isExp = kind == 'expense';
                            final rev = (e['review'] ?? 'checked').toString();
                            final revTone = rev == 'checked' ? 'green' : rev == 'note' ? 'amber' : 'blue';

                            return Column(
                              children: [
                                if (i > 0) const Divider(height: 1),
                                InkWell(
                                  onTap: () => _openEditCashModal(e, pName),
                                  borderRadius: BorderRadius.circular(12),
                                  child: Padding(
                                    padding: const EdgeInsets.all(11),
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Container(
                                          width: 30,
                                          height: 30,
                                          margin: const EdgeInsets.only(right: 9, top: 2),
                                          decoration: BoxDecoration(
                                            color: isInc
                                                ? AppColors.successSoft
                                                : isExp
                                                    ? AppColors.errorSoft
                                                    : AppColors.infoSoft,
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Icon(
                                            isInc
                                                ? Icons.south_west_rounded
                                                : isExp
                                                    ? Icons.north_east_rounded
                                                    : Icons.swap_horiz_rounded,
                                            size: 15,
                                            color: isInc
                                                ? AppColors.success
                                                : isExp
                                                    ? AppColors.error
                                                    : AppColors.info,
                                          ),
                                        ),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text((e['category'] ?? '').toString(),
                                                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                                              Text(
                                                '$pName · ${_formatMethod(e['method'])}',
                                                style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
                                              ),
                                              if ((e['note'] ?? '').toString().isNotEmpty)
                                                Text(
                                                  e['note'].toString(),
                                                  style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
                                                ),
                                              if ((e['accountantNote'] ?? '').toString().isNotEmpty)
                                                Padding(
                                                  padding: const EdgeInsets.only(top: 2),
                                                  child: Text(
                                                    e['accountantNote'].toString(),
                                                    style: const TextStyle(fontSize: 10, color: AppColors.warning, fontWeight: FontWeight.w600),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.end,
                                          children: [
                                            Text(
                                              '${isInc ? '+' : isExp ? '−' : ''}${AppFormatters.inr((e['amount'] as num?) ?? 0)}',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w800,
                                                color: isInc ? AppColors.success : isExp ? AppColors.error : AppColors.dark,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            StatusPill.tone(rev == 'note' ? 'Issue note' : rev, revTone),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            );
                          }),
                        ),
                      ),
                    ],
                  );
                }),
            ],
          ],
        ),
      );
    });
  }
}
