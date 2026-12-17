import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/portal_widgets.dart';
import '../chat/chat_controller.dart';
import '../chat/company_chat_detail_view.dart';
import '../tenders/company_work_card.dart';
import '../tenders/create_edit_tender_sheet.dart';
import '../tenders/tender_applications_view.dart';
import '../tenders/tender_controller.dart';
import 'applicant_management_view.dart';
import 'hiring_controller.dart';
import 'post_job_view.dart';

class HiringView extends StatelessWidget {
  const HiringView({super.key});

  static const _trades = [
    'Brickwork',
    'Plaster Work',
    'Paint Work',
    'Tile Work',
    'Steel Fixing',
    'Plumbing',
    'Electrical',
  ];

  static const _categories = [
    'Engineers',
    'Operators',
    'Drivers',
    'Supervisors',
    'Technicians',
  ];

  static const _jobTypes = ['Full-time', 'Part-time', 'Contract'];

  // Predefined skills for job posting
  static const _predefinedSkills = [
    'Brickwork',
    'Plastering',
    'Blockwork',
    'Concrete Work',
    'Shuttering',
    'Bar Bending',
    'Steel Fixing',
    'Formwork',
    'Scaffolding',
    'Painting',
    'Tiling',
    'Waterproofing',
    'Plumbing',
    'Electrical',
    'Carpentry',
    'Masonry',
    'Excavation',
    'Surveying',
    'Supervision',
    'Quality Control',
    'Safety Officer',
    'Machine Operation',
    'Crane Operation',
    'Heavy Equipment',
    'Estimation',
    'Project Management',
    'Site Management',
    'Quantity Surveying',
    'AutoCAD',
    'Revit',
    'BIM',
  ];

  // Predefined role types
  static const _roleTypes = [
    'mason',
    'carpenter',
    'electrician',
    'plumber',
    'welder',
    'painter',
    'tiler',
    'steel_fixer',
    'shuttering_carpenter',
    'bar_bender',
    'scaffolder',
    'crane_operator',
    'excavator_operator',
    'loader_operator',
    'concrete_pump_operator',
    'foreman',
    'supervisor',
    'site_engineer',
    'project_manager',
    'quantity_surveyor',
    'estimator',
    'safety_officer',
    'quality_engineer',
    'store_keeper',
    'document_controller',
    'cad_operator',
    'bim_modeler',
  ];

  // Predefined job types
  static const _jobTypeOptions = [
    'Site Work',
    'Office Work',
    'Remote',
    'Hybrid',
    'Field Work',
    'Workshop',
    'Fabrication',
    'Installation',
    'Maintenance',
    'Construction',
    'Renovation',
    'Demolition',
    'Civil Works',
    'Structural Works',
    'Finishing Works',
    'MEP Works',
    'Interior Works',
    'Exterior Works',
  ];

