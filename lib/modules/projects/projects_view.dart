import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/portal_widgets.dart';
import 'projects_controller.dart';
import 'site_detail_view.dart';

class ProjectsView extends StatelessWidget {
  const ProjectsView({super.key});

  void _openProjectSheet(BuildContext context, ProjectsController ctrl, {Map<String, dynamic>? existing}) {
    final nameCtrl = TextEditingController(text: existing?['name']?.toString() ?? '');
    final clientCtrl = TextEditingController(text: existing?['client']?.toString() ?? '');
    final locCtrl = TextEditingController(text: existing?['location']?.toString() ?? '');

    showPortalSheet(
      context,
      title: existing == null ? 'New project' : 'Edit project',
      subtitle: 'Manage client projects and construction sites.',
      builder: (ctx) => Column(
        children: [
          TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Project name')),
          const SizedBox(height: 10),
          TextField(controller: clientCtrl, decoration: const InputDecoration(labelText: 'Client')),
          const SizedBox(height: 10),
          TextField(controller: locCtrl, decoration: const InputDecoration(labelText: 'Location')),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                final body = {
                  'name': nameCtrl.text.trim(),
                  'client': clientCtrl.text.trim(),
                  'location': locCtrl.text.trim(),
                };
                Navigator.pop(ctx);
                if (existing == null) {
                  await ctrl.createProject(body);
                } else {
                  await ctrl.updateProject(existing['id'].toString(), body);
                }
              },
              child: Text(existing == null ? 'Create project' : 'Save changes'),
            ),
          ),
        ],
      ),
    );
  }

  void _openSiteSheet(BuildContext context, ProjectsController ctrl, String projectId, {Map<String, dynamic>? existing}) {
    final nameCtrl = TextEditingController(text: existing?['name']?.toString() ?? '');
    final locCtrl = TextEditingController(text: existing?['location']?.toString() ?? '');
    final areaCtrl = TextEditingController(text: existing?['area']?.toString() ?? '25,000 sq.ft');
    final floorsCtrl = TextEditingController(text: (existing?['floors'] ?? 10).toString());
    final progCtrl = TextEditingController(text: (existing?['progress'] ?? 0).toString());
    var type = existing?['type']?.toString() ?? 'Residential';
    var status = existing?['status']?.toString() ?? 'active';

    showPortalSheet(
      context,
      title: existing == null ? 'Add site' : 'Edit site',
      subtitle: 'Site details & progress tracking',
      builder: (ctx) => StatefulBuilder(
        builder: (_, setS) => Column(
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Site name')),
            const SizedBox(height: 10),
            TextField(controller: locCtrl, decoration: const InputDecoration(labelText: 'Location')),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: TextField(controller: areaCtrl, decoration: const InputDecoration(labelText: 'Area'))),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: floorsCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Floors'))),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: type,
                    decoration: const InputDecoration(labelText: 'Type'),
                    items: const ['Residential', 'Commercial', 'Infrastructure']
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (v) => setS(() => type = v ?? type),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: progCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Progress %'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SegmentedBar<String>(
              value: status,
              onChanged: (v) => setS(() => status = v),
              options: const [('active', 'Active'), ('on_hold', 'On hold')],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  if (nameCtrl.text.trim().isEmpty) return;
                  final body = {
                    'projectId': projectId,
                    'name': nameCtrl.text.trim(),
                    'location': locCtrl.text.trim(),
                    'area': areaCtrl.text.trim(),
                    'floors': int.tryParse(floorsCtrl.text.trim()) ?? 0,
                    'progress': (int.tryParse(progCtrl.text.trim()) ?? 0).clamp(0, 100),
                    'type': type,
                    'status': status,
                  };
                  Navigator.pop(ctx);
                  if (existing == null) {
                    await ctrl.createSite(body);
                  } else {
                    await ctrl.updateSite(existing['id'].toString(), body);
                  }
                },
                child: Text(existing == null ? 'Add site' : 'Save changes'),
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

    return Obx(() {
      final list = ctrl.filteredProjects;
      final q = ctrl.searchQuery.value.trim();

      return Scaffold(
        backgroundColor: AppColors.background,
        body: Column(
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Projects',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.dark),
                      ),
                      Row(
                        children: [
                          Text(
                            '${ctrl.projects.length} projects · ${ctrl.sites.length} sites',
                            style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(Icons.add_circle_outline_rounded, color: AppColors.primary),
                            tooltip: 'Add project',
                            onPressed: () => _openProjectSheet(context, ctrl),
                          ),
                        ],
                      ),
                    ],
                  ),
                  TextField(
                    controller: ctrl.searchCtrl,
                    onChanged: (v) => ctrl.searchQuery.value = v,
                    decoration: InputDecoration(
                      hintText: 'Search projects or clients',
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      suffixIcon: q.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              onPressed: () {
                                ctrl.searchCtrl.clear();
                                ctrl.searchQuery.value = '';
                              },
                            )
                          : null,
                      isDense: true,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.primary,
                onRefresh: ctrl.loadAll,
                child: ListView(
                  padding: const EdgeInsets.all(14),
                  children: [
                    if (q.isEmpty)
                      Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            _kpi('Active sites', '${ctrl.activeSitesCount}/${ctrl.sites.length}'),
                            _kpi('Progress', '${ctrl.overallProgress}%'),
                            _kpi(
                              'On site',
                              ctrl.totalWorkersMarkedToday == 0
                                  ? '—'
                                  : '${ctrl.totalWorkersPresentToday}/${ctrl.totalWorkersMarkedToday}',
                            ),
                            _kpi('Requests', '${ctrl.openMaterialRequestsCount}'),
                          ],
                        ),
                      ),
                    if (list.isEmpty)
                      const PortalEmptyState(
                        icon: Icons.folder_off_outlined,
                        title: 'No projects match',
                        subtitle: 'Try a different search term or create a new project.',
                      )
                    else
                      ...list.map((proj) {
                        final pid = proj['id'].toString();
                        final projSites = ctrl.sites.where((s) => s['projectId'] == pid).toList();
                        final avgProgress = projSites.isEmpty
                            ? 0
                            : (projSites.fold<int>(0, (s, x) => s + ((x['progress'] as num?)?.toInt() ?? 0)) /
                                    projSites.length)
                                .round();
                        final workersCount = projSites.fold<int>(
                          0,
                          (s, x) => s + (ctrl.workersBySite[x['id'].toString()]?.length ?? 0),
                        );
                        final openReqs = projSites.fold<int>(
                          0,
                          (s, x) =>
                              s +
                              (ctrl.requestsBySite[x['id'].toString()] ?? [])
                                  .where((r) => r['status'] == 'pending' || r['status'] == 'urgent')
                                  .length,
                        );

                        return Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: AppColors.dark,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      AppFormatters.initials((proj['name'] ?? '').toString()),
                                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text((proj['name'] ?? '').toString(),
                                            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.dark)),
                                        Text('${proj['client']} · ${proj['location']}',
                                            style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text('$avgProgress%', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                                      const Text('overall', style: TextStyle(fontSize: 10, color: AppColors.textMuted)),
                                    ],
                                  ),
                                  PopupMenuButton<String>(
                                    onSelected: (v) {
                                      if (v == 'add_site') _openSiteSheet(context, ctrl, pid);
                                      if (v == 'edit') _openProjectSheet(context, ctrl, existing: proj);
                                      if (v == 'delete') ctrl.deleteProject(pid);
                                    },
                                    itemBuilder: (_) => const [
                                      PopupMenuItem(value: 'add_site', child: Text('+ Add Site')),
                                      PopupMenuItem(value: 'edit', child: Text('Edit Project')),
                                      PopupMenuItem(value: 'delete', child: Text('Delete Project')),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: avgProgress / 100,
                                  minHeight: 5,
                                  backgroundColor: AppColors.dark.withValues(alpha: 0.1),
                                  valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${projSites.length} site${projSites.length == 1 ? '' : 's'} · $workersCount workers${openReqs > 0 ? ' · $openReqs requests open' : ''}',
                                style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                              ),
                              const SizedBox(height: 8),
                              ...projSites.map((s) {
                                final sid = s['id'].toString();
                                final isActive = s['status'] == 'active';
                                return InkWell(
                                  onTap: () => Get.to(() => SiteDetailView(siteId: sid)),
                                  borderRadius: BorderRadius.circular(12),
                                  child: Container(
                                    margin: const EdgeInsets.only(bottom: 6),
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF9FAFB),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: AppColors.border),
                                    ),
                                    child: Row(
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
                                                  const SizedBox(width: 6),
                                                  StatusPill.tone(isActive ? 'Active' : 'On hold', isActive ? 'green' : 'amber'),
                                                ],
                                              ),
                                              const SizedBox(height: 2),
                                              Text((s['location'] ?? '').toString(),
                                                  style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted)),
                                            ],
                                          ),
                                        ),
                                        Text('${s['progress'] ?? 0}%',
                                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                                        IconButton(
                                          icon: const Icon(Icons.edit_outlined, size: 17, color: AppColors.textMuted),
                                          visualDensity: VisualDensity.compact,
                                          onPressed: () => _openSiteSheet(context, ctrl, pid, existing: s),
                                        ),
                                        const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textMuted),
                                      ],
                                    ),
                                  ),
                                );
                              }),
                            ],
                          ),
                        );
                      }),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _kpi(String label, String val) {
    return Expanded(
      child: Column(
        children: [
          Text(label.toUpperCase(), style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w800, color: AppColors.textMuted)),
          const SizedBox(height: 2),
          Text(val, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.dark)),
        ],
      ),
    );
  }
}
