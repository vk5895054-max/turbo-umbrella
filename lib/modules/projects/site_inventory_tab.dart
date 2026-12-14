import 'package:flutter/cupertino.dart' show CupertinoSlidingSegmentedControl;
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/portal_widgets.dart';
import 'projects_controller.dart';

class SiteInventoryTab extends StatefulWidget {
  final Map<String, dynamic> site;
  const SiteInventoryTab({super.key, required this.site});

  @override
  State<SiteInventoryTab> createState() => _SiteInventoryTabState();
}

class _SiteInventoryTabState extends State<SiteInventoryTab> {
  String _segment = 'all';
  bool _stockOpen = true;
  bool _ledgerOpen = true;
  bool _busy = false;
  final _ctrl = Get.find<ProjectsController>();

  int _tab = 0; // 0 = stock items, 1 = inventory ledger
  String _query = '';
  final _searchCtrl = TextEditingController();

  String get _siteId => widget.site['id'].toString();

  static const _units = [
    'bags',
    'MT',
    'kg',
    'nos',
    'trucks',
    'cft',
    'sheets',
    'sq.ft',
    'rolls',
    'metres',
    'litre',
    'units',
  ];
  static const _altUnits = [
    '',
    'bags',
    'MT',
    'kg',
    'nos',
    'trucks',
    'cft',
    'sheets',
    'sq.ft',
    'rolls',
    'metres',
    'litre',
    'units',
  ];
  static const _defaultAltUnit = {
    'bags': 'kg',
    'MT': 'kg',
    'nos': 'nos',
    'trucks': 'cft',
    'sheets': 'sq.ft',
    'rolls': 'metres',
    'kg': 'kg',
    'litre': 'litre',
  };
  static const _gstSlabs = [0, 5, 12, 18, 28];

  static const _kindLabels = {
    'received': 'Received',
    'issued': 'Issued',
    'used': 'Used',
    'requested': 'Requested',
    'transfer': 'Transfer',
  };