  // ───────────────────────── JOB SHEET ─────────────────────────
  void _openPostJobSheet(
    BuildContext context,
    HiringController ctrl, {
    Map<String, dynamic>? existing,
  }) {
    final titleCtrl = TextEditingController(
      text: existing?['title']?.toString() ?? '',
    );
    final locCtrl = TextEditingController(
      text: existing?['location']?.toString() ?? '',
    );
    final descCtrl = TextEditingController(
      text: existing?['description']?.toString() ?? '',
    );
    final compCtrl = TextEditingController(
      text: existing?['compensation']?.toString() ?? '',
    );
    final workforceCtrl = TextEditingController(
      text: existing?['workforceRequired']?.toString() ?? '',
    );
    final projectTypeCtrl = TextEditingController(
      text: existing?['projectType']?.toString() ?? '',
    );
    final expLevelCtrl = TextEditingController(
      text: existing?['experienceLevel']?.toString() ?? '',
    );
    final expReqCtrl = TextEditingController(
      text: existing?['experienceRequired']?.toString() ?? '',
    );
    final customSkillCtrl = TextEditingController();

    // Skills state - multi-select with predefined + custom
    final selectedSkills = <String>{};
    if (existing?['skills'] is List) {
      for (final s in (existing!['skills'] as List)) {
        selectedSkills.add(s.toString());
      }
    }

    var category = existing == null ? 'Engineers' : _jobCategory(existing);
    var type = existing == null ? 'Full-time' : _jobType(existing);
    var status = existing?['status']?.toString() ?? 'published';
    var roleType = existing?['type']?.toString() ?? '';
    var jobType = existing?['jobType']?.toString() ?? '';
    // A dropdown crashes if its value is not one of its items
    if (!_categories.contains(category)) category = _categories.first;
    if (!_jobTypes.contains(type)) type = _jobTypes.first;
    if (!_roleTypes.contains(roleType) && roleType.isNotEmpty) roleType = '';
    if (!_jobTypeOptions.contains(jobType) && jobType.isNotEmpty) jobType = '';

    // AI Description Generator
    bool _isGeneratingDesc = false;
    Future<void> _generateDescription(StateSetter setSheetState) async {
      final title = titleCtrl.text.trim();
      final location = locCtrl.text.trim();
      if (title.isEmpty || location.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please fill in Job Title and Location first'),
          ),
        );
        return;
      }

      setSheetState(() => _isGeneratingDesc = true);
      try {
        final skills = selectedSkills.join(',');

        final queryParams = <String, String>{
          'title': title,
          'location': location,
          if (skills.isNotEmpty) 'skills': skills,
          if (compCtrl.text.trim().isNotEmpty)
            'compensation': compCtrl.text.trim(),
          if (workforceCtrl.text.trim().isNotEmpty)
            'workforceRequired': workforceCtrl.text.trim(),
          if (projectTypeCtrl.text.trim().isNotEmpty)
            'projectType': projectTypeCtrl.text.trim(),
          if (expLevelCtrl.text.trim().isNotEmpty)
            'experienceLevel': expLevelCtrl.text.trim(),
          if (category.isNotEmpty) 'category': category,
          if (type.isNotEmpty) 'employmentType': type,
          if (jobType.isNotEmpty) 'jobType': jobType,
          if (roleType.isNotEmpty) 'type': roleType,
          if (expReqCtrl.text.trim().isNotEmpty)
            'experienceRequired': expReqCtrl.text.trim(),
        };

        final desc = await ctrl.generateJobDescription(queryParams);

        if (desc != null && desc.isNotEmpty) {
          descCtrl.text = desc;
          setSheetState(() {}); // Refresh the text field
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Description generated ✓'),
              backgroundColor: AppColors.success,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to generate description'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to generate: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      } finally {
        setSheetState(() => _isGeneratingDesc = false);
      }
    }

