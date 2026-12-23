import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import '../../core/session/role_access.dart';
import '../../core/utils/api_error_parser.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/portal_widgets.dart';
import '../../data/repositories/company_repository.dart';
import '../auth/auth_controller.dart';
import '../tenders/tender_controller.dart';
import 'projects_controller.dart';
import 'site_detail_view.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Project manager helpers
// ─────────────────────────────────────────────────────────────────────────────

const _kGreen = Color(0xFF16A34A);
const _kGreenSoft = Color(0xFFDCFCE7);
const _kRed = Color(0xFFDC2626);
const _kRedSoft = Color(0xFFFEE2E2);
const _kAmber = Color(0xFFB45309);
const _kAmberSoft = Color(0xFFFEF3C7);
const _kBlue = Color(0xFF1D4ED8);
const _kBlueSoft = Color(0xFFDBEAFE);

bool _pmIsActive(Map<String, dynamic> e) => e['isActive'] != false;

String _pmName(Map<String, dynamic> e) {
  final n = (e['fullName'] ?? '').toString().trim();
  return n.isEmpty ? 'Unknown' : n;
}

String _pmRole(Map<String, dynamic> e) {
  final raw = (e['role'] ?? '').toString().trim();
  if (raw.isEmpty) return '';
  return raw
      .split('_')
      .where((w) => w.isNotEmpty)
      .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
      .join(' ');
}

String _pmJoined(Map<String, dynamic> e) {
  final d = DateTime.tryParse((e['createdAt'] ?? '').toString())?.toLocal();
  if (d == null) return '';
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${d.day} ${months[d.month - 1]} ${d.year}';
}

