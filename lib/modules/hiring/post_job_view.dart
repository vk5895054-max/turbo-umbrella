import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import 'hiring_controller.dart';
import 'searchable_picker.dart';

class PostJobView extends StatefulWidget {
  final Map<String, dynamic>? existing;
  const PostJobView({super.key, this.existing});

  @override
  State<PostJobView> createState() => _PostJobViewState();
}

class _PostJobViewState extends State<PostJobView> {
  static const categories = [
    'Engineers',
    'Operators',
    'Drivers',
    'Supervisors',
    'Technicians',
  ];
  static const employmentTypes = ['Full-time', 'Part-time', 'Contract'];
  static const statuses = ['published', 'draft'];

  static const predefinedSkills = [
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

  static const roleTypes = [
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

  static const jobTypeOptions = [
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

  late final HiringController ctrl = Get.isRegistered<HiringController>()
      ? Get.find<HiringController>()
      : Get.put(HiringController());

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController titleCtrl;
  late final TextEditingController locCtrl;
  late final TextEditingController descCtrl;
  late final TextEditingController compCtrl;
  late final TextEditingController workforceCtrl;
  late final TextEditingController projectTypeCtrl;
  late final TextEditingController expLevelCtrl;
  late final TextEditingController expReqCtrl;

  final Set<String> skills = {};
  String category = categories.first;
  String employmentType = employmentTypes.first;
  String status = 'published';
  String jobType = '';
  String roleType = '';
  String targetRole = 'job_seeker'; // job_seeker | subcontractor | both

  bool generating = false;
  bool saving = false;

  bool get isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    String t(String k) => e?[k]?.toString() ?? '';
    titleCtrl = TextEditingController(text: t('title'));
    locCtrl = TextEditingController(text: t('location'));
    descCtrl = TextEditingController(text: t('description'));
    compCtrl = TextEditingController(text: t('compensation'));
    workforceCtrl = TextEditingController(text: t('workforceRequired'));
    projectTypeCtrl = TextEditingController(text: t('projectType'));
    expLevelCtrl = TextEditingController(text: t('experienceLevel'));
    expReqCtrl = TextEditingController(text: t('experienceRequired'));

    if (e?['skills'] is List) {
      for (final s in e!['skills'] as List) {
        skills.add(s.toString());
      }
    }
    if (categories.contains(t('category'))) category = t('category');
    if (employmentTypes.contains(t('employmentType')))
      employmentType = t('employmentType');
    if (statuses.contains(t('status'))) status = t('status');
    if (jobTypeOptions.contains(t('jobType'))) jobType = t('jobType');
    if (roleTypes.contains(t('type'))) roleType = t('type');
    final tr = t('targetRole');
    if (['job_seeker', 'subcontractor', 'both'].contains(tr)) {
      targetRole = tr;
    }
  }

  String _targetRoleLabel(String v) => switch (v) {
    'subcontractor' => 'Subcontractors',
    'both' => 'Both',
    _ => 'Job Seekers',
  };

  @override
  void dispose() {
    for (final c in [
      titleCtrl,
      locCtrl,
      descCtrl,
      compCtrl,
      workforceCtrl,
      projectTypeCtrl,
      expLevelCtrl,
      expReqCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _snack(String msg, {Color? color}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg), backgroundColor: color));
  }

  Future<void> _pickSingle({
    required String title,
    required List<String> options,
    required String current,
    required ValueChanged<String> onPicked,
    String Function(String)? labelOf,
  }) async {
    final r = await showSearchPicker(
      context,
      title: title,
      options: options,
      selected: current,
      labelOf: labelOf,
    );
    if (r != null) setState(() => onPicked(r));
  }

  Future<void> _pickSkills() async {
    final r = await showMultiSearchPicker(
      context,
      title: 'Select skills',
      options: predefinedSkills,
      selected: skills,
    );
    if (r != null) {
      setState(() {
        skills
          ..clear()
          ..addAll(r);
      });
    }
  }

  Future<void> _generateDescription() async {
    final title = titleCtrl.text.trim();
    final location = locCtrl.text.trim();
    if (title.isEmpty || location.isEmpty) {
      _snack('Please fill in Job Title and Location first');
      return;
    }
    setState(() => generating = true);
    try {
      final q = <String, String>{
        'title': title,
        'location': location,
        if (skills.isNotEmpty) 'skills': skills.join(','),
        if (compCtrl.text.trim().isNotEmpty)
          'compensation': compCtrl.text.trim(),
        if (workforceCtrl.text.trim().isNotEmpty)
          'workforceRequired': workforceCtrl.text.trim(),
        if (projectTypeCtrl.text.trim().isNotEmpty)
          'projectType': projectTypeCtrl.text.trim(),
        if (expLevelCtrl.text.trim().isNotEmpty)
          'experienceLevel': expLevelCtrl.text.trim(),
        'category': category,
        'employmentType': employmentType,
        if (jobType.isNotEmpty) 'jobType': jobType,
        if (roleType.isNotEmpty) 'type': roleType,
        if (expReqCtrl.text.trim().isNotEmpty)
          'experienceRequired': expReqCtrl.text.trim(),
      };
      final desc = await ctrl.generateJobDescription(q);
      if (!mounted) return;
      if (desc != null && desc.isNotEmpty) {
        setState(() => descCtrl.text = desc);
        _snack('Description generated ✓', color: AppColors.success);
      } else {
        _snack('Failed to generate description', color: AppColors.error);
      }
    } catch (e) {
      if (mounted) _snack('Failed to generate: $e', color: AppColors.error);
    } finally {
      if (mounted) setState(() => generating = false);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (skills.isEmpty) {
      _snack('Please add at least one skill', color: AppColors.error);
      return;
    }

    String? nz(TextEditingController c) =>
        c.text.trim().isEmpty ? null : c.text.trim();

    final payload = <String, dynamic>{
      'title': titleCtrl.text.trim(),
      'location': locCtrl.text.trim(),
      'skills': skills.toList(),
      'description': descCtrl.text.trim(),
      'compensation': int.tryParse(compCtrl.text.trim()),
      'workforceRequired': int.tryParse(workforceCtrl.text.trim()),
      'projectType': nz(projectTypeCtrl),
      'experienceLevel': nz(expLevelCtrl),
      'category': category,
      'employmentType': employmentType,
      'jobType': jobType.isEmpty ? null : jobType,
      'type': roleType.isEmpty ? null : roleType,
      'experienceRequired': nz(expReqCtrl),
      'targetRole': targetRole,
      'status': status,
    }..removeWhere((k, v) => v == null || (v is List && v.isEmpty));

    setState(() => saving = true);
    try {
      if (isEdit) {
        await ctrl.updateJob(widget.existing!['id'].toString(), payload);
      } else {
        await ctrl.createJob(payload);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() => saving = false);
        _snack('Failed to save: $e', color: AppColors.error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: AppColors.dark,
        toolbarHeight: 64,
        titleSpacing: 4,
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.work_outline_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEdit ? 'Edit job' : 'Post a job',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: AppColors.dark,
                  ),
                ),
                Text(
                  'Job seeker',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryDark,
                  ),
                ),
              ],
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(
            height: 1,
            thickness: 1,
            color: AppColors.primaryBorder,
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
          children: [
            TextFormField(
              controller: titleCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Job title *',
                hintText: 'Mason - Brickwork & Plastering',
              ),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Job title is required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: locCtrl,
              decoration: const InputDecoration(
                labelText: 'Location *',
                hintText: 'Andheri West, Mumbai',
              ),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Location is required' : null,
            ),
            const SizedBox(height: 12),

            // Skills
            PickerField(
              label: 'Skills *',
              icon: Icons.add_circle_outline,
              hint: 'Search and select skills',
              value: skills.isEmpty ? null : '${skills.length} selected',
              onTap: _pickSkills,
            ),
            const SizedBox(height: 8),
            if (skills.isNotEmpty)
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: skills
                    .map(
                      (s) => Chip(
                        label: Text(s, style: const TextStyle(fontSize: 11.5)),
                        deleteIcon: const Icon(Icons.close, size: 16),
                        onDeleted: () => setState(() => skills.remove(s)),
                        backgroundColor: AppColors.primarySoft,
                        side: BorderSide(color: AppColors.primaryBorder),
                        labelStyle: TextStyle(color: AppColors.primaryDark),
                      ),
                    )
                    .toList(),
              ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: TextFormField(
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
                  child: TextFormField(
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
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: projectTypeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Project type',
                      hintText: 'Residential',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: expLevelCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Experience level',
                      hintText: '3+ years',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: PickerField(
                    label: 'Category',
                    value: category,
                    onTap: () => _pickSingle(
                      title: 'Category',
                      options: categories,
                      current: category,
                      onPicked: (v) => category = v,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: PickerField(
                    label: 'Employment type',
                    value: employmentType,
                    onTap: () => _pickSingle(
                      title: 'Employment type',
                      options: employmentTypes,
                      current: employmentType,
                      onPicked: (v) => employmentType = v,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: PickerField(
                    label: 'Job type',
                    hint: 'Select',
                    value: jobType,
                    onTap: () => _pickSingle(
                      title: 'Job type',
                      options: jobTypeOptions,
                      current: jobType,
                      onPicked: (v) => jobType = v,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: PickerField(
                    label: 'Role type',
                    hint: 'Select',
                    value: roleType.isEmpty ? null : prettyLabel(roleType),
                    onTap: () => _pickSingle(
                      title: 'Role type',
                      options: roleTypes,
                      current: roleType,
                      labelOf: prettyLabel,
                      onPicked: (v) => roleType = v,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: expReqCtrl,
              decoration: const InputDecoration(
                labelText: 'Experience required',
                hintText: '3+ years',
              ),
            ),
            const SizedBox(height: 12),

            // Description
            TextFormField(
              controller: descCtrl,
              maxLines: 5,
              minLines: 4,
              decoration: const InputDecoration(
                labelText: 'Job description *',
                hintText: 'Responsibilities and requirements…',
                alignLabelWithHint: true,
              ),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Description is required' : null,
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                onPressed: generating ? null : _generateDescription,
                icon: generating
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.auto_awesome, size: 18),
                label: Text(generating ? 'Generating…' : 'AI Generate'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            PickerField(
              label: 'Status',
              value: prettyLabel(status),
              onTap: () => _pickSingle(
                title: 'Status',
                options: statuses,
                current: status,
                labelOf: prettyLabel,
                onPicked: (v) => status = v,
              ),
            ),
            const SizedBox(height: 12),
            PickerField(
              label: 'Posting for',
              value: _targetRoleLabel(targetRole),
              onTap: () => _pickSingle(
                title: 'Posting for',
                options: const ['job_seeker', 'subcontractor', 'both'],
                current: targetRole,
                labelOf: _targetRoleLabel,
                onPicked: (v) => targetRole = v,
              ),
            ),
            const SizedBox(height: 22),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: saving ? null : _submit,
                child: saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(isEdit ? 'Save changes' : 'Post job'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primaryBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.work_outline_rounded, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEdit ? 'Edit job' : 'Post a job',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: AppColors.dark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Job seeker',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryDark,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