    showPortalSheet(
      context,
      title: existing == null ? 'Post a job' : 'Edit job',
      subtitle: 'Publish a role and collect applications.',
      builder: (ctx) => StatefulBuilder(
        builder: (_, setSheetState) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Job title *',
                hintText: 'Mason - Brickwork & Plastering',
              ),
            ),
            const SizedBox(height: 10),
            // Location
            TextField(
              controller: locCtrl,
              decoration: const InputDecoration(
                labelText: 'Location *',
                hintText: 'Andheri West, Mumbai',
              ),
            ),
            const SizedBox(height: 10),
            // Skills - Multi-select with predefined + custom
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'Skills *',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.dark,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${selectedSkills.length} selected',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                // Predefined skills dropdown
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Add predefined skill',
                    hintText: 'Select a skill…',
                    prefixIcon: Icon(Icons.add_circle_outline, size: 18),
                  ),
                  items: _predefinedSkills
                      .where((s) => !selectedSkills.contains(s))
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setSheetState(() => selectedSkills.add(v));
                    }
                  },
                ),
                const SizedBox(height: 8),
                // Custom skill input
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: customSkillCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Or add custom skill',
                          hintText: 'Type and press Enter',
                          prefixIcon: Icon(Icons.edit_outlined, size: 18),
                        ),
                        onSubmitted: (val) {
                          final skill = val.trim();
                          if (skill.isNotEmpty) {
                            setSheetState(() {
                              selectedSkills.add(skill);
                              customSkillCtrl.clear();
                            });
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () {
                        final skill = customSkillCtrl.text.trim();
                        if (skill.isNotEmpty) {
                          setSheetState(() {
                            selectedSkills.add(skill);
                            customSkillCtrl.clear();
                          });
                        }
                      },
                      icon: const Icon(Icons.add, color: AppColors.primary),
                      tooltip: 'Add custom skill',
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Selected skills chips
                if (selectedSkills.isNotEmpty)
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: selectedSkills.map((skill) {
                      return Chip(
                        label: Text(
                          skill,
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        deleteIcon: const Icon(Icons.close, size: 16),
                        onDeleted: () =>
                            setSheetState(() => selectedSkills.remove(skill)),
                        backgroundColor: AppColors.primarySoft,
                        side: BorderSide(color: AppColors.primaryBorder),
                        labelStyle: TextStyle(color: AppColors.primaryDark),
                      );
                    }).toList(),
                  )
                else
                  Text(
                    'No skills added yet',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            // Description + Generate button
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    controller: descCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Job description *',
                      hintText: 'Responsibilities and requirements…',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  height: 56, // matches TextField height with maxLines:3
                  child: OutlinedButton.icon(
                    onPressed: _isGeneratingDesc
                        ? null
                        : () => _generateDescription(setSheetState),
                    icon: _isGeneratingDesc
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.auto_awesome, size: 18),
                    label: Text(
                      _isGeneratingDesc ? 'Generating…' : 'AI Generate',
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: BorderSide(color: AppColors.primary),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            // Compensation & Workforce
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: compCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Daily compensation (₹)',
                      hintText: '800',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: workforceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Openings',
                      hintText: '5',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            // Project type & Experience level
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: projectTypeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Project type',
                      hintText: 'Residential',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: expLevelCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Experience level',
                      hintText: '3+ years',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            // Category & Employment type
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: category,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: _categories
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (v) =>
                        setSheetState(() => category = v ?? category),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: type,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Employment type',
                    ),
                    items: _jobTypes
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (v) => setSheetState(() => type = v ?? type),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            // Job type & Role type (dropdowns)
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: jobType.isNotEmpty ? jobType : null,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Job type',
                      hintText: 'Select job type',
                    ),
                    items: _jobTypeOptions
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (v) => setSheetState(() => jobType = v ?? ''),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: roleType.isNotEmpty ? roleType : null,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Role type',
                      hintText: 'Select role type',
                    ),
                    items: _roleTypes
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (v) => setSheetState(() => roleType = v ?? ''),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            // Experience required
            TextField(
              controller: expReqCtrl,
              decoration: const InputDecoration(
                labelText: 'Experience required',
                hintText: '3+ years',
              ),
            ),
            const SizedBox(height: 10),
            // Status
            DropdownButtonFormField<String>(
              initialValue: status,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Status'),
              items: const [
                DropdownMenuItem(value: 'draft', child: Text('Draft')),
                DropdownMenuItem(value: 'published', child: Text('Published')),
                // DropdownMenuItem(value: 'closed', child: Text('Closed')),
              ],
              onChanged: (v) => setSheetState(() => status = v ?? status),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  if (titleCtrl.text.trim().isEmpty ||
                      locCtrl.text.trim().isEmpty ||
                      descCtrl.text.trim().isEmpty)
                    return;
                  if (selectedSkills.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Please add at least one skill'),
                        backgroundColor: AppColors.error,
                      ),
                    );
                    return;
                  }

                  final payload = {
                    'title': titleCtrl.text.trim(),
                    'location': locCtrl.text.trim(),
                    'skills': selectedSkills.toList(),
                    'description': descCtrl.text.trim(),
                    'compensation': compCtrl.text.trim().isNotEmpty
                        ? int.tryParse(compCtrl.text.trim())
                        : null,
                    'workforceRequired': workforceCtrl.text.trim().isNotEmpty
                        ? int.tryParse(workforceCtrl.text.trim())
                        : null,
                    'projectType': projectTypeCtrl.text.trim().isNotEmpty
                        ? projectTypeCtrl.text.trim()
                        : null,
                    'experienceLevel': expLevelCtrl.text.trim().isNotEmpty
                        ? expLevelCtrl.text.trim()
                        : null,
                    'category': category,
                    'employmentType': type,
                    'jobType': jobType.isNotEmpty ? jobType : null,
                    'type': roleType.isNotEmpty ? roleType : null,
                    'experienceRequired': expReqCtrl.text.trim().isNotEmpty
                        ? expReqCtrl.text.trim()
                        : null,
                    'status': status,
                  };
                  // Remove null values
                  payload.removeWhere(
                    (k, v) => v == null || (v is List && v.isEmpty),
                  );

                  Navigator.pop(ctx);
                  if (existing == null) {
                    await ctrl.createJob(payload);
                  } else {
                    await ctrl.updateJob(existing['id'].toString(), payload);
                  }
                },
                child: Text(existing == null ? 'Post job' : 'Save changes'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ───────────────────────── WORK SHEET ─────────────────────────
  void _openPostWorkSheet(
    BuildContext context,
    HiringController ctrl, {
    Map<String, dynamic>? existing,
  }) {
    final titleCtrl = TextEditingController(
      text: existing?['title']?.toString() ?? '',
    );
    final locCtrl = TextEditingController(
      text: existing?['location']?.toString() ?? '',
    );
    final scopeCtrl = TextEditingController(
      text: existing?['scope']?.toString() ?? '',
    );
    final budgetCtrl = TextEditingController(
      text: existing?['budget']?.toString() ?? '',
    );
    final durCtrl = TextEditingController(
      text: existing?['duration']?.toString() ?? '',
    );
    var trade = existing?['trade']?.toString() ?? 'Brickwork';
    if (!_trades.contains(trade)) trade = _trades.first;

    showPortalSheet(
      context,
      title: existing == null
          ? 'Post subcontract work'
          : 'Edit subcontract work',
      subtitle: 'Brickwork, plaster, paint, tile work and more.',
      builder: (ctx) => StatefulBuilder(
        builder: (_, setSheetState) => Column(
          children: [
            DropdownButtonFormField<String>(
              initialValue: trade,
              decoration: const InputDecoration(labelText: 'Trade'),
              items: _trades
                  .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                  .toList(),
              onChanged: (v) => setSheetState(() => trade = v ?? trade),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Work title',
                hintText: 'Brickwork — Block C, floors 4–8',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: locCtrl,
              decoration: const InputDecoration(
                labelText: 'Location',
                hintText: 'Andheri West, Mumbai',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: scopeCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Scope',
                hintText: 'Quantum, inclusions and material scope…',
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: budgetCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Budget (₹)',
                      hintText: '1850000',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: durCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Duration',
                      hintText: '45 days',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  if (titleCtrl.text.trim().isEmpty) return;
                  final payload = {
                    'trade': trade,
                    'title': titleCtrl.text.trim(),
                    'location': locCtrl.text.trim(),
                    'scope': scopeCtrl.text.trim(),
                    'budget': int.tryParse(budgetCtrl.text.trim()) ?? 0,
                    'duration': durCtrl.text.trim(),
                  };
                  Navigator.pop(ctx);
                  if (existing == null) {
                    await ctrl.createWorkPost(payload);
                  } else {
                    await ctrl.updateWorkPost(
                      existing['id'].toString(),
                      payload,
                    );
                  }
                },
                child: Text(existing == null ? 'Post work' : 'Save changes'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ───────────────────────── APPLICANT CHAT ─────────────────────────
  void _openApplicantChat(
    BuildContext context,
    HiringController ctrl,
    Map<String, dynamic> thread,
  ) {
    final key = thread['key'].toString();
    final msgCtrl = TextEditingController();
    ctrl.loadApplicantChat(key, seed: thread['seed']?.toString());

    showPortalSheet(
      context,
      title: thread['name'].toString(),
      subtitle: '${thread['headline']} · ${thread['status']}',
      builder: (ctx) => Column(
        children: [
          Container(
            height: 260,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Obx(() {
              if (ctrl.chatLoading.value) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                );
              }
              final msgs = ctrl.activeChatMessages;
              if (msgs.isEmpty) {
                return const Center(
                  child: Text(
                    'No messages yet — say hello.',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                );
              }
              return ListView.separated(
                itemCount: msgs.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final m = msgs[i];
                  final isMe = m['from'] == 'me';
                  return Align(
                    alignment: isMe
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 260),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isMe ? AppColors.primary : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: isMe
                            ? null
                            : Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            (m['text'] ?? '').toString(),
                            style: TextStyle(
                              fontSize: 12.5,
                              color: isMe ? Colors.white : AppColors.dark,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            (m['time'] ?? '').toString(),
                            style: TextStyle(
                              fontSize: 9.5,
                              color: isMe
                                  ? Colors.white70
                                  : AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            }),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: msgCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Write a message…',
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                style: IconButton.styleFrom(backgroundColor: AppColors.primary),
                icon: const Icon(
                  Icons.send_rounded,
                  color: Colors.white,
                  size: 18,
                ),
                onPressed: () {
                  final txt = msgCtrl.text.trim();
                  if (txt.isEmpty) return;
                  msgCtrl.clear();
                  ctrl.sendApplicantMessage(key, txt);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ───────────────────────── BUILD ─────────────────────────
  @override
  Widget build(BuildContext context) {
    final ctrl = Get.isRegistered<HiringController>()
        ? Get.find<HiringController>()
        : Get.put(HiringController());
    final tenderCtrl = Get.find<TenderController>();
    final chatCtrl = Get.find<ChatController>();

    return Obx(() {
      final tab = ctrl.selectedTab.value;
      final threads = ctrl.shortlistedAndHiredThreads;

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
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Obx(() {
                              final titles = ['Jobs', 'Subcontract', 'Chats'];
                              return Text(
                                titles[ctrl.selectedTab.value.clamp(0, 2)],
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.dark,
                                ),
                              );
                            }),

                            // Only on the Jobs tab
                            if (tab == 0)
                              Obx(() {
                                final active =
                                    ctrl.jobStatusCounts['active'] ?? 0;
                                final closed =
                                    ctrl.jobStatusCounts['closed'] ?? 0;
                                final draft =
                                    ctrl.jobStatusCounts['draft'] ?? 0;
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '$active active · $draft draft · $closed closed'
                                      '${ctrl.pendingApplicationsCount > 0 ? ' · ${ctrl.pendingApplicationsCount} new application${ctrl.pendingApplicationsCount == 1 ? '' : 's'}' : ''}',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                    if (ctrl.jobStatusLoading.value)
                                      const LinearProgressIndicator(
                                        minHeight: 2,
                                      ),
                                  ],
                                );
                              }),
                          ],
                        ),
                      ),
                      if (tab != 2)
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                          ),
                          onPressed: () {
                            if (tab == 0) {
                              // _openPostJobSheet(context, ctrl);

                              Get.to(() => const PostJobView());
                            } else {
                              _showSubcontractCreateChoice(context, ctrl);
                            }
                          },
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: Text(tab == 0 ? 'POST JOB' : 'POST WORK'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Obx(() {
                    final totalJobs =
                        ctrl.jobStatusCounts['total'] ?? ctrl.jobs.length;
                    return SegmentedBar<int>(
                      value: tab,
                      onChanged: (v) {
                        ctrl.selectedTab.value = v;
                        if (v != 2) ctrl.refreshApplications();
                      },
                      options: [
                        (0, 'Jobs ($totalJobs)'),
                        (
                          1,
                          'Subcontract (${ctrl.workPosts.length + tenderCtrl.tenders.length})',
                        ),
                        (
                          2,
                          'Chats (${threads.length + chatCtrl.conversations.length})',
                        ),
                      ],
                    );
                  }),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () => Future.wait([
                  ctrl.loadAll(),
                  tenderCtrl.loadAll(),
                  chatCtrl.loadConversations(),
                ]),
                child: tab == 0
                    ? _buildJobsTab(context, ctrl)
                    : tab == 1
                    ? _buildSubcontractTab(context, ctrl, tenderCtrl)
                    : _buildChatsTab(context, ctrl, chatCtrl, threads),
              ),
            ),
          ],
        ),
      );
    });
  }

  void _showSubcontractCreateChoice(
    BuildContext context,
    HiringController ctrl,
  ) {
    showPortalSheet(
      context,
      title: 'Post subcontract work',
      subtitle: 'Choose posting type',
      builder: (ctx) => Column(
        children: [
          ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: AppColors.border),
            ),
            leading: const CircleAvatar(
              backgroundColor: AppColors.primarySoft,
              child: Icon(Icons.handyman_rounded, color: AppColors.primary),
            ),
            title: const Text(
              'Subcontract Trade Work',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: const Text(
              'Brickwork, plaster, paint, tile, steel fixing',
            ),
            onTap: () {
              Navigator.pop(ctx);
              _openPostWorkSheet(context, ctrl);
            },
          ),
          const SizedBox(height: 10),
          ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: AppColors.border),
            ),
            leading: const CircleAvatar(
              backgroundColor: AppColors.infoSoft,
              child: Icon(Icons.assignment_outlined, color: AppColors.info),
            ),
            title: const Text(
              'Formal Tender / Work Package',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: const Text(
              'Multi-trade tender with BOQ & bid award workflow',
            ),
            onTap: () {
              Navigator.pop(ctx);
              CreateEditTenderSheet.show();
            },
          ),
        ],
      ),
    );
  }

  // ───────────────────────── JOBS TAB ─────────────────────────
  Widget _buildJobsTab(BuildContext context, HiringController ctrl) {
    if (ctrl.jobs.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(14),
        children: const [
          PortalEmptyState(
            icon: Icons.work_outline_rounded,
            title: 'No job postings',
            subtitle: 'Post a role to start receiving applications.',
          ),
        ],
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: ctrl.jobs.length,
      itemBuilder: (_, i) {
        final j = ctrl.jobs[i];
        final jid = j['id'].toString();
        final apps = ctrl.applicantsForJob(jid);
        final shortlisted = apps
            .where((a) => a['status'] == 'shortlisted')
            .length;
        final hired = apps.where((a) => a['status'] == 'hired').length;
        // The API sends "published" for live jobs
        final active = j['status'] == 'active' || j['status'] == 'published';
        final title = (j['title'] ?? '').toString();
        final location = (j['location'] ?? '').toString();
        final salary = _formatSalary(j['salary']);
        final type = _jobType(j);
        final experience = _formatExperience(j['experience']);
        const grey = TextStyle(fontSize: 12, color: AppColors.textSecondary);

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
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
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.dark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 13,
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(width: 3),
                            Expanded(
                              child: Text(
                                location,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  StatusPill.tone(
                    active ? 'active' : 'closed',
                    active ? 'green' : 'gray',
                  ),
                  PopupMenuButton<String>(
                    onSelected: (v) {
                      if (v == 'edit')
                        _openPostJobSheet(context, ctrl, existing: j);
                      if (v == 'delete') ctrl.deleteJob(jid);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit Job')),
                      PopupMenuItem(value: 'delete', child: Text('Delete Job')),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  Text(
                    salary,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.success,
                    ),
                  ),
                  Text('• $type', style: grey),
                  Text('• $experience', style: grey),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${apps.length} applied · $shortlisted shortlisted · $hired hired',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Get.to(
                    () => ApplicantManagementView(
                      title: title,
                      meta: [location, salary, type, experience],
                      postedAt: _postedText(j),
                      descriptionLabel: 'About this role',
                      description: (j['description'] ?? '').toString(),
                      closed: j['status'] == 'closed',
                      onToggleStatus: () => ctrl.toggleJobStatus(jid),
                      getApplicants: () => ctrl
                          .applicantsForJob(jid)
                          .map(
                            (a) => {
                              ...a,
                              'headline': a['currentCompany'] ?? '',
                            },
                          )
                          .toList(),
                      onStatusChange: (appId, st) =>
                          ctrl.updateJobApplicantStatus(
                            jobId: jid,
                            applicantId: appId,
                            status: st,
                          ),
                      chatKeyPrefix: 'job:$jid',
                      chatSeed:
                          "Hi, I've applied for the $title role. Could we discuss the site and salary details?",
                    ),
                  ),
                  child: const Text('Manage applications'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ───────────────────────── SUBCONTRACT TAB ─────────────────────────
  Widget _buildSubcontractTab(
    BuildContext context,
    HiringController ctrl,
    TenderController tenderCtrl,
  ) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        const Text(
          'SUBCONTRACT WORK POSTS',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 8),
        if (ctrl.workPosts.isEmpty)
          const PortalEmptyState(
            icon: Icons.handyman_outlined,
            title: 'No subcontract work posted',
            subtitle:
                'Post brickwork, plaster, paint or tile work to find contractors.',
          )
        else
          ...ctrl.workPosts.map((w) {
            final wid = w['id'].toString();
            final apps = ctrl.applicationsForWork(wid);
            final shortlisted = apps
                .where((a) => a['status'] == 'shortlisted')
                .length;
            final active = w['active'] == true;

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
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
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            StatusPill.tone(
                              (w['trade'] ?? '').toString(),
                              'primary',
                            ),
                            const SizedBox(height: 6),
                            Text(
                              (w['title'] ?? '').toString(),
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.dark,
                              ),
                            ),
                            Text(
                              (w['location'] ?? '').toString(),
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      StatusPill.tone(
                        active ? 'Active' : 'Closed',
                        active ? 'green' : 'gray',
                      ),
                      PopupMenuButton<String>(
                        onSelected: (v) {
                          if (v == 'edit')
                            _openPostWorkSheet(context, ctrl, existing: w);
                          if (v == 'delete') ctrl.deleteWorkPost(wid);
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                            value: 'edit',
                            child: Text('Edit Work Post'),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Text('Delete Work Post'),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    (w['scope'] ?? '').toString(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${AppFormatters.compactInr((w['budget'] as num?) ?? 0)} · ${w['duration']} · ${apps.length} applications · $shortlisted shortlisted',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.dark,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Get.to(
                        () => ApplicantManagementView(
                          title: (w['title'] ?? '').toString(),
                          badge: (w['trade'] ?? '').toString(),
                          meta: [
                            (w['location'] ?? '').toString(),
                            AppFormatters.compactInr(
                              (w['budget'] as num?) ?? 0,
                            ),
                            (w['duration'] ?? '').toString(),
                          ],
                          postedAt: (w['postedAt'] ?? '').toString(),
                          descriptionLabel: 'Scope of work',
                          description: (w['scope'] ?? '').toString(),
                          closed: w['active'] != true,
                          onToggleStatus: () => ctrl.toggleWorkPostStatus(wid),
                          getApplicants: () => ctrl
                              .applicationsForWork(wid)
                              .map(
                                (a) => {
                                  ...a,
                                  'headline': a['company'] ?? '',
                                  'location': w['location'] ?? '',
                                  'appliedDate': a['appliedAt'] ?? '',
                                  'note': AppFormatters.compactInr(
                                    (a['quote'] as num?) ?? 0,
                                  ),
                                },
                              )
                              .toList(),
                          onStatusChange: (appId, st) =>
                              ctrl.updateWorkApplicationStatus(
                                applicationId: appId,
                                status: st,
                              ),
                          chatKeyPrefix: 'work:$wid',
                          chatSeed:
                              "Hello, I've submitted a quote for ${w['title']}. Can we go over the scope and site access?",
                        ),
                      ),
                      child: const Text('Manage applications'),
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  // ───────────────────────── CHATS TAB ─────────────────────────
  Widget _buildChatsTab(
    BuildContext context,
    HiringController ctrl,
    ChatController chatCtrl,
    List<Map<String, dynamic>> threads,
  ) {
    if (threads.isEmpty && chatCtrl.conversations.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(14),
        children: const [
          PortalEmptyState(
            icon: Icons.chat_bubble_outline_rounded,
            title: 'No chats yet',
            subtitle:
                'Shortlist an applicant or start a subcontractor conversation.',
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        if (threads.isNotEmpty) ...[
          const Text(
            'SHORTLISTED & HIRED APPLICANTS',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 8),
          ...threads.map((t) {
            final st = t['status'].toString();
            return InkWell(
              onTap: () => _openApplicantChat(context, ctrl, t),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: AppColors.primary,
                      child: Text(
                        AppFormatters.initials(t['name'].toString()),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  t['name'].toString(),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ),
                              StatusPill.tone(
                                st,
                                st == 'hired' ? 'green' : 'amber',
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            t['headline'].toString(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
        if (chatCtrl.conversations.isNotEmpty) ...[
          const SizedBox(height: 10),
          const Text(
            'SUBCONTRACTOR CONVERSATIONS',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 8),
          ...chatCtrl.conversations.map((c) {
            final cid = (c['id'] ?? '').toString();
            final name = (c['name'] ?? 'Subcontractor').toString();
            final unread = (c['unreadCount'] as num?)?.toInt() ?? 0;
            return InkWell(
              onTap: () => Get.to(
                () => CompanyChatDetailView(conversationId: cid, title: name),
              ),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: AppColors.primarySoft,
                      child: Text(
                        AppFormatters.initials(name),
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                          Text(
                            (c['lastMessage'] ?? '').toString(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (unread > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '$unread',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          }),
        ],
      ],
    );
  }
}

// ───────────────────────── JOB FORMATTERS ─────────────────────────
// {min: 8, max: 8, unit: /day}  ->  ₹8/day
String _formatSalary(dynamic s) {
  if (s is! Map) return (s ?? '').toString();
  final min = s['min'], max = s['max'];
  final unit = s['unit'] ?? '';
  if (min == null && max == null) return 'Not specified';
  if (min == null || max == null || min == max) return '₹${min ?? max}$unit';
  return '₹$min - ₹$max$unit';
}

// {min: 0, max: 5, unit: years}  ->  0-5 years
String _formatExperience(dynamic e) {
  if (e is! Map) return (e ?? '').toString();
  final min = e['min'] ?? 0, max = e['max'];
  final unit = e['unit'] ?? 'years';
  if (max == null || min == max) return '$min $unit';
  return '$min-$max $unit';
}

String _jobType(Map j) =>
    (j['type'] ?? j['employmentType'] ?? j['projectType'] ?? 'Full-time')
        .toString();

String _jobCategory(Map j) {
  final skills = j['skills'];
  final first = skills is List && skills.isNotEmpty ? skills.first : null;
  return (j['category'] ?? first ?? 'Engineers').toString();
}

String _postedText(Map j) {
  final days = j['postedDaysAgo'];
  if (days == null) return (j['postedDate'] ?? '').toString();
  if (days == 0) return 'Today';
  return days == 1 ? '1 day ago' : '$days days ago';
}
