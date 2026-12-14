import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/portal_widgets.dart';
import 'projects_controller.dart';

class SiteOverviewTab extends StatelessWidget {
  final Map<String, dynamic> site;
  final ValueChanged<int> onSwitchTab;

  const SiteOverviewTab({
    super.key,
    required this.site,
    required this.onSwitchTab,
  });

  void _openEditSiteDetailsSheet(BuildContext context, ProjectsController ctrl) {
    final siteId = site['id'].toString();
    final locCtrl = TextEditingController(text: (site['location'] ?? '').toString());
    final mgrCtrl = TextEditingController(
      text: (site['manager'] ?? site['supervisorName'] ?? '').toString(),
    );
    final areaCtrl = TextEditingController(text: (site['area'] ?? '').toString());
    final floorsCtrl = TextEditingController(
      text: ((site['floors'] as num?)?.toInt() ?? 0) > 0 ? '${site['floors']}' : '',
    );
    final progCtrl = TextEditingController(text: '${site['progress'] ?? 0}');
    const typeOpts = ['Residential', 'Commercial', 'Infrastructure', 'Industrial'];
    final curType = (site['type'] ?? '').toString().trim();
    var siteType = typeOpts.contains(curType) ? curType : 'Residential';

    showPortalSheet(
      context,
      title: 'Site details',
      subtitle: (site['name'] ?? 'Site').toString(),
      builder: (ctx) => StatefulBuilder(
        builder: (_, setS) => Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: siteType,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Type', isDense: true),
                    items: typeOpts
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (v) => setS(() => siteType = v ?? siteType),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: floorsCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Floors',
                      hintText: 'e.g. 12',
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: areaCtrl,
              decoration: const InputDecoration(
                labelText: 'Area',
                hintText: 'e.g. 25,000 sq.ft',
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: mgrCtrl,
                    decoration: const InputDecoration(labelText: 'Supervisor / Manager', isDense: true),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: progCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Progress %', isDense: true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: locCtrl,
              decoration: const InputDecoration(labelText: 'Location', isDense: true),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.dark),
                onPressed: () async {
                  Navigator.pop(ctx);
                  await ctrl.updateSite(siteId, {
                    'type': siteType,
                    'area': areaCtrl.text.trim(),
                    'floors': int.tryParse(floorsCtrl.text.trim()) ?? 0,
                    'supervisorName': mgrCtrl.text.trim(),
                    'location': locCtrl.text.trim(),
                    'progress': (int.tryParse(progCtrl.text.trim()) ?? 0).clamp(0, 100),
                  });
                },
                child: const Text('Save details'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<ProjectsController>();
    final siteId = site['id'].toString();

    return Obx(() {
      final today = AppFormatters.todayIso();
      final dayStats = ctrl.siteDayAttendanceStats(siteId, today);
      final totalCount = dayStats['total'] as int;
      final presentCount = dayStats['present'] as int;
      final absentCount = dayStats['absent'] as int;
      final unmarkedCount = dayStats['unmarked'] as int;
      final payToday = dayStats['pay'] as int;
      final otHoursToday = dayStats['otHours'] as double;
      final otLabel = otHoursToday == otHoursToday.roundToDouble()
          ? '${otHoursToday.toInt()}h'
          : '${otHoursToday.toStringAsFixed(1)}h';

      final stock = ctrl.stockBySite[siteId] ?? [];
      final requests = ctrl.requestsBySite[siteId] ?? [];
      final machines = ctrl.fleetMachines.where((m) => m['siteId'] == siteId).toList();
      final docs = ctrl.siteDocumentsBySite[siteId] ?? [];

      final stockValue = stock.fold<double>(
        0,
        (sum, s) => sum + ((s['quantity'] as num?) ?? 0) * ((s['unitCost'] as num?) ?? 0),
      );
      final lowStockCount = stock.where((s) {
        final qty = (s['quantity'] as num?) ?? 0;
        final min = (s['minThreshold'] as num?) ?? 0;
        return qty < min;
      }).length;

      final operationalMachines = machines.where((m) => m['status'] == 'operational').length;
      final fleetDownCount = machines.length - operationalMachines;
      final openReqCount =
          requests.where((r) => r['status'] == 'pending' || r['status'] == 'urgent').length;
      final totalIssues = lowStockCount + fleetDownCount + openReqCount;

      return ListView(
        padding: const EdgeInsets.all(14),
        children: [
          SectionCard(
            title: "Today's overview",
            trailing: Text(
              AppFormatters.mediumDate(today),
              style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted),
            ),
            child: Column(
              children: [
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 1.7,
                  children: [
                    _kpiTile(
                      icon: Icons.people_outline_rounded,
                      iconColor: AppColors.success,
                      label: 'Attendance',
                      value: '$presentCount/$totalCount',
                      note: unmarkedCount > 0
                          ? '$presentCount present · $unmarkedCount unmarked${absentCount > 0 ? ' · $absentCount absent' : ''}'
                          : '$absentCount absent · ${totalCount == 0 ? 0 : ((presentCount / totalCount) * 100).round()}% present',
                      onTap: () => onSwitchTab(1),
                    ),
                    _kpiTile(
                      icon: Icons.account_balance_wallet_outlined,
                      iconColor: AppColors.info,
                      label: 'Pay today',
                      value: AppFormatters.compactInr(payToday),
                      note: '$otLabel overtime',
                      onTap: () => onSwitchTab(4),
                    ),
                    _kpiTile(
                      icon: Icons.inventory_2_outlined,
                      iconColor: const Color(0xFF059669),
                      label: 'Inventory',
                      value: AppFormatters.compactInr(stockValue),
                      note: '${stock.length} items${lowStockCount > 0 ? ' · $lowStockCount low' : ' · all ok'}',
                      onTap: () => onSwitchTab(2),
                    ),
                    _kpiTile(
                      icon: Icons.build_outlined,
                      iconColor: const Color(0xFF4F46E5),
                      label: 'Fleet',
                      value: '$operationalMachines/${machines.length}',
                      note: fleetDownCount > 0 ? '$fleetDownCount need repair' : 'All running',
                      onTap: () => onSwitchTab(3),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                InkWell(
                  onTap: () => onSwitchTab(totalIssues > 0 ? 2 : 4),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: totalIssues > 0 ? AppColors.errorSoft : const Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: totalIssues > 0
                            ? AppColors.error.withValues(alpha: 0.3)
                            : AppColors.border,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          totalIssues > 0 ? Icons.warning_amber_rounded : Icons.check_circle_outline,
                          size: 18,
                          color: totalIssues > 0 ? AppColors.error : AppColors.success,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                totalIssues > 0
                                    ? '$totalIssues item${totalIssues == 1 ? '' : 's'} need attention'
                                    : 'All clear',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.dark,
                                ),
                              ),
                              Text(
                                totalIssues > 0
                                    ? '$lowStockCount low stock · $fleetDownCount fleet · $openReqCount requests'
                                    : 'No low stock, fleet or payment issues.',
                                style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textMuted),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          SectionCard(
            title: 'Site details',
            trailing: GestureDetector(
              onTap: () => _openEditSiteDetailsSheet(context, ctrl),
              child: const Text(
                'Edit',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _detailCell(
                      'Type',
                      (site['type'] ?? '').toString().trim().isNotEmpty
                          ? site['type'].toString()
                          : '—',
                    ),
                    _detailCell(
                      'Area',
                      (site['area'] ?? '').toString().trim().isNotEmpty
                          ? site['area'].toString()
                          : '—',
                    ),
                    _detailCell(
                      'Floors',
                      ((site['floors'] as num?)?.toInt() ?? 0) > 0
                          ? '${site['floors']}'
                          : '—',
                    ),
                  ],
                ),
                const Divider(height: 18),
                Row(
                  children: [
                    _detailCell(
                      'Supervisor',
                      (site['manager'] ?? site['supervisorName'] ?? '').toString().trim().isNotEmpty
                          ? (site['manager'] ?? site['supervisorName']).toString()
                          : '—',
                    ),
                    _detailCell(
                      'Status',
                      (site['status'] ?? 'active').toString().replaceAll('_', ' ').toUpperCase(),
                    ),
                    _detailCell(
                      'Location',
                      (site['location'] ?? '').toString().trim().isNotEmpty
                          ? site['location'].toString()
                          : '—',
                    ),
                  ],
                ),
                if ((site['description'] ?? '').toString().trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    site['description'].toString().trim(),
                    style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                  ),
                ],
              ],
            ),
          ),
          SectionCard(
            title: 'Site documents',
            trailing: GestureDetector(
              onTap: () => onSwitchTab(5),
              child: Text(
                '${docs.length} items →',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
            child: InkWell(
              onTap: () => onSwitchTab(5),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FAFB),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.description_outlined, size: 16, color: AppColors.textMuted),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        docs.isEmpty
                            ? 'Tap to upload drawings, BOQ, or variations'
                            : docs.map((d) => d['name'].toString()).take(2).join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textMuted),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    });
  }

  Widget _kpiTile({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
    required String note,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFFF9FAFB),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, size: 14, color: iconColor),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    label.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, size: 14, color: AppColors.textMuted),
              ],
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: AppColors.dark,
              ),
            ),
            Text(
              note,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailCell(String label, String value) {
    return Expanded(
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
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.dark,
            ),
          ),
        ],
      ),
    );
  }
}
