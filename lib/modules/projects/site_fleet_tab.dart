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
  bool _machinesOpen = true;
  bool _busy = false;
  final _ctrl = Get.find<ProjectsController>();

  String get _siteId => widget.site['id'].toString();

  void _showMsg(String text, {bool isError = false}) {
    Get.snackbar(
      isError ? 'Error' : 'Fleet',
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

  int? _serviceDueDaysFor(String mid, List<Map<String, dynamic>> logs) {
    Map<String, dynamic>? latestService;
    for (final l in logs) {
      if (l['machineId']?.toString() != mid || l['kind'] != 'service') continue;
      if (latestService == null ||
          (l['date'] ?? '').toString().compareTo((latestService['date'] ?? '').toString()) > 0) {
        latestService = l;
      }
    }
    final nextDue = (latestService?['nextDue'] ?? '').toString();
    if (nextDue.isEmpty) return null;
    final dueDt = DateTime.tryParse(nextDue);
    final todayDt = DateTime.tryParse(AppFormatters.todayIso());
    if (dueDt == null || todayDt == null) return null;
    return dueDt.difference(todayDt).inDays;
  }

  void _openMachineFormSheet({Map<String, dynamic>? existing}) {
    final isEdit = existing != null;
    final nameCtrl = TextEditingController(text: (existing?['name'] ?? '').toString());
    final typeCtrl = TextEditingController(text: (existing?['type'] ?? '').toString());
    final driverCtrl = TextEditingController(text: (existing?['driverName'] ?? '').toString());
    final phoneCtrl = TextEditingController(text: (existing?['driverPhone'] ?? '').toString());
    final meterCtrl = TextEditingController(text: (existing?['startMeter'] ?? 0).toString());
    var cat = (existing?['category'] ?? _category).toString() == 'Equipment' ? 'Equipment' : 'Machinery';
    var status = (existing?['status'] ?? 'operational').toString();

    showPortalSheet(
      context,
      title: isEdit ? 'Edit ${existing['name']}' : 'Add machine / equipment',
      subtitle: widget.site['name'].toString(),
      builder: (ctx) => StatefulBuilder(
        builder: (_, setS) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SegmentedBar<String>(
              value: cat,
              onChanged: (v) => setS(() => cat = v),
              options: const [('Machinery', 'Machinery'), ('Equipment', 'Equipment')],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Name', hintText: 'Tower Crane #1, Excavator #2', isDense: true),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: typeCtrl,
              decoration: const InputDecoration(labelText: 'Type', hintText: 'Crane, Excavator, Power tool', isDense: true),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: driverCtrl,
                    decoration: const InputDecoration(labelText: 'Driver / Operator', isDense: true),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: meterCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Start meter', isDense: true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Driver phone', isDense: true),
            ),
            if (isEdit) ...[
              const SizedBox(height: 10),
              SegmentedBar<String>(
                value: status,
                onChanged: (v) => setS(() => status = v),
                options: const [
                  ('operational', 'Running'),
                  ('maintenance', 'Service'),
                  ('down', 'Down'),
                ],
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                if (isEdit) ...[
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: AppColors.error),
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await _runMutation(
                        () => _ctrl.deleteFleetMachine(existing['id'].toString()),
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
                        _showMsg('Enter machine name', isError: true);
                        return;
                      }
                      final body = <String, dynamic>{
                        'name': name,
                        'category': cat,
                        'type': typeCtrl.text.trim().isEmpty ? cat : typeCtrl.text.trim(),
                        'siteId': _siteId,
                        'driverName': driverCtrl.text.trim(),
                        'driverPhone': phoneCtrl.text.trim(),
                        'startMeter': int.tryParse(meterCtrl.text.trim()) ?? 0,
                        if (isEdit) 'status': status,
                      };
                      Navigator.pop(ctx);
                      if (isEdit) {
                        await _runMutation(
                          () => _ctrl.updateFleetMachine(existing['id'].toString(), body),
                          '$name updated',
                        );
                      } else {
                        await _runMutation(
                          () => _ctrl.addFleetMachine(body),
                          '$name added to fleet',
                        );
                      }
                    },
                    child: Text(isEdit ? 'Save changes' : 'Add to fleet'),
                  ),
                ),
              ],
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
    String? editingLogId;

    final qtyCtrl = TextEditingController();
    final costCtrl = TextEditingController();
    final dateCtrl = TextEditingController(text: AppFormatters.todayIso());
    final noteCtrl = TextEditingController();
    final vendorCtrl = TextEditingController();
    final nextDueCtrl = TextEditingController();
    var repairStatus = 'resolved';

    void resetForm(void Function(VoidCallback) setS, String? formKind, {Map<String, dynamic>? log}) {
      setS(() {
        activeForm = formKind;
        editingLogId = log?['id']?.toString();
        dateCtrl.text = (log?['date'] ?? AppFormatters.todayIso()).toString();
        qtyCtrl.text = formKind == 'runtime'
            ? ((log?['hours'] as num?)?.toString() ?? '')
            : formKind == 'fuel'
                ? ((log?['litres'] as num?)?.toString() ?? '')
                : '';
        final amt = (log?['amount'] as num?)?.toInt() ?? 0;
        costCtrl.text = amt > 0 ? '$amt' : '';
        noteCtrl.text = (log?['title'] ?? '').toString();
        vendorCtrl.text = (log?['vendor'] ?? '').toString();
        nextDueCtrl.text = (log?['nextDue'] ?? '').toString();
        repairStatus = (log?['repairStatus'] ?? 'resolved').toString();
      });
    }

    showPortalSheet(
      context,
      title: (machine['name'] ?? '').toString(),
      subtitle: '${machine['category']} · ${machine['type']} · ${widget.site['name']}',
      builder: (ctx) => StatefulBuilder(
        builder: (_, setS) => Obx(() {
          final liveMachine = _ctrl.fleetMachines.firstWhereOrNull((m) => m['id'].toString() == mid) ?? machine;
          final status = (liveMachine['status'] ?? 'operational').toString();
          final startMeter = (liveMachine['startMeter'] as num?)?.toInt() ?? 0;
          final logs = (_ctrl.fleetLogsBySite[_siteId] ?? [])
              .where((l) => l['machineId'].toString() == mid)
              .toList()
            ..sort((a, b) => (b['date'] ?? '').toString().compareTo((a['date'] ?? '').toString()));

          final totalHours = logs
              .where((l) => l['kind'] == 'runtime')
              .fold<double>(0, (s, l) => s + ((l['hours'] as num?)?.toDouble() ?? 0));
          final totalFuel = logs
              .where((l) => l['kind'] == 'fuel')
              .fold<double>(0, (s, l) => s + ((l['litres'] as num?)?.toDouble() ?? 0));
          final fuelCost = logs
              .where((l) => l['kind'] == 'fuel')
              .fold<int>(0, (s, l) => s + ((l['amount'] as num?)?.toInt() ?? 0));
          final lph = totalHours > 0 ? (totalFuel / totalHours) : null;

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
                  Flexible(
                    child: Text(
                      (liveMachine['driverName'] ?? '').toString().isEmpty
                          ? 'No driver'
                          : '${liveMachine['driverName']}${(liveMachine['driverPhone'] ?? '').toString().isNotEmpty ? ' · ${liveMachine['driverPhone']}' : ''}',
                      style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                    ),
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
                        onTap: () => _runMutation(
                          () => _ctrl.updateMachineStatus(mid, s.$1),
                          '${liveMachine['name']} marked ${s.$2.toLowerCase()}',
                        ),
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
                  _statTile('Total hours', '${totalHours.round()} h'),
                  const SizedBox(width: 6),
                  _statTile('Total fuel', '${totalFuel.round()} L'),
                  const SizedBox(width: 6),
                  _statTile('Fuel cost', AppFormatters.compactInr(fuelCost)),
                ],
              ),
              const SizedBox(height: 6),
              Center(
                child: Text(
                  '${lph == null ? 'No fuel consumption logged' : '${lph.toStringAsFixed(1)} L per working hour'} · Meter ${AppFormatters.formatNumber(startMeter)} → ${AppFormatters.formatNumber(startMeter + totalHours.round())}',
                  style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
                ),
              ),
              const SizedBox(height: 10),
              SegmentedBar<String>(
                value: modalTab,
                onChanged: (v) => setS(() {
                  modalTab = v;
                  activeForm = null;
                  editingLogId = null;
                }),
                options: const [('hours', 'Hours & fuel'), ('service', 'Service'), ('repair', 'Repairs')],
              ),
              const SizedBox(height: 10),
              if (modalTab == 'hours')
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => resetForm(setS, 'runtime'),
                        icon: const Icon(Icons.add, size: 15),
                        label: const Text('Working hours', style: TextStyle(fontSize: 11.5)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => resetForm(setS, 'fuel'),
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
                    onPressed: () => resetForm(setS, modalTab),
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        editingLogId != null
                            ? 'Edit ${activeForm!} log'
                            : activeForm == 'runtime'
                                ? 'Log working hours'
                                : activeForm == 'fuel'
                                    ? 'Log fuel'
                                    : activeForm == 'service'
                                        ? 'Log service'
                                        : 'Log repair',
                        style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: AppColors.textMuted),
                      ),
                      const SizedBox(height: 8),
                      if (activeForm == 'runtime' || activeForm == 'fuel') ...[
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: qtyCtrl,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: InputDecoration(
                                  labelText: activeForm == 'runtime' ? 'Hours' : 'Litres',
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: activeForm == 'fuel' ? costCtrl : dateCtrl,
                                keyboardType: activeForm == 'fuel' ? TextInputType.number : TextInputType.text,
                                decoration: InputDecoration(
                                  labelText: activeForm == 'fuel' ? 'Cost (₹)' : 'Date (YYYY-MM-DD)',
                                  isDense: true,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (activeForm == 'fuel') ...[
                          const SizedBox(height: 8),
                          TextField(
                            controller: dateCtrl,
                            decoration: const InputDecoration(labelText: 'Date (YYYY-MM-DD)', isDense: true),
                          ),
                        ],
                      ],
                      if (activeForm == 'service') ...[
                        TextField(
                          controller: noteCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Service description',
                            hintText: '500h service, oil and filters…',
                            isDense: true,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: costCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(labelText: 'Cost (₹)', isDense: true),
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
                        const SizedBox(height: 8),
                        TextField(
                          controller: nextDueCtrl,
                          decoration: const InputDecoration(labelText: 'Next service due (YYYY-MM-DD)', isDense: true),
                        ),
                      ],
                      if (activeForm == 'repair') ...[
                        TextField(
                          controller: noteCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Repair or issue',
                            hintText: 'Hydraulic leak, alternator replaced…',
                            isDense: true,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: vendorCtrl,
                                decoration: const InputDecoration(labelText: 'Vendor / workshop', isDense: true),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: costCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(labelText: 'Cost (₹)', isDense: true),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: dateCtrl,
                                decoration: const InputDecoration(labelText: 'Date (YYYY-MM-DD)', isDense: true),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: SegmentedBar<String>(
                                value: repairStatus,
                                onChanged: (v) => setS(() => repairStatus = v),
                                options: const [('open', 'Open'), ('resolved', 'Resolved')],
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (activeForm == 'runtime' || activeForm == 'fuel') ...[
                        const SizedBox(height: 8),
                        TextField(
                          controller: noteCtrl,
                          decoration: InputDecoration(
                            labelText: 'Note (optional)',
                            hintText: activeForm == 'runtime' ? 'Lift concrete — Block A' : 'Diesel filled',
                            isDense: true,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => setS(() {
                                activeForm = null;
                                editingLogId = null;
                              }),
                              child: const Text('Cancel'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () async {
                                final q = double.tryParse(qtyCtrl.text.trim()) ?? 0;
                                final c = int.tryParse(costCtrl.text.trim()) ?? 0;
                                if (activeForm == 'runtime' && q <= 0) {
                                  _showMsg('Enter the hours worked', isError: true);
                                  return;
                                }
                                if (activeForm == 'fuel' && q <= 0) {
                                  _showMsg('Enter the fuel quantity', isError: true);
                                  return;
                                }
                                if (activeForm == 'service' && noteCtrl.text.trim().isEmpty && c <= 0) {
                                  _showMsg('Add a service description or cost', isError: true);
                                  return;
                                }
                                if (activeForm == 'repair' && noteCtrl.text.trim().isEmpty) {
                                  _showMsg('Describe the repair or issue', isError: true);
                                  return;
                                }

                                final body = <String, dynamic>{
                                  'machineId': mid,
                                  'kind': activeForm,
                                  'date': dateCtrl.text.trim().isEmpty
                                      ? AppFormatters.todayIso()
                                      : dateCtrl.text.trim(),
                                  'title': noteCtrl.text.trim().isNotEmpty
                                      ? noteCtrl.text.trim()
                                      : activeForm == 'runtime'
                                          ? 'Working hours logged'
                                          : activeForm == 'fuel'
                                              ? 'Diesel filled'
                                              : 'Routine service',
                                  'detail': activeForm == 'runtime'
                                      ? '${q.round()} hours'
                                      : activeForm == 'fuel'
                                          ? '${q.round()} L'
                                          : activeForm == 'service'
                                              ? (nextDueCtrl.text.trim().isNotEmpty
                                                  ? 'Next due ${nextDueCtrl.text.trim()}'
                                                  : 'Service completed')
                                              : (vendorCtrl.text.trim().isNotEmpty
                                                  ? vendorCtrl.text.trim()
                                                  : 'Repair'),
                                  if (activeForm == 'runtime') 'hours': q,
                                  if (activeForm == 'fuel') 'litres': q,
                                  'amount': c,
                                  if (vendorCtrl.text.trim().isNotEmpty) 'vendor': vendorCtrl.text.trim(),
                                  if (nextDueCtrl.text.trim().isNotEmpty) 'nextDue': nextDueCtrl.text.trim(),
                                  if (activeForm == 'repair') ...{
                                    'repairStatus': repairStatus,
                                    'urgent': repairStatus == 'open',
                                  },
                                };

                                final editId = editingLogId;
                                setS(() {
                                  activeForm = null;
                                  editingLogId = null;
                                });
                                if (editId != null) {
                                  await _runMutation(
                                    () => _ctrl.updateFleetLog(_siteId, editId, body),
                                    'Fleet log updated',
                                  );
                                } else {
                                  await _runMutation(
                                    () => _ctrl.addFleetLog(_siteId, body),
                                    'Log saved for ${liveMachine['name']}',
                                  );
                                }
                              },
                              child: Text(editingLogId != null ? 'Update' : 'Save'),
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
                  child: Center(
                    child: Text('No logs recorded yet.', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                  ),
                )
              else
                ...tabLogs.map((l) {
                  final kind = (l['kind'] ?? 'runtime').toString();
                  final isFuel = kind == 'fuel';
                  final isRuntime = kind == 'runtime';
                  final isService = kind == 'service';
                  final repStatus = (l['repairStatus'] ?? '').toString();
                  final nextDue = (l['nextDue'] ?? '').toString();
                  final amt = (l['amount'] as num?)?.toInt() ?? 0;

                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: isFuel
                            ? AppColors.warningSoft
                            : isRuntime
                                ? AppColors.infoSoft
                                : isService
                                    ? AppColors.successSoft
                                    : repStatus == 'open'
                                        ? AppColors.errorSoft
                                        : const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        isFuel
                            ? Icons.local_gas_station_outlined
                            : isRuntime
                                ? Icons.schedule_rounded
                                : isService
                                    ? Icons.build_outlined
                                    : Icons.warning_amber_rounded,
                        size: 14,
                        color: isFuel
                            ? AppColors.warning
                            : isRuntime
                                ? AppColors.info
                                : isService
                                    ? AppColors.success
                                    : repStatus == 'open'
                                        ? AppColors.error
                                        : AppColors.textSecondary,
                      ),
                    ),
                    title: Row(
                      children: [
                        Flexible(
                          child: Text(
                            (l['title'] ?? '').toString(),
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                        if (repStatus.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          StatusPill.tone(repStatus, repStatus == 'open' ? 'amber' : 'green'),
                        ],
                      ],
                    ),
                    subtitle: Text(
                      [
                        if (isFuel) '${(l['litres'] as num?)?.toInt() ?? 0} L',
                        if (isRuntime) '${(l['hours'] as num?)?.toInt() ?? 0} h',
                        AppFormatters.shortDate((l['date'] ?? '').toString()),
                        if (nextDue.isNotEmpty) 'next due ${AppFormatters.shortDate(nextDue)}',
                        if ((l['vendor'] ?? '').toString().isNotEmpty) l['vendor'].toString(),
                      ].join(' · '),
                      style: const TextStyle(fontSize: 10),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (amt > 0)
                          Text(AppFormatters.inr(amt), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11.5)),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, size: 16, color: AppColors.textSecondary),
                          visualDensity: VisualDensity.compact,
                          onPressed: () => resetForm(
                            setS,
                            kind == 'issue' || kind == 'parts' ? 'repair' : kind,
                            log: l,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 16, color: AppColors.error),
                          visualDensity: VisualDensity.compact,
                          onPressed: () => _runMutation(
                            () => _ctrl.deleteFleetLog(_siteId, l['id'].toString()),
                            'Fleet log deleted',
                          ),
                        ),
                      ],
                    ),
                  );
                }),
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
          .where((m) => m['siteId']?.toString() == _siteId && m['category'] == _category)
          .toList();
      final logs = _ctrl.fleetLogsBySite[_siteId] ?? [];

      int hoursFor(String mid) => logs
          .where((l) => l['machineId']?.toString() == mid && l['kind'] == 'runtime')
          .fold<int>(0, (s, l) => s + ((l['hours'] as num?)?.round() ?? 0));
      int fuelFor(String mid) => logs
          .where((l) => l['machineId']?.toString() == mid && l['kind'] == 'fuel')
          .fold<int>(0, (s, l) => s + ((l['litres'] as num?)?.round() ?? 0));
      int fuelCostFor(String mid) => logs
          .where((l) => l['machineId']?.toString() == mid && l['kind'] == 'fuel')
          .fold<int>(0, (s, l) => s + ((l['amount'] as num?)?.round() ?? 0));

      final totalHours = machines.fold<int>(0, (s, m) => s + hoursFor(m['id'].toString()));
      final totalFuel = machines.fold<int>(0, (s, m) => s + fuelFor(m['id'].toString()));
      final totalFuelCost = machines.fold<int>(0, (s, m) => s + fuelCostFor(m['id'].toString()));
      final running = machines.where((m) => m['status'] == 'operational').length;
      final serviceDueCount = machines.where((m) {
        final d = _serviceDueDaysFor(m['id'].toString(), logs);
        return d != null && d <= 7;
      }).length;

      return RefreshIndicator(
        onRefresh: () async {
          await _ctrl.fetchProjects();
          await _ctrl.loadSiteData(_siteId);
        },
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            if (_busy) const LinearProgressIndicator(minHeight: 2),
            SectionCard(
              title: 'Fleet',
              hint: '${machines.length} ${_category.toLowerCase()} · totals from logged hours and fuel',
              trailing: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.dark,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                ),
                onPressed: () => _openMachineFormSheet(),
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('Add', style: TextStyle(fontSize: 11.5)),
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
                      _statTile('Working hours', '${AppFormatters.formatNumber(totalHours)} h'),
                      const SizedBox(width: 6),
                      _statTile('Fuel used', '${AppFormatters.formatNumber(totalFuel)} L'),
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
                        '$serviceDueCount service due',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: serviceDueCount > 0 ? AppColors.warning : AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            InkWell(
              onTap: () => setState(() => _machinesOpen = !_machinesOpen),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'MACHINES · ${machines.length}',
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.textMuted),
                    ),
                    Text(
                      _machinesOpen ? 'Hide ▴' : 'Show ▾',
                      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ),

            if (_machinesOpen) ...[
              if (machines.isEmpty)
                PortalEmptyState(
                  icon: Icons.precision_manufacturing_outlined,
                  title: 'No ${_category.toLowerCase()} on this site',
                  subtitle: 'Add machinery or equipment from backend to track hours, fuel & service.',
                  action: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.dark),
                    onPressed: () => _openMachineFormSheet(),
                    icon: const Icon(Icons.add, size: 16),
                    label: Text('Add ${_category.toLowerCase()}'),
                  ),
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
                  final startMeter = (m['startMeter'] as num?)?.toInt() ?? 0;
                  final dueDays = _serviceDueDaysFor(mid, logs);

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
                              icon: const Icon(Icons.edit_outlined, size: 17, color: AppColors.textSecondary),
                              visualDensity: VisualDensity.compact,
                              onPressed: () => _openMachineFormSheet(existing: m),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, size: 17, color: AppColors.error),
                              visualDensity: VisualDensity.compact,
                              onPressed: () => _runMutation(
                                () => _ctrl.deleteFleetMachine(mid),
                                '${m['name']} deleted',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            _statTile('Hours', '${AppFormatters.formatNumber(h)} h'),
                            const SizedBox(width: 6),
                            _statTile('Fuel', '${AppFormatters.formatNumber(f)} L'),
                            const SizedBox(width: 6),
                            _statTile('Fuel cost', AppFormatters.compactInr(fc)),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Meter ${AppFormatters.formatNumber(startMeter)} → ${AppFormatters.formatNumber(startMeter + h)}',
                              style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
                            ),
                            Text(
                              dueDays == null
                                  ? 'No service scheduled'
                                  : dueDays >= 0
                                      ? 'Service in ${dueDays}d'
                                      : 'Service overdue by ${-dueDays}d',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: dueDays != null && dueDays < 0 ? FontWeight.w700 : FontWeight.w500,
                                color: dueDays != null && dueDays < 0 ? AppColors.error : AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: () => _openMachineDetailSheet(m),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Hours, fuel, service & repairs', style: TextStyle(fontSize: 12)),
                                Icon(Icons.chevron_right_rounded, size: 16),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ],
        ),
      );
    });
  }
}