class _ActivePill extends StatelessWidget {
  const _ActivePill({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    final fg = active ? _kGreen : _kRed;
    final bg = active ? _kGreenSoft : _kRedSoft;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(
            active ? 'Active' : 'Inactive',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

/// Small coloured tag, e.g. "via project".
class _Tag extends StatelessWidget {
  const _Tag({required this.text, required this.fg, required this.bg});

  final String text;
  final Color fg;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}

/// Small spinner used while a manager assignment is being saved.
class _MiniLoader extends StatelessWidget {
  const _MiniLoader({this.size = 16});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: const CircularProgressIndicator(
        strokeWidth: 2,
        color: AppColors.primary,
      ),
    );
  }
}

// Filter ids (plain ints instead of an enum, which hot reload can break)
const _kPmAll = 0;
const _kPmActive = 1;
const _kPmInactive = 2;

/// Searchable bottom-sheet list of project managers.
/// Pops with the selected manager id, or '' when "unassign" is chosen.
class _EngineerPickerSheet extends StatefulWidget {
  const _EngineerPickerSheet({
    required this.engineers,
    required this.loading,
    required this.selectedId,
    required this.onRefresh,
    required this.onCreateNew,
    this.title = 'Select project manager',
    this.allowClear = true,
    this.clearLabel = 'Unassign',
  });

  final RxList<Map<String, dynamic>> engineers;
  final RxBool loading;
  final String selectedId;
  final Future<void> Function() onRefresh;
  final void Function(BuildContext pickerContext) onCreateNew;
  final String title;
  final bool allowClear;
  final String clearLabel;

  @override
  State<_EngineerPickerSheet> createState() => _EngineerPickerSheetState();
}

class _EngineerPickerSheetState extends State<_EngineerPickerSheet> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  int _filter = _kPmAll;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  bool _matches(Map<String, dynamic> e, String q) {
    if (q.isEmpty) return true;
    final hay = [
      _pmName(e),
      (e['email'] ?? '').toString(),
      (e['phone'] ?? '').toString(),
      _pmRole(e),
    ].join(' ').toLowerCase();
    return hay.contains(q);
  }

  Widget _infoRow(IconData icon, String text) {
    if (text.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        children: [
          Icon(icon, size: 13, color: AppColors.textMuted),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(Map<String, dynamic> e) {
    final id = e['id'].toString();
    final active = _pmIsActive(e);
    final selected = id == widget.selectedId;
    final phone = (e['phone'] ?? '').toString();
    final email = (e['email'] ?? '').toString();
    final joined = _pmJoined(e);

    return Opacity(
      opacity: active ? 1 : 0.55,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        // Inactive managers can't be assigned. Change to `() => ...` to allow.
        onTap: active ? () => Navigator.pop(context, id) : null,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primary.withValues(alpha: 0.06)
                : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.dark,
                child: Text(
                  AppFormatters.initials(_pmName(e)),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            _pmName(e),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.dark,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        _ActivePill(active: active),
                      ],
                    ),
                    const SizedBox(height: 3),
                    _infoRow(Icons.mail_outline_rounded, email),
                    _infoRow(
                      Icons.phone_outlined,
                      phone.isEmpty ? '' : '+91 $phone',
                    ),
                    _infoRow(Icons.badge_outlined, _pmRole(e)),
                    _infoRow(
                      Icons.calendar_today_outlined,
                      joined.isEmpty ? '' : 'Joined $joined',
                    ),
                  ],
                ),
              ),
              if (selected)
                const Padding(
                  padding: EdgeInsets.only(left: 6),
                  child: Icon(
                    Icons.check_circle_rounded,
                    color: AppColors.primary,
                    size: 22,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyState({required IconData icon, required String text}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      child: Column(
        children: [
          Icon(icon, size: 40, color: AppColors.textMuted),
          const SizedBox(height: 10),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final height = (media.size.height - media.viewInsets.bottom) * 0.9;
    final q = _query.trim().toLowerCase();

    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: SizedBox(
        height: height,
        child: Column(
          children: [
            // drag handle
            Container(
              margin: const EdgeInsets.only(top: 10, bottom: 6),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 8, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.dark,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Refresh',
                    icon: const Icon(Icons.refresh_rounded, size: 20),
                    onPressed: widget.onRefresh,
                  ),
                  IconButton(
                    tooltip: 'Close',
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            // search
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search by name, phone or email',
                  isDense: true,
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: q.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          },
                        )
                      : null,
                ),
              ),
            ),
            if (widget.allowClear && widget.selectedId.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => Navigator.pop(context, ''),
                    icon: const Icon(Icons.link_off_rounded, size: 16),
                    label: Text(widget.clearLabel),
                    style: TextButton.styleFrom(foregroundColor: _kRed),
                  ),
                ),
              ),
            // filters + list (reactive to the engineers list)
            Expanded(
              child: Obx(() {
                final all = widget.engineers.toList();
                final loading = widget.loading.value;
                final activeCount = all.where(_pmIsActive).length;
                final counts = [
                  all.length,
                  activeCount,
                  all.length - activeCount,
                ];
                const labels = ['All', 'Active', 'Inactive'];

                final filtered =
                    all.where((e) {
                      if (_filter == _kPmActive && !_pmIsActive(e)) {
                        return false;
                      }
                      if (_filter == _kPmInactive && _pmIsActive(e)) {
                        return false;
                      }
                      return _matches(e, q);
                    }).toList()..sort((a, b) {
                      final aa = _pmIsActive(a) ? 0 : 1;
                      final bb = _pmIsActive(b) ? 0 : 1;
                      if (aa != bb) return aa.compareTo(bb);
                      return _pmName(
                        a,
                      ).toLowerCase().compareTo(_pmName(b).toLowerCase());
                    });

                Widget body;
                if (loading && all.isEmpty) {
                  body = const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  );
                } else {
                  body = RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: widget.onRefresh,
                    child: filtered.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: [
                              all.isEmpty
                                  ? _emptyState(
                                      icon: Icons.person_off_outlined,
                                      text:
                                          'No project managers yet.\nCreate one to get started.',
                                    )
                                  : _emptyState(
                                      icon: Icons.search_off_rounded,
                                      text: q.isEmpty
                                          ? 'Nothing in this filter.'
                                          : 'No results for "$_query".',
                                    ),
                            ],
                          )
                        : ListView.separated(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                            itemCount: filtered.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 8),
                            itemBuilder: (_, i) => _card(filtered[i]),
                          ),
                  );
                }

                return Column(
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          for (var f = 0; f < labels.length; f++) ...[
                            ChoiceChip(
                              label: Text(
                                '${labels[f]} (${counts[f]})',
                                style: const TextStyle(fontSize: 12),
                              ),
                              selected: _filter == f,
                              visualDensity: VisualDensity.compact,
                              onSelected: (_) => setState(() => _filter = f),
                            ),
                            const SizedBox(width: 8),
                          ],
                          if (loading && all.isNotEmpty)
                            const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(child: body),
                  ],
                );
              }),
            ),
            // create new
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => widget.onCreateNew(context),
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                  label: const Text(
                    'Create New Project Manager',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Swipeable list of site cards (used inside a project card)
// ─────────────────────────────────────────────────────────────────────────────

class _SiteCarousel extends StatefulWidget {
  const _SiteCarousel({
    super.key,
    required this.sites,
    required this.itemBuilder,
    required this.height,
  });

  final List<Map<String, dynamic>> sites;
  final Widget Function(Map<String, dynamic> site) itemBuilder;
  final double height;

  @override
  State<_SiteCarousel> createState() => _SiteCarouselState();
}

class _SiteCarouselState extends State<_SiteCarousel> {
  late final PageController _pc;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    // Show a peek of the next card so it's obvious the list slides.
    _pc = PageController(viewportFraction: widget.sites.length > 1 ? 0.9 : 1.0);
  }

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.sites.length;
    return Column(
      children: [
        SizedBox(
          height: widget.height,
          child: PageView.builder(
            controller: _pc,
            padEnds: false,
            itemCount: n,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (_, i) => Padding(
              padding: EdgeInsets.only(right: i == n - 1 ? 0 : 8),
              child: widget.itemBuilder(widget.sites[i]),
            ),
          ),
        ),
        if (n > 1)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (n <= 8)
                  for (var i = 0; i < n; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 2.5),
                      width: i == _page ? 16 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: i == _page
                            ? AppColors.primary
                            : AppColors.border,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    )
                else
                  Text(
                    '${_page + 1} / $n',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMuted,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Project managers directory sheet (who is managing what)
// ─────────────────────────────────────────────────────────────────────────────

const _kFAll = 0;
const _kFProject = 1; // has whole-project assignments
const _kFSite = 2; // site overrides only (no whole project)
const _kFNone = 3; // nothing assigned

class _ProjectManagersSheet extends StatefulWidget {
  const _ProjectManagersSheet({
    required this.onRemoveProject,
    required this.onRemoveSite,
  });

  /// Removes the manager from a whole project (does NOT delete the manager).
  final Future<void> Function(String projectId) onRemoveProject;

  /// Removes the site-level manager override (does NOT delete the manager).
  final Future<void> Function(String siteId) onRemoveSite;

  @override
  State<_ProjectManagersSheet> createState() => _ProjectManagersSheetState();
}

class _ProjectManagersSheetState extends State<_ProjectManagersSheet> {
  late Future<Map<String, dynamic>> _future;
  final _searchCtrl = TextEditingController();
  String _query = '';
  int _filter = _kFAll;
  final _expanded = <String>{};

  // Keys being removed right now: "p:<id>", "s:<id>" or "all:<managerId>".
  final _removing = <String>{};

  @override
  void initState() {
    super.initState();
    _future = CompanyRepository().getProjectManagerAssignments();
  }

  // ── Remove (unassign) — never deletes the manager account ────────────────

  Future<bool> _confirmRemove(String title, String body) async {
    final r = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _kRed,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    return r == true;
  }

  Future<void> _removeProject(
    Map<String, dynamic> pm,
    Map<String, dynamic> p,
  ) async {
    final pid = _s(p['id']);
    if (pid.isEmpty) return;
    final ok = await _confirmRemove(
      'Remove from project?',
      '${_pmName(pm)} will no longer manage "${_s(p['name'])}". '
          'Sites that have their own manager keep it.\n\n'
          'The project manager account is not deleted.',
    );
    if (!ok || !mounted) return;
    final key = 'p:$pid';
    setState(() => _removing.add(key));
    try {
      await widget.onRemoveProject(pid);
      await _reload();
    } catch (_) {
      Get.snackbar('Error', 'Could not remove project manager');
    } finally {
      if (mounted) setState(() => _removing.remove(key));
    }
  }

  Future<void> _removeSite(
    Map<String, dynamic> pm,
    Map<String, dynamic> s,
  ) async {
    final sid = _s(s['id']);
    if (sid.isEmpty) return;
    final ok = await _confirmRemove(
      'Remove from site?',
      '${_pmName(pm)} will no longer be the site manager of "${_s(s['name'])}". '
          'The site will follow its project manager (if any).\n\n'
          'The project manager account is not deleted.',
    );
    if (!ok || !mounted) return;
    final key = 's:$sid';
    setState(() => _removing.add(key));
    try {
      await widget.onRemoveSite(sid);
      await _reload();
    } catch (_) {
      Get.snackbar('Error', 'Could not remove project manager');
    } finally {
      if (mounted) setState(() => _removing.remove(key));
    }
  }

  Future<void> _removeAll(
    Map<String, dynamic> pm,
    List<Map<String, dynamic>> projects,
    List<Map<String, dynamic>> overrides,
  ) async {
    final mid = _s(pm['id']).isEmpty ? _pmName(pm) : _s(pm['id']);
    final ok = await _confirmRemove(
      'Remove from everything?',
      '${_pmName(pm)} will be removed from ${projects.length} whole '
          'project${projects.length == 1 ? '' : 's'} and ${overrides.length} '
          'site override${overrides.length == 1 ? '' : 's'}.\n\n'
          'The project manager account is not deleted.',
    );
    if (!ok || !mounted) return;
    final key = 'all:$mid';
    setState(() => _removing.add(key));
    try {
      for (final p in projects) {
        final id = _s(p['id']);
        if (id.isNotEmpty) await widget.onRemoveProject(id);
      }
      for (final s in overrides) {
        final id = _s(s['id']);
        if (id.isNotEmpty) await widget.onRemoveSite(id);
      }
      await _reload();
    } catch (_) {
      Get.snackbar('Error', 'Could not remove all assignments');
      await _reload();
    } finally {
      if (mounted) setState(() => _removing.remove(key));
    }
  }

  Widget _removeBtn(String key, String tooltip, VoidCallback onTap) {
    if (_removing.contains(key)) {
      return const Padding(
        padding: EdgeInsets.all(6),
        child: _MiniLoader(size: 14),
      );
    }
    final anyAll = _removing.any((k) => k.startsWith('all:'));
    return IconButton(
      tooltip: tooltip,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
      visualDensity: VisualDensity.compact,
      icon: const Icon(Icons.link_off_rounded, size: 16, color: _kRed),
      onPressed: anyAll ? null : onTap,
    );
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final next = CompanyRepository().getProjectManagerAssignments();
    setState(() => _future = next);
    try {
      await next;
    } catch (_) {}
  }

  List<Map<String, dynamic>> _mapList(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  String _s(dynamic v) => (v ?? '').toString();

  // ── Filtering ─────────────────────────────────────────────────────────────

  bool _passesFilter(Map<String, dynamic> pm, int f) {
    final projects = _mapList(pm['projects']);
    final overrides = _mapList(pm['siteOverrides']);
    final effective = _mapList(pm['effectiveSites']);
    switch (f) {
      case _kFProject:
        return projects.isNotEmpty;
      case _kFSite:
        return projects.isEmpty && overrides.isNotEmpty;
      case _kFNone:
        return projects.isEmpty && overrides.isEmpty && effective.isEmpty;
      default:
        return true;
    }
  }

  bool _matchesQuery(Map<String, dynamic> pm, String q) {
    if (q.isEmpty) return true;
    final parts = <String>[
      _pmName(pm),
      _s(pm['email']),
      _s(pm['phone']),
      for (final p in _mapList(pm['projects'])) ...[
        _s(p['name']),
        _s(p['client']),
      ],
      for (final s in _mapList(pm['siteOverrides'])) ...[
        _s(s['name']),
        _s(s['projectName']),
      ],
      for (final s in _mapList(pm['effectiveSites'])) ...[
        _s(s['name']),
        _s(s['projectName']),
      ],
    ];
    return parts.join(' ').toLowerCase().contains(q);
  }

  // ── Small widgets ─────────────────────────────────────────────────────────

  Widget _message(IconData icon, String text) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: AppColors.textMuted),
            const SizedBox(height: 10),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String text, Color fg, {IconData? icon, double maxW = 150}) {
    return Container(
      constraints: BoxConstraints(maxWidth: maxW),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: fg.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 10, color: fg),
            const SizedBox(width: 3),
          ],
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text, int count, Color color) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 2),
      child: Row(
        children: [
          Text(
            text.toUpperCase(),
            style: const TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textSecondary,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(width: 6),
          _Tag(text: '$count', fg: color, bg: color.withValues(alpha: 0.12)),
        ],
      ),
    );
  }

  Widget _row({
    required IconData icon,
    required String title,
    String? subtitle,
    required Color color,
    Widget? trailing,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.dark,
              ),
            ),
          ),
          if (subtitle != null && subtitle.isNotEmpty)
            Expanded(
              child: Text(
                '  ·  $subtitle',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10.5,
                  color: AppColors.textMuted,
                ),
              ),
            )
          else if (trailing != null)
            const Spacer(),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  /// Names preview: first [max] chips + "+n".
  Widget _preview(
    List<Map<String, dynamic>> items,
    Color color,
    IconData icon, {
    int max = 3,
  }) {
    final shown = items.take(max).toList();
    final more = items.length - shown.length;
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        for (final i in shown) _chip(_s(i['name']), color, icon: icon),
        if (more > 0) _chip('+$more more', AppColors.textMuted),
      ],
    );
  }

  // ── Card ──────────────────────────────────────────────────────────────────

  Widget _pmCard(Map<String, dynamic> pm) {
    final id = _s(pm['id']).isEmpty ? _pmName(pm) : _s(pm['id']);
    final expanded = _expanded.contains(id);
    final active = _pmIsActive(pm);
    final name = _pmName(pm);
    final phone = _s(pm['phone']);
    final email = _s(pm['email']);
    final projects = _mapList(pm['projects']);
    final overrides = _mapList(pm['siteOverrides']);
    final effective = _mapList(pm['effectiveSites']);

    final contact = [
      if (phone.isNotEmpty) '+91 $phone',
      if (email.isNotEmpty) email,
      if (phone.isEmpty && email.isEmpty)
        _s(pm['roleLabel']).isEmpty ? 'Project Manager' : _s(pm['roleLabel']),
    ].join(' · ');

    // group "managing now" by project
    final groups = <String, List<Map<String, dynamic>>>{};
    for (final s in effective) {
      final key = _s(s['projectName']).isEmpty
          ? 'Standalone'
          : _s(s['projectName']);
      groups.putIfAbsent(key, () => []).add(s);
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => setState(() {
            expanded ? _expanded.remove(id) : _expanded.add(id);
          }),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 8, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: AppColors.dark,
                      child: Text(
                        AppFormatters.initials(name),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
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
                              Flexible(
                                child: Text(
                                  name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.dark,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              _ActivePill(active: active),
                            ],
                          ),
                          Text(
                            contact,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      expanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      color: AppColors.textMuted,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // counts
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    _chip(
                      '${projects.length} whole project${projects.length == 1 ? '' : 's'}',
                      _kBlue,
                      icon: Icons.folder_outlined,
                      maxW: 200,
                    ),
                    _chip(
                      '${overrides.length} site override${overrides.length == 1 ? '' : 's'}',
                      _kAmber,
                      icon: Icons.place_outlined,
                      maxW: 200,
                    ),
                    _chip(
                      '${effective.length} site${effective.length == 1 ? '' : 's'} managing',
                      _kGreen,
                      icon: Icons.assignment_ind_outlined,
                      maxW: 200,
                    ),
                  ],
                ),
                if (!expanded &&
                    (projects.isNotEmpty || overrides.isNotEmpty)) ...[
                  const SizedBox(height: 6),
                  if (projects.isNotEmpty)
                    _preview(projects, _kBlue, Icons.folder_outlined, max: 2),
                  if (overrides.isNotEmpty) ...[
                    if (projects.isNotEmpty) const SizedBox(height: 4),
                    _preview(overrides, _kAmber, Icons.place_outlined, max: 2),
                  ],
                ],
                if (expanded) ...[
                  const Divider(height: 16),
                  if (projects.isNotEmpty) ...[
                    _sectionLabel('Whole projects', projects.length, _kBlue),
                    for (final p in projects)
                      _row(
                        icon: Icons.folder_outlined,
                        color: _kBlue,
                        trailing: _removeBtn(
                          'p:${_s(p['id'])}',
                          'Remove from this project',
                          () => _removeProject(pm, p),
                        ),
                        title: _s(p['name']),
                        subtitle: [
                          if (_s(p['client']).isNotEmpty) _s(p['client']),
                          '${p['sitesCount'] ?? 0} site${(p['sitesCount'] ?? 0) == 1 ? '' : 's'}',
                          if (_s(p['status']).isNotEmpty) _s(p['status']),
                        ].join(' · '),
                      ),
                  ],
                  if (overrides.isNotEmpty) ...[
                    _sectionLabel('Site overrides', overrides.length, _kAmber),
                    for (final s in overrides)
                      _row(
                        icon: Icons.place_outlined,
                        color: _kAmber,
                        trailing: _removeBtn(
                          's:${_s(s['id'])}',
                          'Remove from this site',
                          () => _removeSite(pm, s),
                        ),
                        title: _s(s['name']),
                        subtitle: _s(s['projectName']),
                      ),
                  ],
                  if (effective.isNotEmpty) ...[
                    _sectionLabel('Managing now', effective.length, _kGreen),
                    for (final e in groups.entries)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              e.key,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Wrap(
                              spacing: 4,
                              runSpacing: 4,
                              children: [
                                for (final s in e.value)
                                  _s(s['source']) == 'site'
                                      ? _chip(
                                          _s(s['name']),
                                          _kAmber,
                                          icon:
                                              Icons.edit_location_alt_outlined,
                                        )
                                      : _chip(
                                          _s(s['name']),
                                          _kGreen,
                                          icon: Icons
                                              .subdirectory_arrow_right_rounded,
                                        ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        _chip('via project', _kGreen),
                        const SizedBox(width: 4),
                        _chip('site override', _kAmber),
                      ],
                    ),
                  ],
                  if (projects.isNotEmpty || overrides.isNotEmpty)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: _removing.isNotEmpty
                            ? null
                            : () => _removeAll(pm, projects, overrides),
                        icon: _removing.contains('all:$id')
                            ? const _MiniLoader(size: 14)
                            : const Icon(Icons.link_off_rounded, size: 16),
                        label: const Text('Remove from all'),
                        style: TextButton.styleFrom(
                          foregroundColor: _kRed,
                          visualDensity: VisualDensity.compact,
                          textStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  if (projects.isEmpty &&
                      overrides.isEmpty &&
                      effective.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Text(
                        'Nothing assigned yet.',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final height = (media.size.height - media.viewInsets.bottom) * 0.9;
    final q = _query.trim().toLowerCase();

    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: SizedBox(
        height: height,
        child: Column(
          children: [
            // header
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Project managers',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.dark,
                          ),
                        ),
                        SizedBox(height: 1),
                        Text(
                          'Who is managing which project / site',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Refresh',
                    icon: const Icon(
                      Icons.refresh_rounded,
                      color: AppColors.textSecondary,
                    ),
                    onPressed: _reload,
                  ),
                  IconButton(
                    tooltip: 'Close',
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            // search
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search manager, project or site',
                  isDense: true,
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: q.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          },
                        )
                      : null,
                ),
              ),
            ),
            Expanded(
              child: FutureBuilder<Map<String, dynamic>>(
                future: _future,
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting &&
                      !snap.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    );
                  }
                  if (snap.hasError && !snap.hasData) {
                    return _message(
                      Icons.error_outline_rounded,
                      ApiErrorParser.extractMessage(
                        snap.error ?? 'Could not load project managers',
                      ),
                    );
                  }
                  final all = _mapList(snap.data?['projectManagers']);
                  if (all.isEmpty) {
                    return _message(
                      Icons.groups_2_outlined,
                      'No project managers yet.\nCreate one from Settings → Company Team.',
                    );
                  }

                  // counts are computed on the search-matched set
                  final searched = all
                      .where((e) => _matchesQuery(e, q))
                      .toList();
                  int count(int f) =>
                      searched.where((e) => _passesFilter(e, f)).length;
                  final labels = const [
                    'All',
                    'Whole project',
                    'Sites only',
                    'Unassigned',
                  ];
                  final counts = [
                    searched.length,
                    count(_kFProject),
                    count(_kFSite),
                    count(_kFNone),
                  ];

                  final list =
                      searched.where((e) => _passesFilter(e, _filter)).toList()
                        ..sort((a, b) {
                          final aa = _pmIsActive(a) ? 0 : 1;
                          final bb = _pmIsActive(b) ? 0 : 1;
                          if (aa != bb) return aa.compareTo(bb);
                          return _pmName(
                            a,
                          ).toLowerCase().compareTo(_pmName(b).toLowerCase());
                        });

                  return Column(
                    children: [
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: [
                            for (var f = 0; f < labels.length; f++) ...[
                              ChoiceChip(
                                label: Text(
                                  '${labels[f]} (${counts[f]})',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                selected: _filter == f,
                                visualDensity: VisualDensity.compact,
                                onSelected: (_) => setState(() => _filter = f),
                              ),
                              const SizedBox(width: 8),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Divider(height: 1),
                      Expanded(
                        child: RefreshIndicator(
                          color: AppColors.primary,
                          onRefresh: _reload,
                          child: list.isEmpty
                              ? ListView(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  children: [
                                    _message(
                                      Icons.search_off_rounded,
                                      q.isEmpty
                                          ? 'Nothing in this filter.'
                                          : 'No results for "$_query".',
                                    ),
                                  ],
                                )
                              : ListView.separated(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  padding: const EdgeInsets.all(14),
                                  itemCount: list.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 8),
                                  itemBuilder: (_, i) => _pmCard(list[i]),
                                ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Projects view
// ─────────────────────────────────────────────────────────────────────────────

class ProjectsView extends StatefulWidget {
  const ProjectsView({super.key});

  @override
  State<ProjectsView> createState() => _ProjectsViewState();
}

class _ProjectsViewState extends State<ProjectsView> {
  late final ProjectsController _ctrl;
  late final TenderController? _tenderCtrl;
  late final RoleAccess _roleAccess;

  // Company project managers, loaded once for the whole screen.
  final _managers = <Map<String, dynamic>>[].obs;
  final _loadingManagers = false.obs;

  // Keys of assignments currently being saved ("project:<id>" / "site:<id>").
  // Cards watch this to show a loader until the new data is back.
  final _busy = <String>{}.obs;

  // Signed-in user's id, used to show "You are the project manager".
  String? _currentUserId;

  static String _projectKey(String id) => 'project:$id';
  static String _siteKey(String id) => 'site:$id';

  bool get _isProjectManager => _roleAccess.role.value == 'project_manager';

  /// Accountants and viewers can browse projects but cannot create or edit them.
  bool get _readOnlyProjects =>
      _roleAccess.role.value == 'accountant' ||
      _roleAccess.role.value == 'viewer';

  bool _isSelfManager(Map<String, dynamic>? m) {
    if (m == null) return false;
    final id = (m['id'] ?? '').toString();
    return id.isNotEmpty && _currentUserId != null && id == _currentUserId;
  }

  @override
  void initState() {
    super.initState();
    _ctrl = Get.find<ProjectsController>();
    _roleAccess = Get.isRegistered<RoleAccess>()
        ? Get.find<RoleAccess>()
        : Get.put(RoleAccess());
    _tenderCtrl = Get.isRegistered<TenderController>()
        ? Get.find<TenderController>()
        : null;
    const FlutterSecureStorage().read(key: 'userId').then((v) {
      if (mounted) setState(() => _currentUserId = v);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadManagers());
  }

  /// Marks [key] as busy while [job] runs, always clearing it afterwards.
  Future<void> _runBusy(String key, Future<void> Function() job) async {
    if (_busy.contains(key)) return;
    _busy.add(key);
    try {
      await job();
    } finally {
      _busy.remove(key);
    }
  }

  void _openProjectManagersSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _ProjectManagersSheet(
        onRemoveProject: _removeManagerFromProject,
        onRemoveSite: _removeManagerFromSite,
      ),
    ).then((_) {
      // Assignments may have changed elsewhere; keep local manager list fresh.
      if (mounted) _loadManagers();
    });
  }

  /// Unassigns the manager from a whole project. The manager account itself
  /// is untouched. Sites with their own manager keep it (applyToAllSites false).
  Future<void> _removeManagerFromProject(String projectId) async {
    final proj = _ctrl.projects.firstWhereOrNull(
      (p) => p['id'].toString() == projectId,
    );
    if (proj == null) {
      throw Exception('Project not found');
    }
    await _runBusy(_projectKey(projectId), () async {
      await _ctrl.updateProject(projectId, _projectBody(proj, null, false));
      await _ctrl.loadAll();
    });
  }

  /// Clears the site-level manager (site then follows its project manager).
  Future<void> _removeManagerFromSite(String siteId) async {
    final site = _ctrl.sites.firstWhereOrNull(
      (s) => s['id'].toString() == siteId,
    );
    if (site == null) {
      throw Exception('Site not found');
    }
    await _runBusy(_siteKey(siteId), () async {
      await _ctrl.updateSite(siteId, _siteBody(site, null));
      await _ctrl.loadAll();
    });
  }

  // ── Managers: load / lookup ───────────────────────────────────────────────

  Future<void> _loadManagers() async {
    _loadingManagers.value = true;
    try {
      // Project managers are company team members (role: project_manager),
      // created by the company owner/admin via /company/team/invite.
      final teamRes = await CompanyRepository().getCompanyTeam();
      final rawMembers = teamRes['members'];
      final members = rawMembers is List
          ? rawMembers
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList()
          : <Map<String, dynamic>>[];
      final result = <Map<String, dynamic>>[];
      for (final m in members) {
        if (m['memberRole']?.toString() != 'project_manager') continue;
        final u = m['user'] is Map
            ? Map<String, dynamic>.from(m['user'] as Map)
            : const <String, dynamic>{};
        final id = (m['userId'] ?? u['id'] ?? '').toString();
        if (id.isEmpty) continue;
        result.add({
          'id': id,
          'fullName': (u['fullName'] ?? '').toString(),
          'email': (u['email'] ?? '').toString(),
          'phone': (u['phone'] ?? '').toString(),
          'role': 'project_manager',
          'isActive': m['status']?.toString() != 'disabled',
          'createdAt': m['joinedAt'] ?? m['createdAt'],
        });
      }
      _managers.assignAll(result);
    } catch (_) {
      Get.snackbar('Error', 'Could not load project managers');
    } finally {
      _loadingManagers.value = false;
    }
  }

  Map<String, dynamic>? _findManagerByPhone(String phone) {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    final last10 = digits.length > 10
        ? digits.substring(digits.length - 10)
        : digits;
    if (last10.isEmpty) return null;
    return _managers.firstWhereOrNull(
      (e) => (e['phone'] ?? '').toString().endsWith(last10),
    );
  }

  /// Manager stored directly on a project or site (not inherited).
  /// Uses an embedded `projectManager` object when the API sends one,
  /// otherwise looks the id up in the team list.
  Map<String, dynamic>? _managerOf(
    Map<String, dynamic> holder,
    List<Map<String, dynamic>> managers,
  ) {
    final embedded = holder['projectManager'];
    if (embedded is Map) return Map<String, dynamic>.from(embedded);
    final id = (holder['projectManagerId'] ?? '').toString();
    if (id.isEmpty) return null;
    final found = managers.firstWhereOrNull((m) => m['id'].toString() == id);
    if (found != null) return found;
    final name = (holder['projectManagerName'] ?? '').toString();
    return {'id': id, 'fullName': name.isEmpty ? 'Assigned manager' : name};
  }

  Widget _managerAvatar(Map<String, dynamic>? m, {double radius = 12}) {
    if (m == null) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: const Color(0xFFE5E7EB),
        child: Icon(
          Icons.person_outline_rounded,
          size: radius + 1,
          color: AppColors.textMuted,
        ),
      );
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.dark,
      child: Text(
        AppFormatters.initials(_pmName(m)),
        style: TextStyle(
          color: Colors.white,
          fontSize: radius * 0.72,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  // ── Picker + assign flows ─────────────────────────────────────────────────

  /// Opens the searchable picker. Returns the chosen id, '' for "unassign",
  /// or null when dismissed.
  Future<String?> _pickManager({
    required String selectedId,
    String title = 'Select project manager',
    String clearLabel = 'Unassign',
    bool allowClear = true,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _EngineerPickerSheet(
        engineers: _managers,
        loading: _loadingManagers,
        selectedId: selectedId,
        title: title,
        allowClear: allowClear,
        clearLabel: clearLabel,
        onRefresh: _loadManagers,
        onCreateNew: (pickerCtx) => _openCreateEngineerSheet(
          onCreated: (phone) async {
            await _loadManagers();
            final match = _findManagerByPhone(phone);
            // close the picker and hand back the new manager
            if (match != null && pickerCtx.mounted) {
              Navigator.pop(pickerCtx, match['id'].toString());
            }
          },
        ),
      ),
    );
  }

  Map<String, dynamic> _projectBody(
    Map<String, dynamic> proj,
    String? managerId,
    bool applyToAllSites,
  ) {
    final body = <String, dynamic>{
      'name': proj['name'],
      'client': proj['client'],
      'location': proj['location'],
    }..removeWhere((k, v) => v == null);
    body['projectManagerId'] = managerId;
    body['applyToAllSites'] = applyToAllSites;
    return body;
  }

  Map<String, dynamic> _siteBody(Map<String, dynamic> s, String? managerId) {
    final body = <String, dynamic>{
      'projectId': s['projectId'],
      'name': s['name'],
      'location': s['location'],
      'city': s['city'],
      'type': s['type'],
      'description': s['description'],
      'active': s['active'],
      'hold': s['hold'],
      'status': s['status'],
    }..removeWhere((k, v) => v == null);
    // null = "no site-level manager" (site follows its project manager)
    body['projectManagerId'] = managerId;
    return body;
  }

  Future<bool?> _askOverride(int count) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Apply to all sites?'),
        content: Text(
          '$count site${count == 1 ? '' : 's'} in this project already '
          '${count == 1 ? 'has its' : 'have their'} own project manager.\n\n'
          'Keep ${count == 1 ? 'it' : 'them'}, or replace with the new '
          'project manager?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep site managers'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Replace all'),
          ),
        ],
      ),
    );
  }

  /// Assign (or remove) the manager for a WHOLE project.
  /// The project banner (and its site cards) show a loader until saved.
  Future<void> _assignProjectManager(Map<String, dynamic> proj) async {
    if (_isProjectManager) return;
    final pid = proj['id'].toString();
    final current = (proj['projectManagerId'] ?? '').toString();
    final picked = await _pickManager(
      selectedId: current,
      title: 'Assign to whole project',
      clearLabel: 'Remove project manager',
    );
    if (picked == null || picked == current || !mounted) return;

    var applyAll = false;
    if (picked.isNotEmpty) {
      final conflicting = _ctrl.sites.where((s) {
        final own = (s['projectManagerId'] ?? '').toString();
        return (s['projectId'] ?? '').toString() == pid &&
            own.isNotEmpty &&
            own != picked;
      }).length;
      if (conflicting > 0) {
        final choice = await _askOverride(conflicting);
        if (choice == null || !mounted) return;
        applyAll = choice;
      }
    }

    await _runBusy(_projectKey(pid), () async {
      await _ctrl.updateProject(
        pid,
        _projectBody(proj, picked.isEmpty ? null : picked, applyAll),
      );
      await _ctrl.loadAll();
    });
  }

  /// Assign (or clear) the manager for ONE site.
  /// The site's manager row shows a loader until saved.
  Future<void> _assignSiteManager(
    Map<String, dynamic> s,
    Map<String, dynamic>? proj,
  ) async {
    if (_isProjectManager) return;
    final sid = s['id'].toString();
    final current = (s['projectManagerId'] ?? '').toString();
    final projectHasManager =
        proj != null && (proj['projectManagerId'] ?? '').toString().isNotEmpty;
    final picked = await _pickManager(
      selectedId: current,
      title: 'Assign to this site',
      clearLabel: projectHasManager ? 'Use project manager' : 'Unassign',
    );
    if (picked == null || picked == current || !mounted) return;

    await _runBusy(_siteKey(sid), () async {
      await _ctrl.updateSite(sid, _siteBody(s, picked.isEmpty ? null : picked));
      await _ctrl.loadAll();
    });
  }

  // ── Reusable form field that opens the picker ─────────────────────────────

  Widget _managerField({
    required String label,
    required String selectedId,
    required ValueChanged<String> onChanged,
    String? inheritedName,
    String? inheritedId,
    String pickerTitle = 'Select project manager',
    String clearLabel = 'Unassign',
    bool readOnly = false,
  }) {
    return Obx(() {
      final loading = _loadingManagers.value;
      final list = _managers.toList();
      final selected = list.firstWhereOrNull(
        (e) => e['id'].toString() == selectedId,
      );
      final effectiveId = selectedId.isNotEmpty
          ? selectedId
          : (inheritedId ?? '');
      final isSelf =
          readOnly &&
          effectiveId.isNotEmpty &&
          _currentUserId != null &&
          effectiveId == _currentUserId;

      Widget content;
      if (selected != null) {
        final phone = (selected['phone'] ?? '').toString();
        final email = (selected['email'] ?? '').toString();
        final sub = [
          if (phone.isNotEmpty) '+91 $phone',
          if (email.isNotEmpty) email,
        ].join(' · ');
        content = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Flexible(
                  child: Text(
                    _pmName(selected),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.dark,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                _ActivePill(active: _pmIsActive(selected)),
              ],
            ),
            if (sub.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  sub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            if (isSelf)
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Text(
                  'You are the project manager',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: _kBlue,
                  ),
                ),
              ),
          ],
        );
      } else if (readOnly && inheritedName != null) {
        final inheritedSelf =
            (inheritedId != null &&
                inheritedId.isNotEmpty &&
                _currentUserId != null)
            ? inheritedId == _currentUserId
            : true;
        content = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              inheritedName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppColors.dark,
              ),
            ),
            if (inheritedSelf)
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Text(
                  'You are the project manager',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: _kBlue,
                  ),
                ),
              ),
          ],
        );
      } else {
        final String hint;
        if (selectedId.isNotEmpty) {
          hint = loading ? 'Loading...' : 'Unknown project manager';
        } else if (inheritedName != null) {
          hint = 'Same as project: $inheritedName';
        } else if (loading) {
          hint = 'Loading...';
        } else if (readOnly) {
          hint = 'No project manager assigned';
        } else if (list.isEmpty) {
          hint = 'No project managers yet';
        } else {
          hint = 'Tap to select a project manager';
        }
        content = Text(
          hint,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 13.5, color: AppColors.textMuted),
        );
      }

      return InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: readOnly
            ? null
            : () async {
                final picked = await _pickManager(
                  selectedId: selectedId,
                  title: pickerTitle,
                  clearLabel: clearLabel,
                );
                if (picked != null) onChanged(picked);
              },
        child: InputDecorator(
          isEmpty: false,
          decoration: InputDecoration(
            labelText: label,
            floatingLabelBehavior: FloatingLabelBehavior.always,
            prefixIcon: const Icon(Icons.person_outline_rounded, size: 20),
            suffixIcon: readOnly
                ? const Padding(
                    padding: EdgeInsets.only(right: 12),
                    child: Icon(
                      Icons.lock_outline_rounded,
                      size: 18,
                      color: AppColors.textMuted,
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (loading)
                        const Padding(
                          padding: EdgeInsets.only(right: 4),
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      if (selectedId.isNotEmpty)
                        IconButton(
                          tooltip: 'Clear',
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () => onChanged(''),
                        ),
                      const Icon(Icons.unfold_more_rounded, size: 20),
                      const SizedBox(width: 8),
                    ],
                  ),
          ),
          child: content,
        ),
      );
    });
  }

  // ── Sheets ────────────────────────────────────────────────────────────────

  void _openProjectSheet({Map<String, dynamic>? existing}) {
    final nameCtrl = TextEditingController(
      text: existing?['name']?.toString() ?? '',
    );
    final clientCtrl = TextEditingController(
      text: existing?['client']?.toString() ?? '',
    );
    final locCtrl = TextEditingController(
      text: existing?['location']?.toString() ?? '',
    );
    final isPm = _isProjectManager;
    var managerId = existing?['projectManagerId']?.toString() ?? '';
    var applyAll = false;
    final siteCount = existing == null
        ? 0
        : _ctrl.sites
              .where(
                (s) =>
                    (s['projectId'] ?? '').toString() ==
                    existing['id'].toString(),
              )
              .length;

    showPortalSheet(
      context,
      title: existing == null ? 'New project' : 'Edit project',
      subtitle: 'Manage client projects and construction sites.',
      builder: (ctx) => StatefulBuilder(
        builder: (sbCtx, setS) => Column(
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Project name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: clientCtrl,
              decoration: const InputDecoration(labelText: 'Client'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: locCtrl,
              decoration: const InputDecoration(labelText: 'Location'),
            ),
            const SizedBox(height: 10),
            _managerField(
              label: 'Project Manager (whole project)',
              selectedId: managerId,
              pickerTitle: 'Assign to whole project',
              clearLabel: 'Remove project manager',
              readOnly: isPm,
              onChanged: (id) => setS(() => managerId = id),
            ),
            const SizedBox(height: 6),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Every site in this project is managed by this person, unless a site has its own manager. Optional - you can assign later.',
                style: TextStyle(fontSize: 11, color: AppColors.textMuted),
              ),
            ),
            if (!isPm && existing != null && siteCount > 0)
              SwitchListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Replace site managers too',
                  style: TextStyle(fontSize: 13),
                ),
                subtitle: const Text(
                  'Also override managers already set on individual sites',
                  style: TextStyle(fontSize: 11),
                ),
                value: applyAll,
                onChanged: (v) => setS(() => applyAll = v),
              ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  if (nameCtrl.text.trim().isEmpty) return;
                  final body = <String, dynamic>{
                    'name': nameCtrl.text.trim(),
                    'client': clientCtrl.text.trim(),
                    'location': locCtrl.text.trim(),
                  };
                  // Project managers can edit details but not assignments.
                  if (!isPm) {
                    body['projectManagerId'] = managerId.isNotEmpty
                        ? managerId
                        : null;
                    if (existing != null) body['applyToAllSites'] = applyAll;
                  }
                  Navigator.pop(ctx);
                  if (existing == null) {
                    await _ctrl.createProject(body);
                  } else {
                    // Show the banner loader while the edit is saved.
                    await _runBusy(
                      _projectKey(existing['id'].toString()),
                      () async {
                        await _ctrl.updateProject(
                          existing['id'].toString(),
                          body,
                        );
                      },
                    );
                  }
                },
                child: Text(
                  existing == null ? 'Create project' : 'Save changes',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openSiteSheet(String projectId, {Map<String, dynamic>? existing}) {
    final nameCtrl = TextEditingController(
      text: existing?['name']?.toString() ?? '',
    );
    final locCtrl = TextEditingController(
      text: existing?['location']?.toString() ?? '',
    );
    final cityCtrl = TextEditingController(
      text: existing?['city']?.toString() ?? '',
    );
    final descCtrl = TextEditingController(
      text: existing?['description']?.toString() ?? '',
    );
    var type = existing?['type']?.toString() ?? 'Residential';
    var status = existing?['status']?.toString() ?? 'active';
    var active = existing?['active'] ?? true;
    var hold = existing?['hold'] ?? false;
    final isPm = _isProjectManager;

    // Site-level manager only. Empty = follow the project's manager.
    var selectedManagerId = existing?['projectManagerId']?.toString() ?? '';

    final parent = projectId.isEmpty
        ? null
        : _ctrl.projects.firstWhereOrNull(
            (p) => p['id'].toString() == projectId,
          );
    final parentManager = parent == null
        ? null
        : _managerOf(parent, _managers.toList());
    final inheritedName = parentManager == null ? null : _pmName(parentManager);

    if (_managers.isEmpty && !_loadingManagers.value) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadManagers());
    }

    showPortalSheet(
      context,
      title: existing == null ? 'Add site' : 'Edit site',
      subtitle: 'Site details & progress tracking',
      builder: (ctx) => StatefulBuilder(
        builder: (sbCtx, setS) {
          return Column(
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Site name'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: locCtrl,
                decoration: const InputDecoration(labelText: 'Location'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: cityCtrl,
                decoration: const InputDecoration(labelText: 'City'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: descCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'Site description...',
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: type,
                      decoration: const InputDecoration(labelText: 'Type'),
                      items:
                          const ['Residential', 'Commercial', 'Infrastructure']
                              .map(
                                (e) => DropdownMenuItem(
                                  value: e,
                                  child: Text(
                                    e,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                      onChanged: (v) => setS(() => type = v ?? type),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: status,
                      decoration: const InputDecoration(labelText: 'Status'),
                      items:
                          const ['active', 'inactive', 'on_hold', 'completed']
                              .map(
                                (e) => DropdownMenuItem(
                                  value: e,
                                  child: Text(
                                    e,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                      onChanged: (v) => setS(() => status = v ?? status),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: CheckboxListTile(
                      title: const Text('Active'),
                      value: active,
                      onChanged: (v) => setS(() => active = v ?? false),
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: CheckboxListTile(
                      title: const Text('On Hold'),
                      value: hold,
                      onChanged: (v) => setS(() => hold = v ?? false),
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _managerField(
                label: 'Project Manager (this site)',
                selectedId: selectedManagerId,
                inheritedName: inheritedName,
                inheritedId: parentManager?['id']?.toString(),
                pickerTitle: 'Assign to this site',
                clearLabel: inheritedName != null
                    ? 'Use project manager'
                    : 'Unassign',
                readOnly: isPm,
                onChanged: (id) => setS(() => selectedManagerId = id),
              ),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  isPm
                      ? 'You are the project manager. Only the company admin can change site assignments.'
                      : inheritedName != null
                      ? 'Leave empty to use the project manager ($inheritedName).'
                      : 'Optional - you can assign later.',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    if (nameCtrl.text.trim().isEmpty) return;
                    final body = <String, dynamic>{
                      'projectId': projectId,
                      'name': nameCtrl.text.trim(),
                      'location': locCtrl.text.trim(),
                      'city': cityCtrl.text.trim(),
                      'type': type,
                      'description': descCtrl.text.trim(),
                      'active': active,
                      'hold': hold,
                      'status': status,
                    };
                    // Project managers cannot change site assignments.
                    if (!isPm) {
                      // null = no site-level manager (follows the project)
                      body['projectManagerId'] = selectedManagerId.isNotEmpty
                          ? selectedManagerId
                          : null;
                    }
                    Navigator.pop(ctx);
                    if (existing == null) {
                      await _ctrl.createSite(body);
                    } else {
                      // Show the manager-row loader while the edit is saved.
                      await _runBusy(
                        _siteKey(existing['id'].toString()),
                        () async {
                          await _ctrl.updateSite(
                            existing['id'].toString(),
                            body,
                          );
                        },
                      );
                    }
                  },
                  child: Text(existing == null ? 'Add site' : 'Save changes'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _openCreateEngineerSheet({
    Future<void> Function(String phone)? onCreated,
  }) {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passwordCtrl = TextEditingController();
    var obscure = true;
    var busy = false;
    String? formError;

    showPortalSheet(
      context,
      title: 'Create Project Manager',
      subtitle: 'Add a company project manager with phone + password',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: nameCtrl,
                enabled: !busy,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Full Name *',
                  hintText: 'e.g. Priya Sharma',
                  prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneCtrl,
                enabled: !busy,
                keyboardType: TextInputType.phone,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(10),
                ],
                decoration: const InputDecoration(
                  labelText: 'Mobile Number *',
                  hintText: '9876543210',
                  prefixText: '+91 ',
                  prefixIcon: Icon(Icons.phone_android_rounded, size: 20),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: emailCtrl,
                enabled: !busy,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email (optional)',
                  hintText: 'name@company.com',
                  prefixIcon: Icon(Icons.email_outlined, size: 20),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: passwordCtrl,
                enabled: !busy,
                obscureText: obscure,
                decoration: InputDecoration(
                  labelText: 'Login Password *',
                  hintText: 'At least 6 characters',
                  prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                  suffixIcon: IconButton(
                    onPressed: () => setSheetState(() => obscure = !obscure),
                    icon: Icon(
                      obscure
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 20,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Role: Project Manager',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.dark,
                ),
              ),
              const SizedBox(height: 16),
              if (formError != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.errorSoft,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.error.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    formError!,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF991B1B),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: busy
                      ? null
                      : () async {
                          final name = nameCtrl.text.trim();
                          final phoneErr = AuthController.validateIndianPhone(
                            phoneCtrl.text,
                          );
                          final phone = AuthController.normalizePhone(
                            phoneCtrl.text,
                          );
                          final email = emailCtrl.text.trim();
                          final password = passwordCtrl.text;

                          String? err;
                          if (name.length < 2) {
                            err = 'Enter the teammate full name.';
                          } else if (phoneErr != null) {
                            err = phoneErr;
                          } else if (email.isNotEmpty && !email.contains('@')) {
                            err = 'Enter a valid email or leave it blank.';
                          } else if (password.length < 6) {
                            err = 'Password must be at least 6 characters.';
                          }
                          if (err != null) {
                            setSheetState(() => formError = err);
                            return;
                          }

                          setSheetState(() {
                            busy = true;
                            formError = null;
                          });
                          try {
                            // Company owner/admin creates the project manager
                            // as a company team member (phone + password).
                            await CompanyRepository().inviteCompanyTeammate(
                              fullName: name,
                              phone: phone,
                              password: password,
                              memberRole: 'project_manager',
                              email: email.isEmpty ? null : email,
                            );
                            if (!ctx.mounted) return;
                            Navigator.pop(ctx);
                            await onCreated?.call(phone);
                          } catch (e) {
                            if (!ctx.mounted) return;
                            setSheetState(() {
                              busy = false;
                              formError = ApiErrorParser.extractMessage(
                                e,
                                fallback:
                                    'Unable to create project manager right now.',
                              );
                            });
                          }
                        },
                  icon: busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_rounded, size: 18),
                  label: Text(busy ? 'Creating...' : 'Create Project Manager'),
                ),
              ),
              const SizedBox(height: 8),
              const Center(
                child: Text(
                  'The project manager signs in from the login screen with this phone number and password.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // ── Small UI pieces ───────────────────────────────────────────────────────

  Widget _kpi(String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.dark,
            ),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  double _siteCardHeight(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(10) / 10;
    return 152 * scale.clamp(1.0, 1.4);
  }

  /// Bottom row of a site card: the site's manager (own, or inherited from
  /// the project). Tap to assign. Shows a loader while the site (or its whole
  /// project) is being saved, so the new manager appears right after.
  Widget _siteManagerRow({
    required Map<String, dynamic> site,
    required Map<String, dynamic>? proj,
    required Map<String, dynamic>? manager,
    required bool inherited,
  }) {
    final sid = site['id'].toString();
    final pid = (site['projectId'] ?? '').toString();

    return Obx(() {
      final busy =
          _busy.contains(_siteKey(sid)) ||
          (pid.isNotEmpty && _busy.contains(_projectKey(pid)));
      final isPm = _isProjectManager;
      final isSelf = _isSelfManager(manager);

      return InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: (busy || isPm) ? null : () => _assignSiteManager(site, proj),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(0, 6, 6, 2),
          child: Row(
            children: [
              _managerAvatar(manager, radius: 12),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Project manager',
                          style: TextStyle(
                            fontSize: 9.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(width: 5),
                        if (manager != null && !busy)
                          inherited
                              ? const _Tag(
                                  text: 'via project',
                                  fg: _kBlue,
                                  bg: _kBlueSoft,
                                )
                              : const _Tag(
                                  text: 'this site',
                                  fg: _kGreen,
                                  bg: _kGreenSoft,
                                ),
                        if (isPm && isSelf && manager != null && !busy) ...[
                          const SizedBox(width: 5),
                          const _Tag(text: 'you', fg: _kGreen, bg: _kGreenSoft),
                        ],
                      ],
                    ),
                    Text(
                      busy
                          ? 'Updating...'
                          : manager == null
                          ? (isPm ? 'Unassigned' : 'Unassigned · tap to assign')
                          : _pmName(manager),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: busy
                            ? AppColors.textMuted
                            : manager == null
                            ? _kAmber
                            : AppColors.dark,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 18,
                height: 18,
                child: busy
                    ? const _MiniLoader(size: 16)
                    : Icon(
                        isPm
                            ? Icons.lock_outline_rounded
                            : Icons.swap_horiz_rounded,
                        size: isPm ? 14 : 18,
                        color: AppColors.textMuted,
                      ),
              ),
            ],
          ),
        ),
      );
    });
  }

  /// One site card.
  Widget _siteCard(
    Map<String, dynamic> s, {
    required Map<String, dynamic>? proj,
    required List<Map<String, dynamic>> managers,
    Color color = const Color(0xFFF9FAFB),
  }) {
    final sid = s['id'].toString();
    final isActive = s['status'] == 'active';
    final progress = ((s['progress'] as num?)?.toInt() ?? 0).clamp(0, 100);
    final own = _managerOf(s, managers);
    final fromProject = proj == null ? null : _managerOf(proj, managers);
    final mgr = own ?? fromProject;
    final inherited = own == null && fromProject != null;
    final location = (s['location'] ?? '').toString();
    final city = (s['city'] ?? '').toString();
    final place = [location, city].where((e) => e.isNotEmpty).join(', ');

    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => Get.to(() => SiteDetailView(siteId: sid)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 6, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              (s['name'] ?? '').toString(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.dark,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          StatusPill.tone(
                            isActive ? 'Active' : 'On hold',
                            isActive ? 'green' : 'amber',
                          ),
                        ],
                      ),
                    ),
                    if (!_readOnlyProjects)
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 32,
                          minHeight: 28,
                        ),
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(
                          Icons.edit_outlined,
                          size: 17,
                          color: AppColors.textMuted,
                        ),
                        onPressed: () => _openSiteSheet(
                          (s['projectId'] ?? '').toString(),
                          existing: s,
                        ),
                      ),
                  ],
                ),
                if (place.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2, right: 6),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.place_outlined,
                          size: 12,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            place,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.only(top: 6, right: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: LinearProgressIndicator(
                            value: progress / 100,
                            minHeight: 5,
                            backgroundColor: AppColors.border,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$progress%',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.dark,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                const Divider(height: 1),
                _siteManagerRow(
                  site: s,
                  proj: proj,
                  manager: mgr,
                  inherited: inherited,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Banner on a project card: who manages the WHOLE project.
  /// Shows a loader while the project is being saved.
  Widget _projectManagerBanner(
    Map<String, dynamic> proj,
    Map<String, dynamic>? projMgr,
    List<Map<String, dynamic>> projSites,
    List<Map<String, dynamic>> managers,
  ) {
    final pid = proj['id'].toString();
    final covered = projMgr != null
        ? projSites.length
        : projSites.where((s) => _managerOf(s, managers) != null).length;
    final sub = projSites.isEmpty
        ? (projMgr != null
              ? 'Will manage every site you add'
              : 'Tap to assign the whole project')
        : '$covered of ${projSites.length} site${projSites.length == 1 ? '' : 's'} covered';

    return Obx(() {
      final busy = _busy.contains(_projectKey(pid));
      final isPm = _isProjectManager;
      final readOnly = _readOnlyProjects;
      final isMe = _isSelfManager(projMgr);
      final subText = busy
          ? 'Saving changes to all sites'
          : isPm || readOnly
          ? (projMgr == null
                ? 'View only'
                : isMe
                ? 'You are the project manager'
                : 'Assigned by company')
          : sub;

      return InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: (busy || isPm || readOnly)
            ? null
            : () => _assignProjectManager(proj),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: projMgr == null && !busy
                ? _kAmberSoft
                : const Color(0xFFF3F4F6),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              _managerAvatar(projMgr, radius: 15),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Project manager · whole project',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        color: AppColors.textMuted,
                      ),
                    ),
                    Text(
                      busy
                          ? 'Updating...'
                          : projMgr == null
                          ? 'Not assigned'
                          : _pmName(projMgr),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: busy
                            ? AppColors.textMuted
                            : projMgr == null
                            ? _kAmber
                            : AppColors.dark,
                      ),
                    ),
                    Text(
                      subText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: isPm && isMe && !busy
                            ? FontWeight.w700
                            : FontWeight.normal,
                        color: isPm && isMe && !busy
                            ? _kBlue
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              SizedBox(
                width: 20,
                height: 20,
                child: busy
                    ? const _MiniLoader(size: 18)
                    : Icon(
                        isPm
                            ? Icons.lock_outline_rounded
                            : projMgr == null
                            ? Icons.person_add_alt_1_rounded
                            : Icons.swap_horiz_rounded,
                        size: isPm ? 15 : 20,
                        color: isPm
                            ? AppColors.textMuted
                            : projMgr == null
                            ? _kAmber
                            : AppColors.textMuted,
                      ),
              ),
            ],
          ),
        ),
      );
    });
  }

  /// Header of a project card (initials, name, subtitle, popup menu).
  Widget _projectHeader(Map<String, dynamic> proj, String subtitleText) {
    final pid = proj['id'].toString();
    return Row(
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
              Text(
                (proj['name'] ?? '').toString(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.dark,
                ),
              ),
              Text(
                subtitleText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        if (!_readOnlyProjects)
          PopupMenuButton<String>(
            onSelected: (v) {
              switch (v) {
                case 'add_site':
                  _openSiteSheet(pid);
                case 'assign_pm':
                  if (!_isProjectManager) _assignProjectManager(proj);
                case 'edit':
                  _openProjectSheet(existing: proj);
                case 'delete':
                  if (!_isProjectManager) _ctrl.deleteProject(pid);
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'add_site', child: Text('+ Add Site')),
              if (!_isProjectManager)
                const PopupMenuItem(
                  value: 'assign_pm',
                  child: Text('Assign Project Manager'),
                ),
              const PopupMenuItem(value: 'edit', child: Text('Edit Project')),
              if (!_isProjectManager)
                const PopupMenuItem(
                  value: 'delete',
                  child: Text('Delete Project'),
                ),
            ],
          ),
      ],
    );
  }

  /// Full project card: header, manager banner and swipeable site cards.
  Widget _projectCard(
    Map<String, dynamic> proj,
    List<Map<String, dynamic>> managers,
    double cardHeight,
  ) {
    final pid = proj['id'].toString();
    final projSites = _ctrl.sites
        .where((s) => (s['projectId'] ?? '').toString() == pid)
        .toList();
    final projMgr = _managerOf(proj, managers);

    final primary = (proj['client'] ?? proj['description'] ?? '')
        .toString()
        .trim();
    final location = (proj['location'] ?? '').toString().trim();
    final subtitleParts = [
      if (primary.isNotEmpty) primary,
      if (location.isNotEmpty) location,
    ];
    final subtitleText = subtitleParts.isNotEmpty
        ? subtitleParts.join(' · ')
        : 'Company project';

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
          _projectHeader(proj, subtitleText),
          const SizedBox(height: 10),
          _projectManagerBanner(proj, projMgr, projSites, managers),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                '${projSites.length} Site${projSites.length == 1 ? '' : 's'}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.dark,
                ),
              ),
              const Spacer(),
              if (projSites.length > 1)
                const Row(
                  children: [
                    Text(
                      'Swipe',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                    SizedBox(width: 2),
                    Icon(
                      Icons.swipe_rounded,
                      size: 14,
                      color: AppColors.textMuted,
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (projSites.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: const Text(
                'No sites yet. Use the menu to add one.',
                style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
              ),
            )
          else
            _SiteCarousel(
              key: ValueKey('${pid}_${projSites.length}'),
              sites: projSites,
              height: cardHeight,
              itemBuilder: (s) => _siteCard(s, proj: proj, managers: managers),
            ),
        ],
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final list = _ctrl.filteredProjects;
      final q = _ctrl.searchQuery.value.trim();
      final qLower = q.toLowerCase();
      // Project managers get a scoped view: they only see their assigned
      // projects/sites and cannot create projects or manage assignments.
      final isProjectManager = _roleAccess.role.value == 'project_manager';
      final readOnly = _readOnlyProjects;
      // Snapshot so cards rebuild when the manager list loads/changes.
      final managers = _managers.toList();
      final cardHeight = _siteCardHeight(context);
      final projectIds = _ctrl.projects.map((p) => p['id'].toString()).toSet();
      final standaloneSites = _ctrl.sites.where((s) {
        final pid = (s['projectId'] ?? '').toString();
        final inAnyProject = pid.isNotEmpty && projectIds.contains(pid);
        if (inAnyProject) return false;
        if (qLower.isEmpty) return true;
        final name = (s['name'] ?? '').toString().toLowerCase();
        final loc = (s['location'] ?? '').toString().toLowerCase();
        return name.contains(qLower) || loc.contains(qLower);
      }).toList();
      final tenders = (_tenderCtrl?.tenders ?? <Map<String, dynamic>>[]).where((
        t,
      ) {
        if (qLower.isEmpty) return true;
        final title = (t['title'] ?? '').toString().toLowerCase();
        final desc = (t['description'] ?? '').toString().toLowerCase();
        return title.contains(qLower) || desc.contains(qLower);
      }).toList();
      final showInitialSpinner =
          _ctrl.loading.value &&
          list.isEmpty &&
          standaloneSites.isEmpty &&
          tenders.isEmpty;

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
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: AppColors.dark,
                        ),
                      ),
                      Flexible(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                '${_ctrl.projects.length} projects · ${_ctrl.sites.length} sites',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                            if (!isProjectManager && !readOnly) ...[
                              const SizedBox(width: 4),
                              IconButton(
                                icon: const Icon(
                                  Icons.groups_2_outlined,
                                  color: AppColors.primary,
                                ),
                                tooltip: 'Project managers & assignments',
                                onPressed: () => _openProjectManagersSheet(),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.add_circle_outline_rounded,
                                  color: AppColors.primary,
                                ),
                                tooltip: 'Add project',
                                onPressed: () => _openProjectSheet(),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  TextField(
                    controller: _ctrl.searchCtrl,
                    onChanged: (v) => _ctrl.searchQuery.value = v,
                    decoration: InputDecoration(
                      hintText: 'Search projects or clients',
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      suffixIcon: q.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              onPressed: () {
                                _ctrl.searchCtrl.clear();
                                _ctrl.searchQuery.value = '';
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
              child: showInitialSpinner
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    )
                  : RefreshIndicator(
                      color: AppColors.primary,
                      onRefresh: () async {
                        await Future.wait([
                          _ctrl.loadAll(),
                          _loadManagers(),
                          if (_tenderCtrl != null) _tenderCtrl.loadAll(),
                        ]);
                      },
                      child: ListView(
                        padding: const EdgeInsets.all(14),
                        children: [
                          if (q.isEmpty)
                            Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.symmetric(
                                vertical: 10,
                                horizontal: 8,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                children: [
                                  _kpi('Projects', '${_ctrl.projects.length}'),
                                  _kpi(
                                    'Active sites',
                                    '${_ctrl.activeSitesCount}/${_ctrl.sites.length}',
                                  ),
                                  // _kpi('Progress', '${_ctrl.overallProgress}%'),
                                  _kpi(
                                    'On site',
                                    _ctrl.totalWorkersMarkedToday == 0
                                        ? '—'
                                        : '${_ctrl.totalWorkersPresentToday}/${_ctrl.totalWorkersMarkedToday}',
                                  ),
                                  if (_tenderCtrl != null)
                                    _kpi('Packages', '${tenders.length}')
                                  else
                                    _kpi(
                                      'Requests',
                                      '${_ctrl.openMaterialRequestsCount}',
                                    ),
                                ],
                              ),
                            ),
                          if (list.isEmpty &&
                              standaloneSites.isEmpty &&
                              tenders.isEmpty)
                            const PortalEmptyState(
                              icon: Icons.folder_off_outlined,
                              title: 'No projects match',
                              subtitle:
                                  'Try a different search term or create a new project.',
                            )
                          else ...[
                            ...list.map(
                              (proj) =>
                                  _projectCard(proj, managers, cardHeight),
                            ),
                            if (standaloneSites.isNotEmpty) ...[
                              const Padding(
                                padding: EdgeInsets.only(top: 4, bottom: 8),
                                child: Text(
                                  'Standalone Sites',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.dark,
                                  ),
                                ),
                              ),
                              ...standaloneSites.map(
                                (s) => Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: SizedBox(
                                    height: cardHeight,
                                    child: _siteCard(
                                      s,
                                      proj: null,
                                      managers: managers,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ],
                      ),
                    ),
            ),
          ],
        ),
      );
    });
  }
}
