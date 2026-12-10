import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/portal_widgets.dart';
import 'projects_controller.dart';

class SiteFleetTab extends StatefulWidget {
  final Map<String, dynamic> site;
  const SiteFleetTab({super.key, required this.site});

  @override
  State<SiteFleetTab> createState() => _SiteFleetTabState();
}

class _SiteFleetTabState extends State<SiteFleetTab> {
  String _category = 'Machinery'; // Machinery | Equipment
  final _ctrl = Get.find<ProjectsController>();

  String get _siteId => widget.site['id'].toString();

  void _openAddMachineSheet() {
    final nameCtrl = TextEditingController();
    final typeCtrl = TextEditingController();
    final driverCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final meterCtrl = TextEditingController(text: '0');
    var cat = _category;

    showPortalSheet(
      context,
      title: 'Add machine / equipment',
      subtitle: widget.site['name'].toString(),
      builder: (ctx) => StatefulBuilder(
        builder: (_, setS) => Column(
          children: [
            SegmentedBar<String>(
              value: cat,
              onChanged: (v) => setS(() => cat = v),
              options: const [('Machinery', 'Machinery'), ('Equipment', 'Equipment')],
            ),
            const SizedBox(height: 10),
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Name', hintText: 'Excavator #2')),
            const SizedBox(height: 10),
            TextField(controller: typeCtrl, decoration: const InputDecoration(labelText: 'Type', hintText: 'Crane, Excavator, Power tool')),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: TextField(controller: driverCtrl, decoration: const InputDecoration(labelText: 'Driver / Operator'))),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: meterCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Start meter'))),
              ],
            ),
            const SizedBox(height: 10),
            TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Driver phone')),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  if (nameCtrl.text.trim().isEmpty) return;
                  Navigator.pop(ctx);
                  await _ctrl.addFleetMachine({
                    'name': nameCtrl.text.trim(),
                    'category': cat,
                    'type': typeCtrl.text.trim().isEmpty ? 'Machinery' : typeCtrl.text.trim(),
                    'siteId': _siteId,
                    'driverName': driverCtrl.text.trim(),
                    'driverPhone': phoneCtrl.text.trim(),
                    'startMeter': int.tryParse(meterCtrl.text.trim()) ?? 0,
                  });
                },
                child: const Text('Add to fleet'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openMachineDetailSheet(Map<String, dynamic> machine) {
    final mid = machine['id'].toString();
    var modalTab = 'hours'; // hours | service | repair
    String? activeForm; // runtime | fuel | service | repair

    final qtyCtrl = TextEditingController();
    final costCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final vendorCtrl = TextEditingController();
    final nextDueCtrl = TextEditingController();
    var repairStatus = 'resolved';

    showPortalSheet(
      context,
      title: (machine['name'] ?? '').toString(),
      subtitle: '${machine['category']} · ${machine['type']} · ${widget.site['name']}',
      builder: (ctx) => StatefulBuilder(
        builder: (_, setS) => Obx(() {
          final liveMachine = _ctrl.fleetMachines.firstWhereOrNull((m) => m['id'] == mid) ?? machine;
          final status = (liveMachine['status'] ?? 'operational').toString();
          final logs = (_ctrl.fleetLogsBySite[_siteId] ?? [])
              .where((l) => l['machineId'].toString() == mid)
              .toList();

          final totalHours = logs
              .where((l) => l['kind'] == 'runtime')
              .fold<int>(0, (s, l) => s + ((l['hours'] as num?)?.toInt() ?? 0));
          final totalFuel = logs
              .where((l) => l['kind'] == 'fuel')
              .fold<int>(0, (s, l) => s + ((l['litres'] as num?)?.toInt() ?? 0));
          final fuelCost = logs
              .where((l) => l['kind'] == 'fuel')
              .fold<int>(0, (s, l) => s + ((l['amount'] as num?)?.toInt() ?? 0));

          final tabLogs = switch (modalTab) {
            'hours' => logs.where((l) => l['kind'] == 'runtime' || l['kind'] == 'fuel').toList(),
            'service' => logs.where((l) => l['kind'] == 'service').toList(),
            _ => logs.where((l) => l['kind'] == 'repair' || l['kind'] == 'issue' || l['kind'] == 'parts').toList(),
          };

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    (liveMachine['driverName'] ?? '').toString().isEmpty
                        ? 'No driver'
                        : liveMachine['driverName'].toString(),
                    style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                  ),
                  Wrap(
                    spacing: 4,
                    children: [
                      ('operational', 'Running', 'green'),
                      ('maintenance', 'Service', 'amber'),
                      ('down', 'Down', 'red'),
                    ].map((s) {
                      final sel = status == s.$1;
                      return GestureDetector(
                        onTap: () => _ctrl.updateMachineStatus(mid, s.$1),
                        child: Opacity(
                          opacity: sel ? 1 : 0.45,
                          child: StatusPill.tone(s.$2, s.$3),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _statTile('Total hours', '$totalHours h'),
                  const SizedBox(width: 6),
                  _statTile('Total fuel', '$totalFuel L'),
                  const SizedBox(width: 6),
                  _statTile('Fuel cost', AppFormatters.compactInr(fuelCost)),
                ],
              ),
              const SizedBox(height: 10),
              SegmentedBar<String>(
                value: modalTab,
                onChanged: (v) => setS(() {
                  modalTab = v;
                  activeForm = null;
                }),
                options: const [('hours', 'Hours & fuel'), ('service', 'Service'), ('repair', 'Repairs')],
              ),
              const SizedBox(height: 10),
              if (modalTab == 'hours')
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => setS(() => activeForm = 'runtime'),
                        icon: const Icon(Icons.add, size: 15),
                        label: const Text('Working hours', style: TextStyle(fontSize: 11.5)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => setS(() => activeForm = 'fuel'),
                        icon: const Icon(Icons.local_gas_station_outlined, size: 15),
                        label: const Text('Fuel', style: TextStyle(fontSize: 11.5)),
                      ),
                    ),
                  ],
                )
              else
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => setS(() => activeForm = modalTab),
                    icon: const Icon(Icons.add, size: 16),
                    label: Text(modalTab == 'service' ? 'Log service' : 'Log repair'),
                  ),
                ),
              if (activeForm != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      if (activeForm == 'runtime' || activeForm == 'fuel')
                        TextField(
                          controller: qtyCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: activeForm == 'runtime' ? 'Hours' : 'Litres',
                            isDense: true,
                          ),
                        ),
                      if (activeForm != 'runtime') ...[
                        const SizedBox(height: 8),
                        TextField(
                          controller: costCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Cost (₹)', isDense: true),
                        ),
                      ],
                      if (activeForm == 'repair') ...[
                        const SizedBox(height: 8),
                        TextField(
                          controller: vendorCtrl,
                          decoration: const InputDecoration(labelText: 'Vendor / workshop', isDense: true),
                        ),
                        const SizedBox(height: 8),
                        SegmentedBar<String>(
                          value: repairStatus,
                          onChanged: (v) => setS(() => repairStatus = v),
                          options: const [('open', 'Open'), ('resolved', 'Resolved')],
                        ),
                      ],
                      if (activeForm == 'service') ...[
                        const SizedBox(height: 8),
                        TextField(
                          controller: nextDueCtrl,
                          decoration: const InputDecoration(labelText: 'Next service due (YYYY-MM-DD)', isDense: true),
                        ),
                      ],
                      const SizedBox(height: 8),
                      TextField(
                        controller: noteCtrl,
                        decoration: const InputDecoration(labelText: 'Description / Note', isDense: true),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => setS(() => activeForm = null),
                              child: const Text('Cancel'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () async {
                                final q = int.tryParse(qtyCtrl.text.trim()) ?? 0;
                                final c = int.tryParse(costCtrl.text.trim()) ?? 0;
                                final body = <String, dynamic>{
                                  'machineId': mid,
                                  'kind': activeForm,
                                  'title': noteCtrl.text.trim().isNotEmpty
                                      ? noteCtrl.text.trim()
                                      : activeForm == 'runtime'
                                          ? 'Working hours logged'
                                          : activeForm == 'fuel'
                                              ? 'Diesel filled'
                                              : activeForm == 'service'
                                                  ? 'Routine service'
                                                  : 'Repair issue',
                                  if (activeForm == 'runtime') 'hours': q,
                                  if (activeForm == 'fuel') 'litres': q,
                                  if (c > 0) 'amount': c,
                                  if (vendorCtrl.text.trim().isNotEmpty) 'vendor': vendorCtrl.text.trim(),
                                  if (nextDueCtrl.text.trim().isNotEmpty) 'nextDue': nextDueCtrl.text.trim(),
                                  if (activeForm == 'repair') 'repairStatus': repairStatus,
                                };
                                qtyCtrl.clear();
                                costCtrl.clear();
                                noteCtrl.clear();
                                vendorCtrl.clear();
                                nextDueCtrl.clear();
                                setS(() => activeForm = null);
                                await _ctrl.addFleetLog(_siteId, body);
                              },
                              child: const Text('Save'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 10),
              if (tabLogs.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(child: Text('No logs recorded yet.', style: TextStyle(fontSize: 12, color: AppColors.textMuted))),
                )
              else
                ...tabLogs.map((l) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text((l['title'] ?? '').toString(), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                      subtitle: Text(
                        '${AppFormatters.shortDate((l['date'] ?? '').toString())}${l['vendor'] != null ? ' · ${l['vendor']}' : ''}',
                        style: const TextStyle(fontSize: 10.5),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (l['amount'] != null)
                            Text(AppFormatters.inr(l['amount'] as num), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 17, color: AppColors.error),
                            onPressed: () => _ctrl.deleteFleetLog(_siteId, l['id'].toString()),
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

  Widget _statTile(String label, String val) {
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
            Text(label.toUpperCase(), style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w700, color: AppColors.textMuted)),
            const SizedBox(height: 2),
            Text(val, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final machines = _ctrl.fleetMachines
          .where((m) => m['siteId'] == _siteId && m['category'] == _category)
          .toList();
      final logs = _ctrl.fleetLogsBySite[_siteId] ?? [];

      int hoursFor(String mid) => logs
          .where((l) => l['machineId'] == mid && l['kind'] == 'runtime')
          .fold<int>(0, (s, l) => s + ((l['hours'] as num?)?.toInt() ?? 0));
      int fuelFor(String mid) => logs
          .where((l) => l['machineId'] == mid && l['kind'] == 'fuel')
          .fold<int>(0, (s, l) => s + ((l['litres'] as num?)?.toInt() ?? 0));
      int fuelCostFor(String mid) => logs
          .where((l) => l['machineId'] == mid && l['kind'] == 'fuel')
          .fold<int>(0, (s, l) => s + ((l['amount'] as num?)?.toInt() ?? 0));

      final totalHours = machines.fold<int>(0, (s, m) => s + hoursFor(m['id'].toString()));
      final totalFuel = machines.fold<int>(0, (s, m) => s + fuelFor(m['id'].toString()));
      final totalFuelCost = machines.fold<int>(0, (s, m) => s + fuelCostFor(m['id'].toString()));
      final running = machines.where((m) => m['status'] == 'operational').length;

      return ListView(
        padding: const EdgeInsets.all(14),
        children: [
          SectionCard(
            title: 'Fleet',
            hint: '${machines.length} ${_category.toLowerCase()} · totals from logged hours and fuel',
            trailing: IconButton(
              icon: const Icon(Icons.add_circle_outline_rounded, color: AppColors.primary),
              onPressed: _openAddMachineSheet,
              tooltip: 'Add machine',
            ),
            child: Column(
              children: [
                SegmentedBar<String>(
                  value: _category,
                  onChanged: (v) => setState(() => _category = v),
                  options: const [('Machinery', 'Machinery'), ('Equipment', 'Equipment')],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _statTile('Working hours', '$totalHours h'),
                    const SizedBox(width: 6),
                    _statTile('Fuel used', '$totalFuel L'),
                    const SizedBox(width: 6),
                    _statTile('Fuel cost', AppFormatters.compactInr(totalFuelCost)),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('$running/${machines.length} running', style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                    Text(
                      '${machines.length - running} in service/down',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: machines.length - running > 0 ? AppColors.warning : AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (machines.isEmpty)
            PortalEmptyState(
              icon: Icons.precision_manufacturing_outlined,
              title: 'No ${_category.toLowerCase()} on this site',
              subtitle: 'Add machinery or equipment to track hours, fuel & service.',
            )
          else
            ...machines.map((m) {
              final mid = m['id'].toString();
              final st = (m['status'] ?? 'operational').toString();
              final tone = st == 'operational' ? 'green' : st == 'maintenance' ? 'amber' : 'red';
              final label = st == 'operational' ? 'Running' : st == 'maintenance' ? 'Service' : 'Down';
              final h = hoursFor(mid);
              final f = fuelFor(mid);
              final fc = fuelCostFor(mid);

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.dark,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.build_rounded, color: Colors.white, size: 17),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text((m['name'] ?? '').toString(),
                                        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                                  ),
                                  const SizedBox(width: 6),
                                  StatusPill.tone(label, tone),
                                ],
                              ),
                              Text(
                                '${m['type']} · ${(m['driverName'] ?? '').toString().isEmpty ? 'No driver' : m['driverName']}',
                                style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.error),
                          onPressed: () => _ctrl.deleteFleetMachine(mid),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _statTile('Hours', '$h h'),
                        const SizedBox(width: 6),
                        _statTile('Fuel', '$f L'),
                        const SizedBox(width: 6),
                        _statTile('Fuel cost', AppFormatters.compactInr(fc)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () => _openMachineDetailSheet(m),
                        child: const Text('Hours, fuel, service & repairs', style: TextStyle(fontSize: 12)),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      );
    });
  }
}
