import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/portal_widgets.dart';
import 'projects_controller.dart';

class SiteDocumentsTab extends StatelessWidget {
  final Map<String, dynamic> site;
  const SiteDocumentsTab({super.key, required this.site});

  static const _categories = ['Drawings', 'BOQ', 'Measurement book', 'Variations'];

  void _openAddEditDocSheet(
    BuildContext context,
    ProjectsController ctrl,
    String siteId, {
    Map<String, dynamic>? existing,
  }) {
    final nameCtrl = TextEditingController(text: existing?['name']?.toString() ?? '');
    final metaCtrl = TextEditingController(text: existing?['meta']?.toString() ?? '');
    var category = existing?['category']?.toString() ?? 'Drawings';

    showPortalSheet(
      context,
      title: existing == null ? 'Add document' : 'Edit document',
      subtitle: site['name'].toString(),
      builder: (ctx) => StatefulBuilder(
        builder: (_, setS) => Column(
          children: [
            DropdownButtonFormField<String>(
              initialValue: _categories.contains(category) ? category : _categories.first,
              decoration: const InputDecoration(labelText: 'Category'),
              items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
              onChanged: (v) => setS(() => category = v ?? category),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Document name', hintText: 'Structural drawings — Block B'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: metaCtrl,
              decoration: const InputDecoration(labelText: 'Notes / revision', hintText: 'Drawing · R4'),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  if (nameCtrl.text.trim().isEmpty) return;
                  final payload = {
                    'category': category,
                    'name': nameCtrl.text.trim(),
                    'meta': metaCtrl.text.trim(),
                    'date': AppFormatters.todayIso(),
                  };
                  Navigator.pop(ctx);
                  if (existing == null) {
                    await ctrl.addSiteDocument(siteId, payload);
                  } else {
                    await ctrl.updateSiteDocument(siteId, existing['id'].toString(), payload);
                  }
                },
                child: Text(existing == null ? 'Save document' : 'Save changes'),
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
      final docs = ctrl.siteDocumentsBySite[siteId] ?? [];

      return ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('CATEGORIES', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.textMuted)),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6)),
                onPressed: () => _openAddEditDocSheet(context, ctrl, siteId),
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('Add document', style: TextStyle(fontSize: 11.5)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.1,
            children: _categories.map((cat) {
              final count = docs.where((d) => d['category'] == cat).length;
              return Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 16,
                      backgroundColor: AppColors.infoSoft,
                      child: Icon(Icons.description_outlined, size: 16, color: AppColors.info),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(cat, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                          Text('$count items', style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted)),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          SectionCard(
            title: 'Recently updated',
            child: docs.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Text('No documents yet.', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                    ),
                  )
                : Column(
                    children: docs.map((d) {
                      final did = d['id'].toString();
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text((d['name'] ?? '').toString(), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                        subtitle: Text('${d['category']} · ${d['meta']} · ${AppFormatters.mediumDate((d['date'] ?? '').toString())}',
                            style: const TextStyle(fontSize: 10.5)),
                        trailing: PopupMenuButton<String>(
                          onSelected: (v) {
                            if (v == 'edit') _openAddEditDocSheet(context, ctrl, siteId, existing: d);
                            if (v == 'delete') ctrl.deleteSiteDocument(siteId, did);
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'edit', child: Text('Edit')),
                            PopupMenuItem(value: 'delete', child: Text('Delete')),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
          ),
        ],
      );
    });
  }
}