  static const _noteKindLabels = {
    'note': 'Note',
    'issue': 'Issue',
    'return': 'Return',
  };

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _changeTab(int tab) {
    if (tab == _tab) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _tab = tab;
      _query = '';
      _searchCtrl.clear();
    });
  }

  bool _matches(Map<String, dynamic> item, List<String> keys) {
    if (_query.isEmpty) return true;
    return keys.any((k) => (item[k] ?? '').toString().toLowerCase().contains(_query));
  }

  void _showMsg(String text, {bool isError = false}) {
    Get.snackbar(
      isError ? 'Error' : 'Inventory',
      text,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: isError ? AppColors.errorSoft : AppColors.dark,
      colorText: isError ? AppColors.error : Colors.white,
    );
  }

  Future<void> _runMutation(Future<Map<String, dynamic>> Function() action, String okMsg) async {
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

  IconData _kindIcon(String kind) {
    return switch (kind) {
      'received' => Icons.inventory_2_outlined,
      'issued' => Icons.send_outlined,
      'used' => Icons.build_outlined,
      'requested' => Icons.playlist_add_outlined,
      _ => Icons.swap_horiz_rounded,
    };
  }

  Color _kindBg(String kind) {
    return switch (kind) {
      'received' => AppColors.successSoft,
      'issued' => AppColors.infoSoft,
      'used' => const Color(0xFFF3F4F6),
      'requested' => AppColors.warningSoft,
      _ => const Color(0xFFEEF2FF),
    };
  }

  Color _kindFg(String kind) {
    return switch (kind) {
      'received' => AppColors.success,
      'issued' => AppColors.info,
      'used' => AppColors.textSecondary,
      'requested' => AppColors.warning,
      _ => const Color(0xFF4F46E5),
    };
  }

  void _openInventoryEntrySheet({
    String initialKind = 'received',
    Map<String, dynamic>? existing,
    Map<String, dynamic>? presetStock,
  }) {
    final isEdit = existing != null;
    final stockList = _ctrl.stockBySite[_siteId] ?? [];
    var kind = (existing?['kind'] ?? initialKind).toString();
    final initialName = presetStock != null
        ? (presetStock['name'] ?? '').toString()
        : (existing?['itemName'] ?? '').toString();
    var selectedStockId = presetStock != null
        ? (presetStock['id'] ?? '').toString()
        : (existing?['materialId'] ?? '').toString();
    if (selectedStockId.isEmpty && initialName.isNotEmpty) {
      final matched = stockList.firstWhereOrNull(
        (s) => s['name'].toString().toLowerCase() == initialName.toLowerCase(),
      );
      if (matched != null) selectedStockId = matched['id'].toString();
    }

    final itemCtrl = TextEditingController(text: initialName);
    final qtyCtrl = TextEditingController(text: (existing?['qty'] ?? 1).toString());
    final altQtyCtrl = TextEditingController(
      text: ((existing?['altQty'] as num?)?.toInt() ?? 0) > 0
          ? existing!['altQty'].toString()
          : '',
    );
    final amtCtrl = TextEditingController(
      text: ((existing?['amount'] as num?)?.toInt() ?? 0) > 0
          ? existing!['amount'].toString()
          : '',
    );
    final transportCtrl = TextEditingController(
      text: ((existing?['transport'] as num?)?.toInt() ?? 0) > 0
          ? existing!['transport'].toString()
          : '',
    );
    final dateCtrl = TextEditingController(
      text: (existing?['date'] ?? AppFormatters.todayIso()).toString(),
    );
    final partyCtrl = TextEditingController(
      text: (existing?['partyName'] ?? '') == '—' ? '' : (existing?['partyName'] ?? '').toString(),
    );
    final recNameCtrl = TextEditingController(
      text: (existing?['receiverName'] ?? '') == '—' ? '' : (existing?['receiverName'] ?? '').toString(),
    );
    final recPhoneCtrl = TextEditingController(text: (existing?['receiverPhone'] ?? '').toString());
    final subNameCtrl = TextEditingController(text: (existing?['subcontractorName'] ?? '').toString());
    final subPhoneCtrl = TextEditingController(text: (existing?['subcontractorPhone'] ?? '').toString());
    final noteCtrl = TextEditingController(text: (existing?['note'] ?? '').toString());

    final rawUnit = presetStock != null
        ? (presetStock['unit'] ?? 'bags').toString()
        : (existing?['unit'] ?? 'bags').toString();
    var unit = _units.contains(rawUnit) ? rawUnit : 'bags';
    var altUnit = _altUnits.contains(existing?['altUnit']?.toString() ?? '')
        ? (existing?['altUnit'] ?? '').toString()
        : (_defaultAltUnit[unit] ?? '');
    var gstRate = _gstSlabs.contains((existing?['gstRate'] as num?)?.toInt())
        ? (existing!['gstRate'] as num).toInt()
        : 28;
    var noteKind = _noteKindLabels.containsKey(existing?['noteKind']?.toString())
        ? existing!['noteKind'].toString()
        : 'note';

    final suggestions = <String>{
      ...stockList.map((s) => s['name'].toString()),
      ...(_ctrl.inventoryBySite[_siteId] ?? []).map((e) => e['itemName'].toString()),
    }.where((s) => s.trim().isNotEmpty).toList();

    showPortalSheet(
      context,
      title: isEdit
          ? 'Edit ${_kindLabels[kind]?.toLowerCase() ?? 'entry'}'
          : (kind == 'used' ? 'Use stock item' : '${_kindLabels[kind] ?? 'Inventory'} entry'),
      subtitle: '${widget.site['name']} · stock and ledger update together',
      builder: (ctx) => StatefulBuilder(
        builder: (_, setS) {
          final amt = int.tryParse(amtCtrl.text.trim()) ?? 0;
          final gst = ((amt * gstRate) / 100).round();
          final transp = int.tryParse(transportCtrl.text.trim()) ?? 0;
          final total = amt + gst + transp;
          final qtyVal = num.tryParse(qtyCtrl.text.trim()) ?? 0;

          final matchedStock = stockList.firstWhereOrNull(
            (s) =>
                (selectedStockId.isNotEmpty && s['id'].toString() == selectedStockId) ||
                (itemCtrl.text.trim().isNotEmpty &&
                    s['name'].toString().toLowerCase() == itemCtrl.text.trim().toLowerCase()),
          );
          final availableQty = (matchedStock?['quantity'] as num?)?.toInt();
          final stockUnitCost = (matchedStock?['unitCost'] as num?)?.toInt() ?? 0;
          final rawStockUnit = (matchedStock?['unit'] ?? unit).toString();
          final stockSingular = rawStockUnit.endsWith('s') && rawStockUnit.length > 3 && rawStockUnit != 'nos'
              ? rawStockUnit.substring(0, rawStockUnit.length - 1)
              : rawStockUnit;
          final unitSingular = unit.endsWith('s') && unit.length > 3 && unit != 'nos'
              ? unit.substring(0, unit.length - 1)
              : unit;
          final perUnitCost = (qtyVal > 0 && amt > 0) ? (amt / qtyVal).round() : 0;
          final perUnitLanded = (qtyVal > 0 && total > 0) ? (total / qtyVal).round() : 0;
          final dropdownVal = matchedStock != null ? matchedStock['id'].toString() : '__custom';

          final submitLabel = isEdit
              ? 'Save changes'
              : switch (kind) {
                  'used' => 'Use',
                  'received' => 'Receive',
                  'issued' => 'Issue',
                  'requested' => 'Request',
                  'transfer' => 'Transfer',
                  _ => 'Save entry',
                };

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _kindLabels.entries.map((opt) {
                    final sel = kind == opt.key;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(opt.value),
                        selected: sel,
                        onSelected: (_) => setS(() {
                          kind = opt.key;
                          if (kind == 'used' && itemCtrl.text.trim().isEmpty && stockList.isNotEmpty) {
                            final first = stockList.first;
                            selectedStockId = first['id'].toString();
                            itemCtrl.text = first['name'].toString();
                            final u = (first['unit'] ?? '').toString();
                            if (_units.contains(u)) {
                              unit = u;
                              altUnit = _defaultAltUnit[unit] ?? '';
                            }
                          }
                        }),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 10),
              if (!isEdit && stockList.isNotEmpty) ...[
                DropdownButtonFormField<String>(
                  key: ValueKey('stock_$dropdownVal'),
                  initialValue: dropdownVal,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: kind == 'used' ? 'Select item to use' : 'Select stock item (optional)',
                    isDense: true,
                  ),
                  items: [
                    ...stockList.map((s) {
                      final sq = (s['quantity'] as num?)?.toInt() ?? 0;
                      return DropdownMenuItem(
                        value: s['id'].toString(),
                        child: Text(
                          '${s['name']} · ${AppFormatters.formatNumber(sq)} ${s['unit']} available',
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }),
                    const DropdownMenuItem(
                      value: '__custom',
                      child: Text('+ Enter custom / new item name'),
                    ),
                  ],
                  onChanged: (v) {
                    setS(() {
                      if (v == null || v == '__custom') {
                        selectedStockId = '';
                        itemCtrl.clear();
                      } else {
                        selectedStockId = v;
                        final picked = stockList.firstWhereOrNull((s) => s['id'].toString() == v);
                        if (picked != null) {
                          itemCtrl.text = picked['name'].toString();
                          final pickedUnit = (picked['unit'] ?? '').toString();
                          if (_units.contains(pickedUnit)) {
                            unit = pickedUnit;
                            altUnit = _defaultAltUnit[unit] ?? '';
                          }
                        }
                      }
                    });
                  },
                ),
                const SizedBox(height: 10),
              ],
              if (isEdit || dropdownVal == '__custom') ...[
                TextField(
                  controller: itemCtrl,
                  enabled: !isEdit,
                  onChanged: (_) => setS(() => selectedStockId = ''),
                  decoration: const InputDecoration(
                    labelText: 'Item name',
                    hintText: 'Cement, steel, bricks…',
                    isDense: true,
                  ),
                ),
                if (!isEdit && suggestions.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: suggestions.take(8).map((name) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ActionChip(
                            label: Text(name, style: const TextStyle(fontSize: 10.5)),
                            visualDensity: VisualDensity.compact,
                            onPressed: () {
                              final match = stockList.firstWhereOrNull((s) => s['name'].toString() == name);
                              setS(() {
                                itemCtrl.text = name;
                                selectedStockId = match != null ? match['id'].toString() : '';
                                if (match != null && _units.contains(match['unit']?.toString())) {
                                  unit = match['unit'].toString();
                                  altUnit = _defaultAltUnit[unit] ?? '';
                                }
                              });
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
              ],
              if (matchedStock != null && !isEdit) ...[
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: (kind == 'used' || kind == 'issued') &&
                            availableQty != null &&
                            qtyVal > availableQty
                        ? AppColors.errorSoft
                        : const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: (kind == 'used' || kind == 'issued') &&
                              availableQty != null &&
                              qtyVal > availableQty
                          ? AppColors.error.withValues(alpha: 0.4)
                          : AppColors.border,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${matchedStock['name']}',
                              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                            ),
                            if (stockUnitCost > 0)
                              Text(
                                '1 $stockSingular cost: ${AppFormatters.inr(stockUnitCost)}',
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                          ],
                        ),
                      ),
                      Text(
                        'Available: ${AppFormatters.formatNumber(availableQty ?? 0)} ${matchedStock['unit']}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: (kind == 'used' || kind == 'issued') &&
                                  availableQty != null &&
                                  qtyVal > availableQty
                              ? AppColors.error
                              : AppColors.success,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: qtyCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setS(() {}),
                      decoration: InputDecoration(
                        labelText: kind == 'used' ? 'Quantity to use' : 'Quantity',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      key: ValueKey('unit_$unit'),
                      initialValue: unit,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Unit of measurement', isDense: true),
                      items: _units.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
                      onChanged: isEdit
                          ? null
                          : (v) => setS(() {
                                unit = v ?? unit;
                                if (_defaultAltUnit.containsKey(unit)) {
                                  altUnit = _defaultAltUnit[unit]!;
                                }
                              }),
                    ),
                  ),
                ],
              ),
              if (kind == 'used') ...[
                const SizedBox(height: 10),
                TextField(
                  controller: dateCtrl,
                  decoration: const InputDecoration(labelText: 'Date (YYYY-MM-DD)', isDense: true),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Used for / Note',
                    hintText: 'Slab casting — Block A…',
                    isDense: true,
                  ),
                ),
              ],
              if (kind != 'used') ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        key: ValueKey('alt_unit_$altUnit'),
                        initialValue: altUnit,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Alternative unit', isDense: true),
                        items: _altUnits
                            .map((u) => DropdownMenuItem(value: u, child: Text(u.isEmpty ? 'None' : u)))
                            .toList(),
                        onChanged: (v) => setS(() => altUnit = v ?? ''),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: altQtyCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Alternative qty',
                          hintText: 'Optional',
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: amtCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setS(() {}),
                        decoration: const InputDecoration(labelText: 'Amount without GST (₹)', isDense: true),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: gstRate,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'GST slab', isDense: true),
                        items: _gstSlabs.map((g) => DropdownMenuItem(value: g, child: Text('$g%'))).toList(),
                        onChanged: (v) => setS(() => gstRate = v ?? gstRate),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: transportCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setS(() {}),
                        decoration: const InputDecoration(labelText: 'Transport cost (₹)', isDense: true),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: dateCtrl,
                        decoration: const InputDecoration(labelText: 'Date (YYYY-MM-DD)', isDense: true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Amount', style: TextStyle(fontSize: 11.5)),
                          Text(AppFormatters.inr(amt), style: const TextStyle(fontSize: 11.5)),
                        ],
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('GST $gstRate%', style: const TextStyle(fontSize: 11.5)),
                          Text(AppFormatters.inr(gst), style: const TextStyle(fontSize: 11.5)),
                        ],
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Transport', style: TextStyle(fontSize: 11.5)),
                          Text(AppFormatters.inr(transp), style: const TextStyle(fontSize: 11.5)),
                        ],
                      ),
                      const Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                          Text(AppFormatters.inr(total), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                        ],
                      ),
                      if (perUnitCost > 0) ...[
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '1 $unitSingular cost${perUnitLanded != perUnitCost ? ' (ex-GST)' : ''}',
                              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                            ),
                            Text(
                              AppFormatters.inr(perUnitCost),
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                        if (perUnitLanded != perUnitCost)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '1 $unitSingular cost (incl. GST/transp)',
                                style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                              ),
                              Text(
                                AppFormatters.inr(perUnitLanded),
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: partyCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Party name',
                    hintText: 'Supplier, contractor, client…',
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: recNameCtrl,
                        decoration: const InputDecoration(labelText: 'Received by', isDense: true),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: recPhoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(labelText: 'Receiver phone', hintText: '+91…', isDense: true),
                      ),
                    ),
                  ],
                ),
                if (kind == 'issued') ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: subNameCtrl,
                          decoration: const InputDecoration(labelText: 'Subcontractor', isDense: true),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: subPhoneCtrl,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(labelText: 'Subcontractor phone', isDense: true),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 10),
                const Text('Note type', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textMuted)),
                const SizedBox(height: 4),
                SegmentedBar<String>(
                  value: noteKind,
                  onChanged: (v) => setS(() => noteKind = v),
                  options: const [('note', 'Note'), ('issue', 'Issue'), ('return', 'Return')],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  decoration: InputDecoration(
                    labelText: 'Note',
                    hintText: noteKind == 'return' ? 'Returned from…' : 'GRN or delivery note…',
                    isDense: true,
                  ),
                ),
              ],
              if (kind == 'received' || kind == 'used' || kind == 'issued') ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    kind == 'used' && availableQty != null
                        ? 'Using ${qtyVal.round()} $unit${stockUnitCost > 0 ? ' (1 $stockSingular: ${AppFormatters.inr(stockUnitCost)} · value ${AppFormatters.inr((qtyVal * stockUnitCost).round())})' : ''} updates ${itemCtrl.text.trim()} stock: $availableQty → ${(availableQty - qtyVal.round()).clamp(0, 999999)} $unit.'
                        : kind == 'received' && perUnitCost > 0
                            ? 'Receiving ${qtyVal.round()} $unit at ${AppFormatters.inr(perUnitCost)}/$unitSingular adds stock immediately.'
                            : 'Saving updates stock immediately: received adds ${qtyVal.round()} $unit, used or issued cuts it.',
                    style: const TextStyle(fontSize: 10.5, color: AppColors.dark),
                  ),
                ),
              ],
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
                        final name = itemCtrl.text.trim();
                        final qty = double.tryParse(qtyCtrl.text.trim()) ?? 0;
                        if (name.isEmpty) {
                          _showMsg('Select or enter the item name', isError: true);
                          return;
                        }
                        if (qty <= 0) {
                          _showMsg('Enter a valid quantity', isError: true);
                          return;
                        }
                        final payload = kind == 'used'
                            ? <String, dynamic>{
                                if (selectedStockId.isNotEmpty) 'materialId': selectedStockId,
                                'kind': kind,
                                'itemName': name,
                                'unit': unit,
                                'qty': qty,
                                'amount': 0,
                                'gstRate': 0,
                                'transport': 0,
                                'date': dateCtrl.text.trim().isEmpty
                                    ? AppFormatters.todayIso()
                                    : dateCtrl.text.trim(),
                                'note': noteCtrl.text.trim(),
                                'noteKind': 'note',
                              }
                            : <String, dynamic>{
                                if (selectedStockId.isNotEmpty) 'materialId': selectedStockId,
                                'kind': kind,
                                'itemName': name,
                                'unit': unit,
                                'altUnit': altUnit,
                                'altQty': double.tryParse(altQtyCtrl.text.trim()) ?? 0,
                                'qty': qty,
                                'amount': amt,
                                'gstRate': gstRate,
                                'transport': transp,
                                'date': dateCtrl.text.trim().isEmpty
                                    ? AppFormatters.todayIso()
                                    : dateCtrl.text.trim(),
                                'partyName': partyCtrl.text.trim().isEmpty ? '—' : partyCtrl.text.trim(),
                                'receiverName': recNameCtrl.text.trim(),
                                'receiverPhone': recPhoneCtrl.text.trim(),
                                if (kind == 'issued' && subNameCtrl.text.trim().isNotEmpty)
                                  'subcontractorName': subNameCtrl.text.trim(),
                                if (kind == 'issued' && subPhoneCtrl.text.trim().isNotEmpty)
                                  'subcontractorPhone': subPhoneCtrl.text.trim(),
                                'note': noteCtrl.text.trim(),
                                'noteKind': noteKind,
                              };
                        Navigator.pop(ctx);
                        if (isEdit) {
                          await _runMutation(
                            () => _ctrl.updateInventoryEntry(_siteId, existing['id'].toString(), payload),
                            '$name entry updated',
                          );
                        } else {
                          await _runMutation(
                            () => _ctrl.createInventoryEntry(_siteId, payload),
                            '${_kindLabels[kind]} ${qty.round()} $unit of $name',
                          );
                        }
                      },
                      child: Text(submitLabel),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  void _openEditStockSheet(Map<String, dynamic> stockItem) {
    final sid = stockItem['id'].toString();
    final nameCtrl = TextEditingController(text: (stockItem['name'] ?? '').toString());
    final rateCtrl = TextEditingController(text: (stockItem['unitCost'] ?? 0).toString());
    final minCtrl = TextEditingController(text: (stockItem['minThreshold'] ?? 0).toString());
    final supplierCtrl = TextEditingController(text: (stockItem['supplier'] ?? '').toString());
    var unit = _units.contains(stockItem['unit']?.toString())
        ? stockItem['unit'].toString()
        : 'units';

    showPortalSheet(
      context,
      title: (stockItem['name'] ?? 'Stock item').toString(),
      subtitle: 'Edit stock settings or remove from site',
      builder: (ctx) => StatefulBuilder(
        builder: (_, setS) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Item name', isDense: true),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: unit,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Unit', isDense: true),
                    items: _units.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
                    onChanged: (v) => setS(() => unit = v ?? unit),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: rateCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Unit rate (₹)', isDense: true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: minCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Min threshold', isDense: true),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: supplierCtrl,
                    decoration: const InputDecoration(labelText: 'Supplier', isDense: true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: AppColors.error),
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await _runMutation(
                        () => _ctrl.deleteStockItem(_siteId, sid),
                        'Removed ${stockItem['name']} from site stock',
                      );
                    },
                    icon: const Icon(Icons.delete_outline, size: 17),
                    label: const Text('Remove item'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      if (nameCtrl.text.trim().isEmpty) return;
                      Navigator.pop(ctx);
                      await _runMutation(
                        () => _ctrl.updateStockItem(_siteId, sid, {
                          'name': nameCtrl.text.trim(),
                          'unit': unit,
                          'unitCost': double.tryParse(rateCtrl.text.trim()) ?? 0,
                          'minThreshold': double.tryParse(minCtrl.text.trim()) ?? 0,
                          'supplier': supplierCtrl.text.trim(),
                        }),
                        'Stock item updated',
                      );
                    },
                    child: const Text('Save changes'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _openLedgerDetailSheet(Map<String, dynamic> entry) {
    final eid = entry['id'].toString();
    final accNoteCtrl = TextEditingController(text: (entry['accountantNote'] ?? '').toString());
    var billPaid = entry['billPaid'] == true;
    final total = AppFormatters.calcBillTotal(
      amount: (entry['amount'] as num?) ?? 0,
      gstRate: (entry['gstRate'] as num?) ?? 0,
      transport: (entry['transport'] as num?) ?? 0,
    );

    showPortalSheet(
      context,
      title: (entry['itemName'] ?? 'Entry').toString(),
      subtitle: '${_kindLabels[entry['kind']] ?? entry['kind']} · ${AppFormatters.shortDate(entry['date'].toString())}',
      builder: (ctx) => StatefulBuilder(
        builder: (_, setS) => Column(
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
                    entry['kind'] == 'used'
                        ? '-${entry['qty']} ${entry['unit']}'
                        : AppFormatters.inr(total),
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 2),
                  if (entry['kind'] != 'used')
                    Text(
                      '${entry['qty']} ${entry['unit']} · ${entry['partyName']}',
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
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _openInventoryEntrySheet(existing: entry);
                    },
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text('Edit entry'),
                  ),
                ),
                if (entry['kind'] != 'used') ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final nextPaid = !billPaid;
                        setS(() => billPaid = nextPaid);
                        await _ctrl.updateInventoryEntry(_siteId, eid, {'billPaid': nextPaid});
                      },
                      child: Text(billPaid ? 'Bill paid ✓' : 'Mark bill paid'),
                    ),
                  ),
                ],
              ],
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
                      await _runMutation(
                        () => _ctrl.updateInventoryEntry(_siteId, eid, {
                          'review': 'checked',
                          'accountantNote': null,
                        }),
                        'Marked checked',
                      );
                    },
                    child: const Text('Checked'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await _runMutation(
                        () => _ctrl.updateInventoryEntry(_siteId, eid, {
                          'review': 'corrected',
                          'accountantNote': null,
                        }),
                        'Marked corrected',
                      );
                    },
                    child: const Text('Corrected'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            TextField(
              controller: accNoteCtrl,
              decoration: const InputDecoration(labelText: 'Issue note…', isDense: true),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      if (accNoteCtrl.text.trim().isEmpty) return;
                      Navigator.pop(ctx);
                      await _runMutation(
                        () => _ctrl.updateInventoryEntry(_siteId, eid, {
                          'review': 'note',
                          'accountantNote': accNoteCtrl.text.trim(),
                        }),
                        'Issue note saved',
                      );
                    },
                    child: const Text('Issue note'),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.error),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await _runMutation(
                      () => _ctrl.deleteInventoryEntry(_siteId, eid),
                      'Inventory entry deleted',
                    );
                  },
                  icon: const Icon(Icons.delete_outline, size: 17),
                  label: const Text('Delete'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final stock = _ctrl.stockBySite[_siteId] ?? [];
      final ledger = _ctrl.inventoryBySite[_siteId] ?? [];

      final totalValue = stock.fold<double>(
        0,
        (s, item) => s + ((item['quantity'] as num?) ?? 0) * ((item['unitCost'] as num?) ?? 0),
      );
      final lowCount = stock.where((s) {
        final q = (s['quantity'] as num?) ?? 0;
        final m = (s['minThreshold'] as num?) ?? 0;
        return q < m;
      }).length;
      final awaitingCount = ledger
          .where((e) => (e['kind'] == 'requested' || e['kind'] == 'transfer') && e['available'] != true)
          .length;

      final visibleStock = stock.where((s) => _matches(s, ['name', 'supplier'])).toList();

      final filteredLedger = ledger
          .where((e) => _segment == 'all' || e['kind'] == _segment)
          .where((e) => _matches(e, [
                'itemName',
                'partyName',
                'receiverName',
                'subcontractorName',
                'note',
                'date',
              ]))
          .toList()
        ..sort((a, b) => (b['date'] ?? '').toString().compareTo((a['date'] ?? '').toString()));

      return GestureDetector(
        onHorizontalDragEnd: (d) {
          final v = d.primaryVelocity ?? 0;
          if (v < -300) _changeTab(1);
          if (v > 300) _changeTab(0);
        },
        child: RefreshIndicator(
          onRefresh: () => _ctrl.loadSiteData(_siteId),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(14),
            children: [
              if (_busy) const LinearProgressIndicator(minHeight: 2),
              _tabSlider(),
              const SizedBox(height: 10),
              _searchBar(),
              const SizedBox(height: 10),

              // ───────────── STOCK ITEMS ─────────────
              if (_tab == 0) ...[
                SectionCard(
                  title: 'Stock on site',
                  hint: '${stock.length} ${stock.length == 1 ? 'item' : 'items'} · ${lowCount == 0 ? 'all above minimum' : '$lowCount below minimum'}',
                  trailing: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.dark,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    ),
                    onPressed: () => _openInventoryEntrySheet(initialKind: 'received'),
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: const Text('Add entry', style: TextStyle(fontSize: 11.5)),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          _metric('Value', AppFormatters.compactInr(totalValue)),
                          _metric('Items', '${stock.length}'),
                          _metric('Low', '$lowCount'),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const Divider(height: 1),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _openInventoryEntrySheet(initialKind: 'received'),
                              icon: const Icon(Icons.inventory_2_outlined, size: 14),
                              label: const Text('Receive', style: TextStyle(fontSize: 11.5)),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _openInventoryEntrySheet(initialKind: 'used'),
                              icon: const Icon(Icons.build_outlined, size: 14),
                              label: const Text('Use', style: TextStyle(fontSize: 11.5)),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _openInventoryEntrySheet(initialKind: 'requested'),
                              icon: const Icon(Icons.playlist_add_outlined, size: 14),
                              label: const Text('Request', style: TextStyle(fontSize: 11.5)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                InkWell(
                  onTap: () => setState(() => _stockOpen = !_stockOpen),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'STOCK ITEMS · ${visibleStock.length}',
                          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.textMuted),
                        ),
                        Text(
                          _stockOpen ? 'Hide ▴' : 'Show ▾',
                          style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_stockOpen) ...[
                  if (stock.isEmpty)
                    PortalEmptyState(
                      icon: Icons.inventory_2_outlined,
                      title: 'No stock on site yet',
                      subtitle: 'Receive a delivery from the backend catalog or add a new item.',
                      action: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.dark),
                        onPressed: () => _openInventoryEntrySheet(initialKind: 'received'),
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text('Receive stock'),
                      ),
                    )
                  else if (visibleStock.isEmpty)
                    _noResults()
                  else
                    ...visibleStock.map(_stockCard),
                ],
              ]

              // ───────────── INVENTORY LEDGER ─────────────
              else ...[
                SectionCard(
                  title: 'Inventory ledger',
                  hint: '${ledger.length} ${ledger.length == 1 ? 'entry' : 'entries'} · $awaitingCount awaiting delivery',
                  trailing: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    ),
                    onPressed: () => _openInventoryEntrySheet(
                      initialKind: _segment == 'all' ? 'received' : _segment,
                    ),
                    icon: const Icon(Icons.add, size: 15),
                    label: const Text('New entry', style: TextStyle(fontSize: 11)),
                  ),
                  child: Column(
                    children: [
                      InkWell(
                        onTap: () => setState(() => _ledgerOpen = !_ledgerOpen),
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
                                'MOVEMENTS · ${filteredLedger.length}',
                                style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: AppColors.textMuted),
                              ),
                              Text(
                                _ledgerOpen ? 'Hide ▴' : 'Show ▾',
                                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_ledgerOpen) ...[
                        const SizedBox(height: 10),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              ('all', 'All'),
                              ('received', 'Received'),
                              ('issued', 'Issued'),
                              ('used', 'Used'),
                              ('requested', 'Requests'),
                              ('transfer', 'Transfers'),
                            ].map((seg) {
                              final sel = _segment == seg.$1;
                              final cnt = seg.$1 == 'all'
                                  ? ledger.length
                                  : ledger.where((e) => e['kind'] == seg.$1).length;
                              return Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  label: Text('${seg.$2} $cnt'),
                                  selected: sel,
                                  onSelected: (_) => setState(() => _segment = seg.$1),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (filteredLedger.isEmpty && _query.isNotEmpty)
                          _noResults()
                        else if (filteredLedger.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: Column(
                              children: [
                                Text(
                                  ledger.isEmpty ? 'No entries yet.' : 'No entries in this segment.',
                                  style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                                ),
                                const SizedBox(height: 8),
                                OutlinedButton(
                                  onPressed: () => ledger.isNotEmpty
                                      ? setState(() => _segment = 'all')
                                      : _openInventoryEntrySheet(initialKind: 'received'),
                                  child: Text(ledger.isNotEmpty ? 'Show all entries' : 'Log first entry'),
                                ),
                              ],
                            ),
                          )
                        else
                          ...filteredLedger.map(_ledgerCard),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    });
  }

  Widget _tabSlider() {
    Widget label(String text) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
        );

    return SizedBox(
      width: double.infinity,
      child: CupertinoSlidingSegmentedControl<int>(
        groupValue: _tab,
        backgroundColor: const Color(0xFFF3F4F6),
        thumbColor: Colors.white,
        children: {0: label('Stock items'), 1: label('Inventory ledger')},
        onValueChanged: (v) => _changeTab(v ?? 0),
      ),
    );
  }

  Widget _searchBar() {
    return TextField(
      controller: _searchCtrl,
      onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: _tab == 0 ? 'Search item or supplier…' : 'Search item, party, note…',
        prefixIcon: const Icon(Icons.search, size: 18),
        suffixIcon: _query.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.close, size: 16),
                onPressed: () => setState(() {
                  _query = '';
                  _searchCtrl.clear();
                }),
              ),
        isDense: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _noResults() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: Text(
          'No results for "${_searchCtrl.text.trim()}"',
          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
        ),
      ),
    );
  }

  Widget _stockCard(Map<String, dynamic> s) {
    final sid = s['id'].toString();
    final qty = (s['quantity'] as num?)?.toInt() ?? 0;
    final min = (s['minThreshold'] as num?)?.toInt() ?? 0;
    final cost = (s['unitCost'] as num?)?.toInt() ?? 0;
    final isLow = qty < min;
    final supplier = (s['supplier'] ?? '').toString().trim();

    return InkWell(
      onTap: () => _openEditStockSheet(s),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isLow ? const Color(0xFFFEF2F2) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isLow ? AppColors.error.withValues(alpha: 0.4) : AppColors.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              (s['name'] ?? '').toString(),
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                            ),
                          ),
                          if (isLow) ...[
                            const SizedBox(width: 6),
                            StatusPill.tone('Low', 'red'),
                          ],
                        ],
                      ),
                      Text(
                        '${supplier.isEmpty ? 'Supplier' : supplier} · ${AppFormatters.inr(cost)}/${s['unit']}${min > 0 ? ' · min $min' : ''}',
                        style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline, size: 20),
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    if (qty <= 0) {
                      _showMsg('${s['name']} is already out of stock', isError: true);
                      return;
                    }
                    _runMutation(
                      () => _ctrl.adjustStock(_siteId, sid, -1),
                      '−1 ${s['unit']} ${s['name']} used',
                    );
                  },
                ),
                SizedBox(
                  width: 52,
                  child: Column(
                    children: [
                      Text(
                        AppFormatters.formatNumber(qty),
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                      ),
                      Text((s['unit'] ?? '').toString(), style: const TextStyle(fontSize: 9, color: AppColors.textMuted)),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline, size: 20),
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _runMutation(
                    () => _ctrl.adjustStock(_siteId, sid, 1),
                    '+1 ${s['unit']} ${s['name']} added to stock',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Tap card to edit · +/- logs movement', style: TextStyle(fontSize: 10, color: AppColors.textMuted)),
                Text(AppFormatters.inr(qty * cost), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _openInventoryEntrySheet(initialKind: 'used', presetStock: s),
                    icon: const Icon(Icons.build_outlined, size: 14),
                    label: const Text('Use', style: TextStyle(fontSize: 11.5)),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _openInventoryEntrySheet(initialKind: 'issued', presetStock: s),
                    icon: const Icon(Icons.send_outlined, size: 14),
                    label: const Text('Issue', style: TextStyle(fontSize: 11.5)),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _openInventoryEntrySheet(initialKind: 'received', presetStock: s),
                    icon: const Icon(Icons.add, size: 14),
                    label: const Text('Receive', style: TextStyle(fontSize: 11.5)),
                  ),
                ),
              ],
            ),
            if (isLow) ...[
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.errorSoft,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Below minimum${min > 0 ? ' of ${AppFormatters.formatNumber(min)} ${s['unit']}' : ''} — reorder soon',
                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.error),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _ledgerCard(Map<String, dynamic> e) {
    final eid = e['id'].toString();
    final kind = (e['kind'] ?? 'received').toString();
    final amt = (e['amount'] as num?)?.toInt() ?? 0;
    final gstSlab = (e['gstRate'] as num?)?.toInt() ?? 0;
    final gstAmt = ((amt * gstSlab) / 100).round();
    final transp = (e['transport'] as num?)?.toInt() ?? 0;
    final total = AppFormatters.calcBillTotal(
      amount: amt,
      gstRate: gstSlab,
      transport: transp,
    );
    final awaiting = (kind == 'requested' || kind == 'transfer') && e['available'] != true;
    final noteKind = (e['noteKind'] ?? 'note').toString();
    final altQty = (e['altQty'] as num?)?.toInt() ?? 0;
    final altUnit = (e['altUnit'] ?? '').toString();
    final recName = (e['receiverName'] ?? '—').toString();
    final subName = (e['subcontractorName'] ?? '').toString();
    final subPhone = (e['subcontractorPhone'] ?? '').toString();

    return InkWell(
      onTap: () => _openLedgerDetailSheet(e),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  margin: const EdgeInsets.only(top: 2, right: 8),
                  decoration: BoxDecoration(
                    color: _kindBg(kind),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(_kindIcon(kind), size: 16, color: _kindFg(kind)),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (e['itemName'] ?? '').toString(),
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                      ),
                      Text(
                        kind == 'used'
                            ? '${_kindLabels[kind] ?? kind} · ${AppFormatters.shortDate(e['date'].toString())}'
                            : '${_kindLabels[kind] ?? kind} · ${e['partyName']} · ${AppFormatters.shortDate(e['date'].toString())}',
                        style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted),
                      ),
                      if (kind != 'used')
                        Text(
                          '${e['qty']} ${e['unit']}${altQty > 0 && altUnit.isNotEmpty ? ' ($altQty $altUnit)' : ''}${recName == '—' ? '' : ' · $recName'}',
                          style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary),
                        ),
                      if (kind != 'used' && subName.isNotEmpty)
                        Text(
                          'Subcontractor: $subName${subPhone.isNotEmpty ? ' · $subPhone' : ''}',
                          style: const TextStyle(fontSize: 10, color: AppColors.info, fontWeight: FontWeight.w600),
                        ),
                      if ((e['note'] ?? '').toString().isNotEmpty)
                        Text(
                          e['note'].toString(),
                          style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
                        ),
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: [
                          StatusPill.tone(
                            _kindLabels[kind] ?? kind,
                            kind == 'received'
                                ? 'green'
                                : kind == 'issued'
                                    ? 'blue'
                                    : kind == 'requested'
                                        ? 'amber'
                                        : 'gray',
                          ),
                          if (kind != 'used') ...[
                            StatusPill.tone(
                              _noteKindLabels[noteKind] ?? 'Note',
                              noteKind == 'issue'
                                  ? 'red'
                                  : noteKind == 'return'
                                      ? 'blue'
                                      : 'gray',
                            ),
                            StatusPill.tone(
                              gstSlab > 0 && amt > 0 ? 'GST $gstSlab% · ${AppFormatters.inr(gstAmt)}' : 'No GST',
                              'gray',
                            ),
                            if (transp > 0)
                              StatusPill.tone('Transport ${AppFormatters.inr(transp)}', 'gray'),
                          ],
                          if (kind == 'received')
                            StatusPill.tone(
                              e['available'] == true ? 'Available' : 'Not available',
                              e['available'] == true ? 'green' : 'gray',
                            ),
                          if (kind == 'requested' || kind == 'transfer')
                            StatusPill.tone(
                              e['available'] == true ? 'Added' : 'Pending',
                              e['available'] == true ? 'green' : 'amber',
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      kind == 'used' ? '-${e['qty']} ${e['unit']}' : AppFormatters.inr(total),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: kind == 'used' ? AppColors.error : null,
                      ),
                    ),
                    if (kind != 'used' && gstSlab > 0 && amt > 0)
                      Text(
                        '${AppFormatters.inr(amt)} + GST',
                        style: const TextStyle(fontSize: 9, color: AppColors.textMuted),
                      ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 17, color: AppColors.error),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => _runMutation(
                        () => _ctrl.deleteInventoryEntry(_siteId, eid),
                        'Entry deleted',
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (awaiting) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => _runMutation(
                    () => _ctrl.markInventoryReceived(_siteId, eid),
                    '${e['itemName']} received into stock',
                  ),
                  child: Text('Mark received · add ${e['qty']} ${e['unit']} to stock'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _metric(String label, String val) {
    return Expanded(
      child: Column(
        children: [
          Text(label.toUpperCase(), style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: AppColors.textMuted)),
          const SizedBox(height: 3),
          Text(val, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}