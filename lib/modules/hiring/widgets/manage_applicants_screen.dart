import 'package:companyconstructionandsitemanagement/core/constants/app_colors.dart';
import 'package:flutter/material.dart';


import '../../../core/theme/app_theme.dart';

import 'package:companyconstructionandsitemanagement/features/delete_reason_dialog.dart';

import 'package:companyconstructionandsitemanagement/features/company_repository.dart';

import 'package:companyconstructionandsitemanagement/modules/hiring/widgets/company_applicant_review_sheet.dart';
// import 'widgets/company_applicant_review_sheet.dart';

/// Opens from JobCard -> "Manage Applicants".
/// Lists every applicant of one job (e.g. Senior Civil Engineer), with search
/// and status filters. Tapping an applicant opens [CompanyApplicantReviewSheet]
/// (documents, remarks, Reject / Shortlist / Accept all live there).
///
/// Place at: lib/screens/company/manage_applicants_screen.dart
class ManageApplicantsScreen extends StatefulWidget {
  final String jobId;
  final String jobTitle;
  final String? location;

  /// Optional: pass real applications (API shape with `applicant` or `user`).
  /// When null, built-in dummy applicants for Senior Civil Engineer are shown.
  final List<Map<String, dynamic>>? applications;

  /// Optional: called after the sheet changes a status, so the parent can
  /// call the API (same signature as CompanyApplicantReviewSheet.onUpdateStatus).
  final void Function(
    String appId,
    String status, {
    String? remarks,
    Map<String, dynamic>? app,
  })? onUpdateStatus;

  /// When true (Subcontractor role), enables one-by-one and select-all
  /// candidate removal with notification to the job seeker.
  final bool isSubcontractor;

  /// Called after candidates are removed so the parent refreshes counts.
  final VoidCallback? onApplicationsChanged;

  const ManageApplicantsScreen({
    super.key,
    required this.jobId,
    required this.jobTitle,
    this.location,
    this.applications,
    this.onUpdateStatus,
    this.isSubcontractor = false,
    this.onApplicationsChanged,
  });

  @override
  State<ManageApplicantsScreen> createState() => _ManageApplicantsScreenState();
}

class _ManageApplicantsScreenState extends State<ManageApplicantsScreen> {
  static const _dark = AppColors.dark;
  static const _grey = AppColors.textSecondary;
  static const _border = AppColors.border;
  static const _bg = AppColors.background;

  final _searchCtrl = TextEditingController();
  final _repo = CompanyRepository();
  final Set<String> _selectedIds = {};
  String _query = '';
  String? _filter; // applied | shortlisted | hired | rejected | null (all)
  bool _isRemoving = false;
  late List<Map<String, dynamic>> _apps;

  String _appId(Map<String, dynamic> a) => (a['id'] ?? a['_id'] ?? '').toString();

