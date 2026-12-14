import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/app_logger.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/portal_widgets.dart';
import 'hiring_controller.dart';
import 'widgets/company_applicant_review_sheet.dart';

class ApplicantManagementView extends StatefulWidget {
  final String title;
  final String? badge;
  final List<String> meta;
  final String postedAt;
  final String descriptionLabel;
  final String description;
  final bool closed;
  final VoidCallback onToggleStatus;
  final List<Map<String, dynamic>> Function() getApplicants;
  final Future<void> Function(String applicantId, String nextStatus)
  onStatusChange;
  final String chatKeyPrefix;
  final String chatSeed;

  const ApplicantManagementView({
    super.key,
    required this.title,
    this.badge,
    required this.meta,
    required this.postedAt,
    required this.descriptionLabel,
    required this.description,
    required this.closed,
    required this.onToggleStatus,
    required this.getApplicants,
    required this.onStatusChange,
    required this.chatKeyPrefix,
    required this.chatSeed,
  });

  @override
  State<ApplicantManagementView> createState() =>
      _ApplicantManagementViewState();
}

class _ApplicantManagementViewState extends State<ApplicantManagementView> {
  static const _tag = 'APPLICANTS';

  String _filter = 'all';
  bool _descExpanded = false;
  late bool _isClosed;
  final _hiringCtrl = Get.find<HiringController>();

  @override
  void initState() {
    super.initState();
    _isClosed = widget.closed;
    AppLog.d(
      _tag,
      'opened title="${widget.title}" chatKeyPrefix=${widget.chatKeyPrefix} closed=$_isClosed applicants=${widget.getApplicants().length}',
    );
  }

  static const _stages = [
    ('applied', 'Applied', 'blue'),
    ('shortlisted', 'Shortlisted', 'amber'),
    ('hired', 'Hired', 'green'),
    ('rejected', 'Rejected', 'red'),
  ];

  /// Wraps the status-change API call with logging.
  Future<void> _changeStatus(String applicantId, String nextStatus) async {
    AppLog.d(_tag, 'status change → id=$applicantId next=$nextStatus');
    try {
      await widget.onStatusChange(applicantId, nextStatus);
      AppLog.d(_tag, 'status change OK id=$applicantId next=$nextStatus');
    } catch (e, st) {
      AppLog.e(
        _tag,
        'status change FAILED id=$applicantId next=$nextStatus: $e\n$st',
      );
      rethrow; // keeps existing behaviour
    }
  }

