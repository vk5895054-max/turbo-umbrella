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

  // ───────────────────────── JOB SHEET ─────────────────────────
  void _openPostJobSheet(BuildContext context, HiringController ctrl, {Map<String, dynamic>? existing}) {
    final titleCtrl = TextEditingController(text: existing?['title']?.toString() ?? '');
    final locCtrl = TextEditingController(text: existing?['location']?.toString() ?? '');
    final salaryCtrl = TextEditingController(text: _formatSalary(existing?['salary']));
    final expCtrl = TextEditingController(text: _formatExperience(existing?['experience']));
    final descCtrl = TextEditingController(text: existing?['description']?.toString() ?? '');

    var category = existing == null ? 'Engineers' : _jobCategory(existing);
    var type = existing == null ? 'Full-time' : _jobType(existing);
    // A dropdown crashes if its value is not one of its items
    if (!_categories.contains(category)) category = _categories.first;
    if (!_jobTypes.contains(type)) type = _jobTypes.first;

    showPortalSheet(
      context,
      title: existing == null ? 'Post a job' : 'Edit job',
      subtitle: 'Publish a role and collect applications.',
      builder: (ctx) => StatefulBuilder(
        builder: (_, setSheetState) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Job title', hintText: 'Civil Engineer'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: locCtrl,
              decoration: const InputDecoration(labelText: 'Location', hintText: 'Mumbai, Maharashtra'),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: salaryCtrl,
                    decoration: const InputDecoration(labelText: 'Salary', hintText: '₹8–12 LPA'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: expCtrl,
                    decoration: const InputDecoration(labelText: 'Experience', hintText: '5–8 years'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: category,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: _categories.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                    onChanged: (v) => setSheetState(() => category = v ?? category),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: type,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Type'),
                    items: _jobTypes.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                    onChanged: (v) => setSheetState(() => type = v ?? type),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: descCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Job description',
                hintText: 'Responsibilities and requirements…',
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  if (titleCtrl.text.trim().isEmpty || locCtrl.text.trim().isEmpty) return;
                  final payload = {
                    'title': titleCtrl.text.trim(),
                    'location': locCtrl.text.trim(),
                    'salary': salaryCtrl.text.trim(),
                    'experience': expCtrl.text.trim(),
                    'category': category,
                    'type': type,
                    'description': descCtrl.text.trim(),
                  };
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
  void _openPostWorkSheet(BuildContext context, HiringController ctrl, {Map<String, dynamic>? existing}) {
    final titleCtrl = TextEditingController(text: existing?['title']?.toString() ?? '');
    final locCtrl = TextEditingController(text: existing?['location']?.toString() ?? '');
    final scopeCtrl = TextEditingController(text: existing?['scope']?.toString() ?? '');
    final budgetCtrl = TextEditingController(text: existing?['budget']?.toString() ?? '');
    final durCtrl = TextEditingController(text: existing?['duration']?.toString() ?? '');
    var trade = existing?['trade']?.toString() ?? 'Brickwork';
    if (!_trades.contains(trade)) trade = _trades.first;

    showPortalSheet(
      context,
      title: existing == null ? 'Post subcontract work' : 'Edit subcontract work',
      subtitle: 'Brickwork, plaster, paint, tile work and more.',
      builder: (ctx) => StatefulBuilder(
        builder: (_, setSheetState) => Column(
          children: [
            DropdownButtonFormField<String>(
              initialValue: trade,
              decoration: const InputDecoration(labelText: 'Trade'),
              items: _trades.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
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
                    decoration: const InputDecoration(labelText: 'Budget (₹)', hintText: '1850000'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: durCtrl,
                    decoration: const InputDecoration(labelText: 'Duration', hintText: '45 days'),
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
                    await ctrl.updateWorkPost(existing['id'].toString(), payload);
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
  void _openApplicantChat(BuildContext context, HiringController ctrl, Map<String, dynamic> thread) {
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
                return const Center(child: CircularProgressIndicator(color: AppColors.primary));
              }
              final msgs = ctrl.activeChatMessages;
              if (msgs.isEmpty) {
                return const Center(
                  child: Text('No messages yet — say hello.', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                );
              }
              return ListView.separated(
                itemCount: msgs.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final m = msgs[i];
                  final isMe = m['from'] == 'me';
                  return Align(
                    alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 260),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: isMe ? AppColors.primary : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: isMe ? null : Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            (m['text'] ?? '').toString(),
                            style: TextStyle(fontSize: 12.5, color: isMe ? Colors.white : AppColors.dark),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            (m['time'] ?? '').toString(),
                            style: TextStyle(fontSize: 9.5, color: isMe ? Colors.white70 : AppColors.textMuted),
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
                  decoration: const InputDecoration(hintText: 'Write a message…', isDense: true),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                style: IconButton.styleFrom(backgroundColor: AppColors.primary),
                icon: const Icon(Icons.send_rounded, color: Colors.white, size: 18),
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
                            const Text(
                              'Hiring',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                color: AppColors.dark,
                              ),
                            ),
                            Text(
                              '${ctrl.activeJobsCount} active jobs · ${ctrl.openWorkPostsCount} open work · ${tenderCtrl.tenders.length} tenders'
                              '${ctrl.pendingApplicationsCount > 0 ? ' · ${ctrl.pendingApplicationsCount} new application${ctrl.pendingApplicationsCount == 1 ? '' : 's'}' : ''}',
                              style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                            ),
                          ],
                        ),
                      ),
                      if (tab != 2)
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                          onPressed: () {
                            if (tab == 0) {
                              _openPostJobSheet(context, ctrl);
                            } else {
                              _showSubcontractCreateChoice(context, ctrl);
                            }
                          },
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: Text(tab == 0 ? 'Post job' : 'Post work'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SegmentedBar<int>(
                    value: tab,
                    onChanged: (v) {
                      ctrl.selectedTab.value = v;
                      if (v != 2) ctrl.refreshApplications();
                    },
                    options: [
                      (0, 'Jobs (${ctrl.jobs.length})'),
                      (1, 'Subcontract (${ctrl.workPosts.length + tenderCtrl.tenders.length})'),
                      (2, 'Chats (${threads.length + chatCtrl.conversations.length})'),
                    ],
                  ),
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

  void _showSubcontractCreateChoice(BuildContext context, HiringController ctrl) {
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
            title: const Text('Subcontract Trade Work', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text('Brickwork, plaster, paint, tile, steel fixing'),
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
            title: const Text('Formal Tender / Work Package', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text('Multi-trade tender with BOQ & bid award workflow'),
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
        final shortlisted = apps.where((a) => a['status'] == 'shortlisted').length;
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
                            const Icon(Icons.location_on_outlined, size: 13, color: AppColors.textMuted),
                            const SizedBox(width: 3),
                            Expanded(
                              child: Text(
                                location,
                                style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  StatusPill.tone(active ? 'active' : 'closed', active ? 'green' : 'gray'),
                  PopupMenuButton<String>(
                    onSelected: (v) {
                      if (v == 'edit') _openPostJobSheet(context, ctrl, existing: j);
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
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.success),
                  ),
                  Text('• $type', style: grey),
                  Text('• $experience', style: grey),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${apps.length} applied · $shortlisted shortlisted · $hired hired',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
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
                      getApplicants: () => ctrl.applicantsForJob(jid)
                          .map((a) => {
                                ...a,
                                'headline': a['currentCompany'] ?? '',
                              })
                          .toList(),
                      onStatusChange: (appId, st) => ctrl.updateJobApplicantStatus(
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
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.textMuted),
        ),
        const SizedBox(height: 8),
        if (ctrl.workPosts.isEmpty)
          const PortalEmptyState(
            icon: Icons.handyman_outlined,
            title: 'No subcontract work posted',
            subtitle: 'Post brickwork, plaster, paint or tile work to find contractors.',
          )
        else
          ...ctrl.workPosts.map((w) {
            final wid = w['id'].toString();
            final apps = ctrl.applicationsForWork(wid);
            final shortlisted = apps.where((a) => a['status'] == 'shortlisted').length;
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
                            StatusPill.tone((w['trade'] ?? '').toString(), 'primary'),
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
                              style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                            ),
                          ],
                        ),
                      ),
                      StatusPill.tone(active ? 'Active' : 'Closed', active ? 'green' : 'gray'),
                      PopupMenuButton<String>(
                        onSelected: (v) {
                          if (v == 'edit') _openPostWorkSheet(context, ctrl, existing: w);
                          if (v == 'delete') ctrl.deleteWorkPost(wid);
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'edit', child: Text('Edit Work Post')),
                          PopupMenuItem(value: 'delete', child: Text('Delete Work Post')),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    (w['scope'] ?? '').toString(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${AppFormatters.compactInr((w['budget'] as num?) ?? 0)} · ${w['duration']} · ${apps.length} applications · $shortlisted shortlisted',
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.dark),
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
                            AppFormatters.compactInr((w['budget'] as num?) ?? 0),
                            (w['duration'] ?? '').toString(),
                          ],
                          postedAt: (w['postedAt'] ?? '').toString(),
                          descriptionLabel: 'Scope of work',
                          description: (w['scope'] ?? '').toString(),
                          closed: w['active'] != true,
                          onToggleStatus: () => ctrl.toggleWorkPostStatus(wid),
                          getApplicants: () => ctrl.applicationsForWork(wid)
                              .map((a) => {
                                    ...a,
                                    'headline': a['company'] ?? '',
                                    'location': w['location'] ?? '',
                                    'appliedDate': a['appliedAt'] ?? '',
                                    'note': AppFormatters.compactInr((a['quote'] as num?) ?? 0),
                                  })
                              .toList(),
                          onStatusChange: (appId, st) => ctrl.updateWorkApplicationStatus(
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
        if (tenderCtrl.tenders.isNotEmpty) ...[
          const SizedBox(height: 8),
          const Text(
            'TENDERS / WORK PACKAGES',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.textMuted),
          ),
          const SizedBox(height: 8),
          ...tenderCtrl.tenders.map((t) {
            final id = (t['id'] ?? '').toString();
            return CompanyWorkCard(
              tender: t,
              onEdit: () => CreateEditTenderSheet.show(initialTender: t),
              onViewBids: () => Get.to(
                () => TenderApplicationsView(
                  tenderId: id,
                  tenderTitle: (t['title'] ?? 'Tender').toString(),
                  tenderStatus: (t['status'] ?? 'open').toString(),
                ),
              ),
              onCloseTender: () => tenderCtrl.closeTender(id),
              onCancelTender: () => tenderCtrl.cancelTender(id),
            );
          }),
        ],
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
            subtitle: 'Shortlist an applicant or start a subcontractor conversation.',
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
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.textMuted),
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
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12),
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
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                                ),
                              ),
                              StatusPill.tone(st, st == 'hired' ? 'green' : 'amber'),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            t['headline'].toString(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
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
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.textMuted),
          ),
          const SizedBox(height: 8),
          ...chatCtrl.conversations.map((c) {
            final cid = (c['id'] ?? '').toString();
            final name = (c['name'] ?? 'Subcontractor').toString();
            final unread = (c['unreadCount'] as num?)?.toInt() ?? 0;
            return InkWell(
              onTap: () => Get.to(() => CompanyChatDetailView(conversationId: cid, title: name)),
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
                        style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800, fontSize: 12),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                          Text(
                            (c['lastMessage'] ?? '').toString(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    if (unread > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(12)),
                        child: Text(
                          '$unread',
                          style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800),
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
    (j['type'] ?? j['employmentType'] ?? j['projectType'] ?? 'Full-time').toString();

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