  @override
  void initState() {
    super.initState();
    if (widget.applications == null) {
      _apps = _dummyApplications();
    } else {
      // real data: keep only this job's applications
      _apps = widget.applications!
          .where((a) {
            final job = a['job'];
            final jid = a['jobId'] ?? (job is Map ? (job['id'] ?? job['_id']) : null);
            return jid == null || jid.toString() == widget.jobId;
          })
          .map((a) => Map<String, dynamic>.from(a))
          .toList();
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  // ───────────────────────── data helpers ─────────────────────────

  Map<String, dynamic> _person(Map<String, dynamic> a) {
    final p = a['applicant'] ?? a['user'] ?? a['worker'];
    return p is Map ? Map<String, dynamic>.from(p) : <String, dynamic>{};
  }

  String _name(Map<String, dynamic> a) {
    final p = _person(a);
    return (p['name'] ?? p['fullName'] ?? 'Worker Candidate').toString();
  }

  String _company(Map<String, dynamic> a) {
    final p = _person(a);
    return (p['currentCompany'] ?? p['company'] ?? '').toString();
  }

  String _locationText(Map<String, dynamic> a) {
    final loc = _person(a)['location'];
    if (loc is Map) {
      return [loc['city'], loc['state']]
          .where((e) => e != null && e.toString().isNotEmpty)
          .join(', ');
    }
    return loc?.toString() ?? '';
  }

  /// Bucket used by the filter boxes and badges.
  String _bucket(Map<String, dynamic> a) {
    switch ((a['status'] ?? 'applied').toString().toLowerCase()) {
      case 'shortlisted':
        return 'shortlisted';
      case 'hired':
      case 'accepted':
        return 'hired';
      case 'rejected':
        return 'rejected';
      default:
        return 'applied'; // applied / pending
    }
  }

  int _count(String bucket) => _apps.where((a) => _bucket(a) == bucket).length;

  List<Map<String, dynamic>> get _visible {
    final q = _query.trim().toLowerCase();
    return _apps.where((a) {
      if (_filter != null && _bucket(a) != _filter) return false;
      if (q.isEmpty) return true;
      return _name(a).toLowerCase().contains(q) ||
          _company(a).toLowerCase().contains(q) ||
          _locationText(a).toLowerCase().contains(q) ||
          (_person(a)['email'] ?? '').toString().toLowerCase().contains(q);
    }).toList();
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts[1][0]).toUpperCase();
  }

  String _appliedAgo(dynamic iso) {
    final d = DateTime.tryParse(iso?.toString() ?? '');
    if (d == null) return 'Applied recently';
    final days = DateTime.now().difference(d.toLocal()).inDays;
    if (days <= 0) return 'Applied today';
    if (days == 1) return 'Applied 1 day ago';
    if (days < 30) return 'Applied $days days ago';
    final m = days ~/ 30;
    return 'Applied $m ${m == 1 ? 'month' : 'months'} ago';
  }

  // ───────────────────────── review sheet bridge ─────────────────────────

  /// CompanyApplicantReviewSheet reads `user`, `job`, `experienceYears`,
  /// `resumeUrl`, `status` (pending / shortlisted / accepted / rejected).
  /// This adapts our applicant object to that shape.
  Map<String, dynamic> _toReviewApp(Map<String, dynamic> a) {
    final p = _person(a);
    final bucket = _bucket(a);
    final sheetStatus = bucket == 'applied'
        ? 'pending'
        : (bucket == 'hired' ? 'accepted' : bucket);

    return {
      ...a,
      'userId': p['id'],
      'user': {...p, 'fullName': p['name'] ?? p['fullName']},
      'job': a['job'] is Map ? a['job'] : {'title': widget.jobTitle},
      'experienceYears': p['experienceYears'] ?? a['experienceYears'],
      'resumeUrl': p['resumeUrl'] ?? a['resumeUrl'],
      'status': sheetStatus,
    };
  }

  void _openReview(Map<String, dynamic> a) {
    CompanyApplicantReviewSheet.show(
      context,
      app: _toReviewApp(a),
      onUpdateStatus: _handleStatus,
    );
  }

  void _handleStatus(
    String appId,
    String status, {
    String? remarks,
    Map<String, dynamic>? app,
  }) {
    setState(() {
      final i = _apps.indexWhere((a) => (a['id'] ?? a['_id'])?.toString() == appId);
      if (i != -1) {
        _apps[i]['status'] = status == 'accepted' ? 'hired' : status;
        if (remarks != null && remarks.isNotEmpty) {
          _apps[i]['reviewRemarks'] = remarks;
        }
      }
    });

    widget.onUpdateStatus?.call(appId, status, remarks: remarks, app: app);

    final label = status == 'accepted' ? 'hired' : status;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Application $label'),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _removeCandidates(
    List<String> ids, {
    required String title,
    required String message,
    required String confirmLabel,
  }) async {
    final cleanIds = ids.where((id) => id.trim().isNotEmpty).toSet().toList();
    if (cleanIds.isEmpty || _isRemoving) return;

    final res = await DeleteReasonDialog.showAndRun<Map<String, dynamic>>(
      context,
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      reasonHint: 'Optional reason (e.g. Position closed, trade changed)',
      deletingLabel: cleanIds.length == 1
          ? 'Removing candidate & sending notification...'
          : 'Removing ${cleanIds.length} candidates & sending notifications...',
      onConfirm: (reason) async {
        if (mounted) setState(() => _isRemoving = true);
        try {
          if (cleanIds.length == 1) {
            return await _repo.removeApplication(cleanIds.first, reason: reason);
          } else {
            return await _repo.bulkRemoveApplications(cleanIds, reason: reason);
          }
        } catch (_) {
          if (mounted) setState(() => _isRemoving = false);
          rethrow;
        }
      },
    );

    if (res == null || !mounted) return;
    setState(() {
      _apps.removeWhere((a) => cleanIds.contains(_appId(a)));
      _selectedIds.removeAll(cleanIds);
      _isRemoving = false;
    });
    widget.onApplicationsChanged?.call();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          cleanIds.length == 1
              ? 'Candidate removed and notified.'
              : '${cleanIds.length} candidates removed and notified.',
        ),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _toggleSelectAll(List<Map<String, dynamic>> visibleList) {
    final visibleIds = visibleList.map(_appId).where((id) => id.isNotEmpty).toList();
    if (visibleIds.isEmpty) return;
    final allSelected = visibleIds.every(_selectedIds.contains);
    setState(() {
      if (allSelected) {
        _selectedIds.removeAll(visibleIds);
      } else {
        _selectedIds.addAll(visibleIds);
      }
    });
  }

  // ───────────────────────── UI ─────────────────────────

  @override
  Widget build(BuildContext context) {
    final list = _visible;

    return Theme(
      data: AppTheme.companyTheme,
      child: Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          backgroundColor: AppColors.card,
          foregroundColor: _dark,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19, color: _dark),
            onPressed: () => Navigator.maybePop(context),
          ),
          title: const Text(
            'Manage Applicants',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: _dark),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(height: 1, color: _border),
          ),
        ),
        body: Column(
          children: [
            // Job header + search
            Container(
              width: double.infinity,
              color: AppColors.card,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.jobTitle,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: _dark,
                    ),
                  ),
                  if (widget.location != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      widget.location!,
                      style: const TextStyle(fontSize: 13, color: _grey),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _query = v),
                    style: const TextStyle(fontSize: 14, color: _dark),
                    decoration: InputDecoration(
                      hintText: 'Search applicants...',
                      hintStyle: const TextStyle(fontSize: 14, color: AppColors.textMuted),
                      prefixIcon: const Icon(Icons.search_rounded, size: 20, color: _grey),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _query = '');
                              },
                            ),
                      filled: true,
                      fillColor: AppColors.card,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: _border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: _border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.companyPrimary, width: 1.5),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: _border),

            // Status filter boxes
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _filterBox('applied', 'Applied', AppColors.primary),
                      const SizedBox(width: 8),
                      _filterBox('shortlisted', 'Shortlisted', AppColors.companyPrimaryDark),
                      const SizedBox(width: 8),
                      _filterBox('hired', 'Hired', AppColors.success),
                      const SizedBox(width: 8),
                      _filterBox('rejected', 'Rejected', AppColors.error),
                    ],
                  ),
                  if (_filter != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: GestureDetector(
                        onTap: () => setState(() => _filter = null),
                        child: const Text(
                          'Clear filter',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.companyPrimaryDark,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            if (widget.isSubcontractor && list.isNotEmpty) ...[
              Builder(
                builder: (_) {
                  final visibleIds =
                      list.map(_appId).where((id) => id.isNotEmpty).toList();
                  final allSelected =
                      visibleIds.isNotEmpty &&
                      visibleIds.every(_selectedIds.contains);
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 12, 2),
                    child: Row(
                      children: [
                        InkWell(
                          onTap: _isRemoving ? null : () => _toggleSelectAll(list),
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 4,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: Checkbox(
                                    value: allSelected,
                                    onChanged: _isRemoving
                                        ? null
                                        : (_) => _toggleSelectAll(list),
                                    activeColor: AppColors.companyPrimary,
                                    materialTapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  allSelected
                                      ? 'Deselect All (${visibleIds.length})'
                                      : 'Select All (${visibleIds.length})',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: _dark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (_selectedIds.isNotEmpty)
                          ElevatedButton.icon(
                            onPressed: _isRemoving
                                ? null
                                : () => _removeCandidates(
                                      _selectedIds.toList(),
                                      title:
                                          'Remove ${_selectedIds.length} Candidate(s)?',
                                      message:
                                          'Selected applicants will be removed from this job and notified that their application is closed.',
                                      confirmLabel:
                                          'Remove (${_selectedIds.length})',
                                    ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFDC2626),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            icon: _isRemoving
                                ? const SizedBox(
                                    width: 13,
                                    height: 13,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.delete_outline_rounded, size: 15),
                            label: Text(
                              'Remove (${_selectedIds.length})',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ],

            // Applicant list
            Expanded(
              child: list.isEmpty
                  ? _emptyState()
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                      itemCount: list.length,
                      itemBuilder: (_, i) => _applicantCard(list[i]),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterBox(String key, String label, Color color) {
    final selected = _filter == key;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _filter = selected ? null : key),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: 0.08) : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? color : _border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            children: [
              Text(
                '${_count(key)}',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label, style: const TextStyle(fontSize: 11.5, color: _grey)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyState() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off_rounded, size: 44, color: Color(0xFF9CA3AF)),
            SizedBox(height: 10),
            Text(
              'No applicants found',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _dark),
            ),
            SizedBox(height: 2),
            Text(
              'Try a different search or clear the filter',
              style: TextStyle(fontSize: 13, color: _grey),
            ),
          ],
        ),
      ),
    );
  }

  ({String label, Color bg, Color fg}) _badge(String bucket) {
    switch (bucket) {
      case 'shortlisted':
        return (label: 'Shortlisted', bg: AppColors.companyTagBackground, fg: AppColors.companyTagText);
      case 'hired':
        return (label: 'Hired', bg: const Color(0xFFDCFCE7), fg: AppColors.success);
      case 'rejected':
        return (label: 'Rejected', bg: const Color(0xFFFEE2E2), fg: AppColors.error);
      default:
        return (label: 'Applied', bg: AppColors.peachBackground, fg: AppColors.peachText);
    }
  }

  Widget _infoRow(IconData icon, String text) {
    if (text.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 5),
      child: Row(
        children: [
          Icon(icon, size: 15, color: _grey),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12.5, color: _dark),
            ),
          ),
        ],
      ),
    );
  }

  Widget _applicantCard(Map<String, dynamic> a) {
    final id = _appId(a);
    final isSelected = _selectedIds.contains(id);
    final p = _person(a);
    final name = _name(a);
    final badge = _badge(_bucket(a));
    final exp = p['experienceYears'] ?? a['experienceYears'];

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected ? AppColors.companyPrimary : _border,
          width: isSelected ? 1.5 : 1,
        ),
        boxShadow: const [
          BoxShadow(color: Color(0x0D000000), blurRadius: 4, offset: Offset(0, 1)),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _openReview(a),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.isSubcontractor && id.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 10, right: 8),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: Checkbox(
                            value: isSelected,
                            onChanged: _isRemoving
                                ? null
                                : (val) {
                                    setState(() {
                                      if (val == true) {
                                        _selectedIds.add(id);
                                      } else {
                                        _selectedIds.remove(id);
                                      }
                                    });
                                  },
                            activeColor: AppColors.companyPrimary,
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                      ),
                    ],
                    Container(
                      width: 42,
                      height: 42,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [AppColors.companyPrimary, AppColors.companyPrimaryDark],
                        ),
                      ),
                      child: Text(
                        _initials(name),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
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
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: _dark,
                            ),
                          ),
                          if (_company(a).isNotEmpty)
                            Text(
                              _company(a),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12.5, color: _grey),
                            ),
                          Text(
                            _appliedAgo(a['appliedAt']),
                            style: const TextStyle(fontSize: 11, color: Color(0xFF9CA3AF)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(
                        color: badge.bg,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        badge.label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: badge.fg,
                        ),
                      ),
                    ),
                    if (widget.isSubcontractor && id.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Tooltip(
                        message: 'Remove Candidate',
                        child: InkWell(
                          onTap: _isRemoving
                              ? null
                              : () => _removeCandidates(
                                    [id],
                                    title: 'Remove $name?',
                                    message:
                                        'This candidate will be removed from "${widget.jobTitle}" and notified that their application was closed.',
                                    confirmLabel: 'Remove',
                                  ),
                          borderRadius: BorderRadius.circular(6),
                          child: Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEE2E2),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Icon(
                              Icons.delete_outline_rounded,
                              size: 16,
                              color: Color(0xFFDC2626),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                _infoRow(Icons.mail_outline_rounded, (p['email'] ?? '').toString()),
                _infoRow(Icons.phone_outlined, (p['phone'] ?? '').toString()),
                _infoRow(Icons.location_on_outlined, _locationText(a)),
                _infoRow(
                  Icons.work_outline_rounded,
                  exp == null ? '' : '$exp years experience',
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 36,
                  child: OutlinedButton.icon(
                    onPressed: () => _openReview(a),
                    icon: const Icon(Icons.description_outlined, size: 16, color: AppColors.companyTagText),
                    label: const Text('Review Applicant'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _dark,
                      backgroundColor: AppColors.companyPrimaryLight,
                      side: const BorderSide(color: AppColors.companyBorder),
                      textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ───────────────────────── dummy data ─────────────────────────

  String _daysAgo(int d) =>
      DateTime.now().subtract(Duration(days: d)).toUtc().toIso8601String();

  List<Map<String, dynamic>> _dummyApplications() {
    const job = {
      'id': 'j-5c1e9a20-4d3b-4f6a-8b7c-1d2e3f4a5b6c',
      'title': 'Senior Civil Engineer',
    };

    Map<String, dynamic> app({
      required String id,
      required String status,
      required int days,
      required String userId,
      required String name,
      required String company,
      required String email,
      required String phone,
      required String city,
      required String state,
      required int exp,
      required String resume,
    }) {
      return {
        'id': id,
        'status': status,
        'appliedAt': _daysAgo(days),
        'job': job,
        'applicant': {
          'id': userId,
          'name': name,
          'avatarUrl': null,
          'currentCompany': company,
          'email': email,
          'phone': phone,
          'location': {'city': city, 'state': state},
          'experienceYears': exp,
          'resumeUrl': resume,
        },
      };
    }

    return [
      app(
        id: 'a3f1c2d4-7b8e-4c9a-b1d2-5e6f7a8b9c0d',
        status: 'applied',
        days: 2,
        userId: 'u-8d2e4f10-3a5b-4c7d-9e1f-2b3c4d5e6f7a',
        name: 'Rajesh Kumar',
        company: 'Shapoorji Pallonji',
        email: 'rajesh.kumar@email.com',
        phone: '+91 98765 43210',
        city: 'Mumbai',
        state: 'Maharashtra',
        exp: 7,
        resume: 'https://files.example.com/resumes/rajesh-kumar.pdf',
      ),
      app(
        id: 'b7c2d3e5-8f9a-4d1b-a2c3-6f7a8b9c0d1e',
        status: 'applied',
        days: 5,
        userId: 'u-9e3f5a21-4b6c-4d8e-8f2a-3c4d5e6f7a8b',
        name: 'Sneha Reddy',
        company: 'GMR Group',
        email: 'sneha.reddy@email.com',
        phone: '+91 98765 43213',
        city: 'Pune',
        state: 'Maharashtra',
        exp: 5,
        resume: 'https://files.example.com/resumes/sneha-reddy.pdf',
      ),
      app(
        id: 'c8d3e4f6-9a0b-4e2c-b3d4-7a8b9c0d1e2f',
        status: 'shortlisted',
        days: 3,
        userId: 'u-af4a6b32-5c7d-4e9f-9a3b-4d5e6f7a8b9c',
        name: 'Amit Deshmukh',
        company: 'Tata Projects',
        email: 'amit.deshmukh@email.com',
        phone: '+91 98220 45678',
        city: 'Pune',
        state: 'Maharashtra',
        exp: 8,
        resume: 'https://files.example.com/resumes/amit-deshmukh.pdf',
      ),
      app(
        id: 'd9e4f5a7-0b1c-4f3d-84e5-8b9c0d1e2f3a',
        status: 'shortlisted',
        days: 4,
        userId: 'u-b05b7c43-6d8e-4fa0-8b4c-5e6f7a8b9c0d',
        name: 'Priya Nair',
        company: 'L&T Construction',
        email: 'priya.nair@email.com',
        phone: '+91 99887 12345',
        city: 'Bengaluru',
        state: 'Karnataka',
        exp: 9,
        resume: 'https://files.example.com/resumes/priya-nair.pdf',
      ),
      app(
        id: 'e0f5a6b8-1c2d-4a4e-95f6-9c0d1e2f3a4b',
        status: 'rejected',
        days: 6,
        userId: 'u-c16c8d54-7e9f-4ab1-9c5d-6f7a8b9c0d1e',
        name: 'Sunita Reddy',
        company: 'NCC Limited',
        email: 'sunita.reddy@email.com',
        phone: '+91 97010 23456',
        city: 'Hyderabad',
        state: 'Telangana',
        exp: 6,
        resume: 'https://files.example.com/resumes/sunita-reddy.pdf',
      ),
    ];
  }
}