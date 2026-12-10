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
  final _ctrl = Get.find<ProjectsController>();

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
  static const _gstSlabs = [0, 5, 12, 18, 28];

  void _openInventoryEntrySheet(String initialKind) {
    var kind = initialKind;
    final itemCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '1');
    final amtCtrl = TextEditingController();
    final transportCtrl = TextEditingController();
    final partyCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final subNameCtrl = TextEditingController();
    var unit = 'bags';
    var gstRate = 28;
    var noteKind = 'note';

    showPortalSheet(
      context,
      title: 'Inventory entry',
      subtitle: '${widget.site['name']} · stock and ledger update together',
      builder: (ctx) => StatefulBuilder(
        builder: (_, setS) {
          final amt = int.tryParse(amtCtrl.text.trim()) ?? 0;
          final gst = ((amt * gstRate) / 100).round();
          final transp = int.tryParse(transportCtrl.text.trim()) ?? 0;
          final total = amt + gst + transp;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ('received', 'Received'),
                    ('issued', 'Issued'),
                    ('used', 'Used'),
                    ('requested', 'Requested'),
                    ('transfer', 'Transfer'),
                  ].map((opt) {
                    final sel = kind == opt.$1;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(opt.$2),
                        selected: sel,
                        onSelected: (_) => setS(() => kind = opt.$1),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: itemCtrl,
                decoration: const InputDecoration(labelText: 'Item name', hintText: 'Cement, steel, bricks…'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: qtyCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Quantity'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: unit,
                      decoration: const InputDecoration(labelText: 'Unit'),
                      items: _units.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
                      onChanged: (v) => setS(() => unit = v ?? unit),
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
                      decoration: const InputDecoration(labelText: 'Amount without GST (₹)'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      initialValue: gstRate,
                      decoration: const InputDecoration(labelText: 'GST slab'),
                      items: _gstSlabs.map((g) => DropdownMenuItem(value: g, child: Text('$g%'))).toList(),
                      onChanged: (v) => setS(() => gstRate = v ?? gstRate),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: transportCtrl,
                keyboardType: TextInputType.number,
                onChanged: (_) => setS(() {}),
                decoration: const InputDecoration(labelText: 'Transport cost (₹)'),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FAFB),
                  borderRadius: BorderRadius.circular(10),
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
                  ],
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: partyCtrl,
                decoration: const InputDecoration(labelText: 'Party name', hintText: 'Supplier, contractor…'),
              ),
              if (kind == 'issued') ...[
                const SizedBox(height: 10),
                TextField(
                  controller: subNameCtrl,
                  decoration: const InputDecoration(labelText: 'Subcontractor'),
                ),
              ],
              const SizedBox(height: 10),
              SegmentedBar<String>(
                value: noteKind,
                onChanged: (v) => setS(() => noteKind = v),
                options: const [('note', 'Note'), ('issue', 'Issue'), ('return', 'Return')],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(labelText: 'Note', hintText: 'GRN or delivery note…'),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    final name = itemCtrl.text.trim();
                    final qty = int.tryParse(qtyCtrl.text.trim()) ?? 0;
                    if (name.isEmpty || qty <= 0) return;
                    Navigator.pop(ctx);
                    await _ctrl.createInventoryEntry(_siteId, {
                      'kind': kind,
                      'itemName': name,
                      'unit': unit,
                      'qty': qty,
                      'amount': int.tryParse(amtCtrl.text.trim()) ?? 0,
                      'gstRate': gstRate,
                      'transport': int.tryParse(transportCtrl.text.trim()) ?? 0,
                      'partyName': partyCtrl.text.trim().isEmpty ? '—' : partyCtrl.text.trim(),
                      if (kind == 'issued' && subNameCtrl.text.trim().isNotEmpty)
                        'subcontractorName': subNameCtrl.text.trim(),
                      'note': noteCtrl.text.trim(),
                      'noteKind': noteKind,
                    });
                  },
                  child: const Text('Save entry'),
                ),
              ),
            ],
          );
        },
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

      final filteredLedger = _segment == 'all'
          ? ledger
          : ledger.where((e) => e['kind'] == _segment).toList();

      return ListView(
        padding: const EdgeInsets.all(14),
        children: [
          SectionCard(
            title: 'Stock on site',
            hint: '${stock.length} items · ${lowCount == 0 ? 'all above minimum' : '$lowCount below minimum'}',
            trailing: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.dark,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              ),
              onPressed: () => _openInventoryEntrySheet('received'),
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
                      child: OutlinedButton(
                        onPressed: () => _openInventoryEntrySheet('received'),
                        child: const Text('Receive', style: TextStyle(fontSize: 11.5)),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _openInventoryEntrySheet('used'),
                        child: const Text('Use', style: TextStyle(fontSize: 11.5)),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _openInventoryEntrySheet('requested'),
                        child: const Text('Request', style: TextStyle(fontSize: 11.5)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'STOCK ITEMS · ${stock.length}',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.textMuted),
              ),
              TextButton(
                onPressed: () => setState(() => _stockOpen = !_stockOpen),
                child: Text(_stockOpen ? 'Hide ▴' : 'Show ▾'),
              ),
            ],
          ),
          if (_stockOpen)
            ...stock.map((s) {
              final sid = s['id'].toString();
              final qty = (s['quantity'] as num?)?.toInt() ?? 0;
              final min = (s['minThreshold'] as num?)?.toInt() ?? 0;
              final cost = (s['unitCost'] as num?)?.toInt() ?? 0;
              final isLow = qty < min;

              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isLow ? const Color(0xFFFEF2F2) : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: isLow ? AppColors.error.withValues(alpha: 0.4) : AppColors.border),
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
                                '${s['supplier']} · ${AppFormatters.inr(cost)}/${s['unit']}${min > 0 ? ' · min $min' : ''}',
                                style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline, size: 20),
                          visualDensity: VisualDensity.compact,
                          onPressed: () => _ctrl.adjustStock(_siteId, sid, -1),
                        ),
                        SizedBox(
                          width: 48,
                          child: Column(
                            children: [
                              Text('$qty', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                              Text((s['unit'] ?? '').toString(), style: const TextStyle(fontSize: 9, color: AppColors.textMuted)),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline, size: 20),
                          visualDensity: VisualDensity.compact,
                          onPressed: () => _ctrl.adjustStock(_siteId, sid, 1),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('One tap logs the movement', style: TextStyle(fontSize: 10, color: AppColors.textMuted)),
                        Text(AppFormatters.inr(qty * cost), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ],
                ),
              );
            }),

          const SizedBox(height: 6),
          SectionCard(
            title: 'Inventory ledger',
            hint: '${ledger.length} entries · $awaitingCount awaiting delivery',
            trailing: IconButton(
              icon: Icon(_ledgerOpen ? Icons.expand_less : Icons.expand_more),
              onPressed: () => setState(() => _ledgerOpen = !_ledgerOpen),
            ),
            child: !_ledgerOpen
                ? const SizedBox.shrink()
                : Column(
                    children: [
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
                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                label: Text(seg.$2),
                                selected: sel,
                                onSelected: (_) => setState(() => _segment = seg.$1),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (filteredLedger.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Text('No entries in this segment.', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                        )
                      else
                        ...filteredLedger.map((e) {
                          final eid = e['id'].toString();
                          final kind = (e['kind'] ?? 'received').toString();
                          final total = AppFormatters.calcBillTotal(
                            amount: (e['amount'] as num?) ?? 0,
                            gstRate: (e['gstRate'] as num?) ?? 0,
                            transport: (e['transport'] as num?) ?? 0,
                          );
                          final awaiting = (kind == 'requested' || kind == 'transfer') && e['available'] != true;

                          return Container(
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
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text((e['itemName'] ?? '').toString(),
                                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                                          Text(
                                            '$kind · ${e['partyName']} · ${AppFormatters.shortDate(e['date'].toString())}',
                                            style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted),
                                          ),
                                          Text(
                                            '${e['qty']} ${e['unit']} · ${e['receiverName']}',
                                            style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Text(AppFormatters.inr(total),
                                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                                        IconButton(
                                          icon: const Icon(Icons.delete_outline, size: 17, color: AppColors.error),
                                          visualDensity: VisualDensity.compact,
                                          onPressed: () => _ctrl.deleteInventoryEntry(_siteId, eid),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                if (awaiting) ...[
                                  const SizedBox(height: 6),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton(
                                      onPressed: () => _ctrl.markInventoryReceived(_siteId, eid),
                                      child: Text('Mark received · add ${e['qty']} ${e['unit']} to stock'),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
          ),
        ],
      );
    });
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