  void _openApplicantProfile(Map<String, dynamic> app) {
    AppLog.d(_tag, 'open profile id=${app['id']} status=${app['status']}');
    final name = (app['name'] ?? '').toString();
    final headline = (app['headline'] ?? '').toString();
    final status = (app['status'] ?? 'applied').toString();
    final tone = _stages
        .firstWhere((s) => s.$1 == status, orElse: () => _stages.first)
        .$3;

    showPortalSheet(
      context,
      title: name,
      subtitle: headline,
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.primary,
                child: Text(
                  AppFormatters.initials(name),
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      headline,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              StatusPill.tone(status, tone),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                _dlRow(
                  'Experience',
                  (_experienceLabel(app['experienceYears'])).toString(),
                ),
                const Divider(height: 1),
                _dlRow('Location', (app['location'] ?? '').toString()),
                const Divider(height: 1),
                _dlRow('Applied', (timeAgoIST(app['appliedDate'])).toString()),
                if ((app['note'] ?? '').toString().isNotEmpty) ...[
                  const Divider(height: 1),
                  _dlRow('Quote', (app['note'] ?? '').toString()),
                ],
                const Divider(height: 1),
                _dlRow('Phone', (app['phone'] ?? '').toString()),
                const Divider(height: 1),
                _dlRow('Email', (orNA(app['email'])).toString()),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (status == 'applied') ...[
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () async {
                  Navigator.pop(ctx);
                  await _changeStatus(app['id'].toString(), 'shortlisted');
                },
                icon: const Icon(Icons.check_rounded, size: 18),
                label: const Text('Shortlist applicant'),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () async {
                  Navigator.pop(ctx);
                  await _changeStatus(app['id'].toString(), 'rejected');
                },
                icon: const Icon(Icons.close_rounded, size: 18),
                label: const Text('Reject'),
              ),
            ),
          ] else if (status == 'shortlisted') ...[
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.dark,
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  _openChatModal(app);
                },
                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                label: Text('Chat with ${name.split(' ').first}'),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                    ),
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await _changeStatus(app['id'].toString(), 'hired');
                    },
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: const Text('Hire'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await _changeStatus(app['id'].toString(), 'rejected');
                    },
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: const Text('Reject'),
                  ),
                ),
              ],
            ),
          ] else if (status == 'hired') ...[
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.dark,
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  _openChatModal(app);
                },
                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                label: Text('Chat with ${name.split(' ').first}'),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () async {
                  Navigator.pop(ctx);
                  await _changeStatus(app['id'].toString(), 'shortlisted');
                },
                icon: const Icon(Icons.undo_rounded, size: 18),
                label: const Text('Move back to shortlist'),
              ),
            ),
          ] else ...[
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () async {
                  Navigator.pop(ctx);
                  await _changeStatus(app['id'].toString(), 'shortlisted');
                },
                icon: const Icon(Icons.undo_rounded, size: 18),
                label: const Text('Move back to shortlist'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _openChatModal(Map<String, dynamic> app) {
    final chatKey = '${widget.chatKeyPrefix}:${app['id']}';
    AppLog.d(_tag, 'open chat chatKey=$chatKey');
    final msgCtrl = TextEditingController();
    _hiringCtrl.loadApplicantChat(chatKey, seed: widget.chatSeed);

    showPortalSheet(
      context,
      title: (app['name'] ?? '').toString(),
      subtitle: '${app['headline']} · ${app['status']}',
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
              if (_hiringCtrl.chatLoading.value) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                );
              }
              final msgs = _hiringCtrl.activeChatMessages;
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
                  final text = msgCtrl.text.trim();
                  if (text.isEmpty) return;
                  AppLog.d(
                    _tag,
                    'send chat msg chatKey=$chatKey len=${text.length}',
                  );
                  msgCtrl.clear();
                  _hiringCtrl.sendApplicantMessage(chatKey, text);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openReviewSheet(Map<String, dynamic> app) {
    AppLog.d(_tag, 'open review sheet id=${app['id']}');
    final appData = _toReviewApp(app);
    CompanyApplicantReviewSheet.show(
      context,
      app: appData,
      onUpdateStatus: _handleStatusUpdate,
    );
  }

  Map<String, dynamic> _toReviewApp(Map<String, dynamic> a) {
    // The API returns the job details nested or flat
    final job = a['job'] is Map
        ? a['job']
        : {'title': a['jobTitle'] ?? a['title'] ?? 'Site Job'};
    final user = a['user'] is Map
        ? a['user']
        : {
            'id': a['userId'],
            'name': a['name'],
            'fullName': a['name'],
            'phone': a['phone'],
            'resumeUrl': a['resumeUrl'],
            'documents': a['documents'],
          };

    final result = <String, dynamic>{
      ...a,
      'userId': user['id']?.toString() ?? a['userId']?.toString(),
      'user': {...user, 'fullName': user['name'] ?? user['fullName']},
      'job': job,
      'experienceYears': a['experienceYears'] ?? a['experience'],
      'resumeUrl': user['resumeUrl'] ?? a['resumeUrl'],
      'status': a['status'] ?? 'applied',
    };

    if (result['userId'] == null) {
      AppLog.e(
        _tag,
        '_toReviewApp: applicant id=${a['id']} has no userId (docs fetch will be skipped)',
      );
    }
    AppLog.d(
      _tag,
      '_toReviewApp id=${a['id']} nested(user=${a['user'] is Map}, job=${a['job'] is Map}) keys=${a.keys.toList()}',
    );
    return result;
  }

  void _handleStatusUpdate(
    String appId,
    String status, {
    String? remarks,
    Map<String, dynamic>? app,
  }) {
    AppLog.d(
      _tag,
      'handleStatusUpdate appId=$appId status=$status remarksLen=${remarks?.length ?? 0}',
    );

    // Update local state
    setState(() {
      final apps = widget.getApplicants();
      final i = apps.indexWhere(
        (a) => (a['id'] ?? a['_id'])?.toString() == appId,
      );
      if (i != -1) {
        apps[i]['status'] = status == 'hired' ? 'hired' : status;
        if (remarks != null && remarks.isNotEmpty) {
          apps[i]['reviewRemarks'] = remarks;
        }
      } else {
        AppLog.e(
          _tag,
          'handleStatusUpdate: appId=$appId not found in local list',
        );
      }
    });

    // Call the actual status change API
    _changeStatus(appId, status);

    final label = status == 'hired' ? 'hired' : status;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Applicant $label'),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _dlRow(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      child: Row(
        children: [
          Text(
            k,
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              v,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.dark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (widget.badge != null) ...[
                  StatusPill.tone(widget.badge!, 'primary'),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: Text(
                    widget.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              widget.meta.join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: TextButton.icon(
              onPressed: () {
                AppLog.d(
                  _tag,
                  'toggle job status: closed $_isClosed → ${!_isClosed}',
                );
                setState(() => _isClosed = !_isClosed);
                widget.onToggleStatus();
              },
              icon: Icon(
                _isClosed
                    ? Icons.lock_open_rounded
                    : Icons.lock_outline_rounded,
                size: 16,
              ),
              label: Text(_isClosed ? 'Reopen' : 'Close'),
            ),
          ),
        ],
      ),
      body: Obx(() {
        final all = widget.getApplicants();
        final filtered = _filter == 'all'
            ? all
            : all.where((a) => (a['status'] ?? 'applied') == _filter).toList();

        return ListView(
          padding: const EdgeInsets.all(14),
          children: [
            SectionCard(
              title: widget.descriptionLabel,
              hint: 'Posted ${widget.postedAt}',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.description,
                    maxLines: _descExpanded ? null : 3,
                    overflow: _descExpanded ? null : TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      height: 1.45,
                    ),
                  ),
                  if (widget.description.length > 110) ...[
                    const SizedBox(height: 6),
                    GestureDetector(
                      onTap: () =>
                          setState(() => _descExpanded = !_descExpanded),
                      child: Text(
                        _descExpanded ? 'Show less' : 'Read more',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          decoration: TextDecoration.underline,
                          color: AppColors.dark,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Row(
              children: _stages.map((st) {
                final count = all.where((a) => a['status'] == st.$1).length;
                final selected = _filter == st.$1;
                final (bg, fg) = switch (st.$3) {
                  'green' => (AppColors.successSoft, AppColors.success),
                  'amber' => (AppColors.warningSoft, AppColors.warning),
                  'red' => (AppColors.errorSoft, AppColors.error),
                  _ => (AppColors.infoSoft, AppColors.info),
                };
                return Expanded(
                  child: GestureDetector(
                    onTap: () {
                      AppLog.d(_tag, 'filter ${selected ? 'cleared' : st.$1}');
                      setState(() => _filter = selected ? 'all' : st.$1);
                    },
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 4,
                      ),
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(12),
                        border: selected
                            ? Border.all(color: AppColors.dark, width: 1.5)
                            : null,
                      ),
                      child: Column(
                        children: [
                          Text(
                            '$count',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: fg,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            st.$2.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w700,
                              color: fg,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'APPLICATIONS · ${filtered.length}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textMuted,
                  ),
                ),
                if (_filter != 'all')
                  GestureDetector(
                    onTap: () {
                      AppLog.d(_tag, 'filter cleared');
                      setState(() => _filter = 'all');
                    },
                    child: const Text(
                      'Clear filter',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (filtered.isEmpty)
              const PortalEmptyState(
                icon: Icons.people_outline_rounded,
                title: 'No applicants in this stage',
                subtitle: 'Select another stage or wait for new applications.',
              )
            else
              ...filtered.map((a) {
                final st = (a['status'] ?? 'applied').toString();
                final tone = _stages
                    .firstWhere((s) => s.$1 == st, orElse: () => _stages.first)
                    .$3;
                final isWorkApp = widget.chatKeyPrefix.startsWith('work:');
                return InkWell(
                  onTap: () => isWorkApp
                      ? _openReviewSheet(a)
                      : _openApplicantProfile(a),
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
                          radius: 18,
                          backgroundColor: const Color(0xFFF3F4F6),
                          child: Text(
                            AppFormatters.initials(
                              (a['name'] ?? '').toString(),
                            ),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppColors.dark,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                (a['name'] ?? '').toString(),
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.dark,
                                ),
                              ),
                              Text(
                                (int.tryParse('${a['experienceYears']}') ??
                                            0) ==
                                        0
                                    ? 'Fresher'
                                    : '${a['experienceYears']} ${a['experienceYears'].toString() == '1' ? 'year' : 'years'} experience',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              Text(
                                'Applied ${timeAgoIST(a['appliedDate'])}'
                                '${(a['note'] ?? '').toString().isNotEmpty ? ' · ${a['note']}' : ''}',
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        StatusPill.tone(st, tone),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: AppColors.textMuted,
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        );
      }),
    );
  }
}

String timeAgoIST(dynamic value) {
  if (value == null) return '';
  var parsed = DateTime.tryParse(value.toString());
  if (parsed == null) return value.toString();

  // If the backend sends a date without "Z" or an offset, treat it as UTC
  if (!parsed.isUtc) {
    parsed = DateTime.utc(
      parsed.year,
      parsed.month,
      parsed.day,
      parsed.hour,
      parsed.minute,
      parsed.second,
    );
  }

  const ist = Duration(hours: 5, minutes: 30);
  final date = parsed.add(ist);
  final now = DateTime.now().toUtc().add(ist);

  final diff = now.difference(date);
  if (diff.isNegative || diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';

  // Compare calendar days in IST so "yesterday" is always 1 day ago
  final days = DateTime.utc(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime.utc(date.year, date.month, date.day)).inDays;

  if (days == 0) {
    final h = diff.inHours;
    return '$h ${h == 1 ? 'hour' : 'hours'} ago';
  }
  if (days < 30) return '$days ${days == 1 ? 'day' : 'days'} ago';
  if (days < 365) {
    final m = days ~/ 30;
    return '$m ${m == 1 ? 'month' : 'months'} ago';
  }
  final y = days ~/ 365;
  return '$y ${y == 1 ? 'year' : 'years'} ago';
}

String _experienceLabel(dynamic value) {
  final years = int.tryParse('$value') ?? 0;
  if (years == 0) return 'Fresher';
  return '$years ${years == 1 ? 'year' : 'years'} experience';
}

String orNA(dynamic value) {
  final text = (value ?? '').toString().trim();
  return text.isEmpty ? 'N/A' : text;
}