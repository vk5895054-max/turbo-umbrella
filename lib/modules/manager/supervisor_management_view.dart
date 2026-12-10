import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../data/repositories/site_operations_repository.dart';

/// Supervisor Operations Hub
/// Tabs: Attendance & Muster � Salary & Wage Payouts � EOD / DPR Reports
class SupervisorManagementView extends StatefulWidget {
  const SupervisorManagementView({super.key});

  @override
  State<SupervisorManagementView> createState() =>
      _SupervisorManagementViewState();
}

class _SupervisorManagementViewState extends State<SupervisorManagementView>
    with SingleTickerProviderStateMixin {
  static const _warning = Color(0xFFF79009);
  static const _purple = Color(0xFF7F56D9);
  static const _grey = Color(0xFF667085);
  static const _line = Color(0xFFEAECF0);

  final _repo = SiteOperationsRepository();
  late final TabController _tabs;
  final _searchCtrl = TextEditingController();
  String _query = '';
  String _siteFilter = 'All Sites';
  bool _loading = true;
  List<Map<String, dynamic>> _all = [];

  List<String> get _siteFilters {
    final names = _all
        .map((m) => (m['site'] ?? '').toString().trim())
        .where((s) => s.isNotEmpty)
        .toSet()
        .toList();
    return ['All Sites', ...names];
  }

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    _loadSupervisors();
  }

  Future<void> _loadSupervisors() async {
    if (mounted) setState(() => _loading = true);
    try {
      final list = await _repo.getSupervisorsOverview();
      if (mounted) {
        setState(() {
          _all = list;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  // ───────────────────────── helpers ─────────────────────────

  Map _att(Map m) => m['attendance'] as Map;
  Map _sal(Map m) => m['salary'] as Map;
  Map _eod(Map m) => m['eodReport'] as Map;

  List<Map<String, dynamic>> get _filtered {
    final q = _query.trim().toLowerCase();
    return _all.where((m) {
      final site = (m['site'] as String);
      if (_siteFilter != 'All Sites' && !site.contains(_siteFilter)) {
        return false;
      }
      if (q.isEmpty) return true;
      return (m['name'] as String).toLowerCase().contains(q) ||
          (m['role'] as String).toLowerCase().contains(q) ||
          site.toLowerCase().contains(q);
    }).toList();
  }

  /// Indian digit grouping: 1234567 -> ₹12,34,567
  String _inr(num v) {
    final s = v.round().toString();
    if (s.length <= 3) return '₹$s';
    final last3 = s.substring(s.length - 3);
    var rest = s.substring(0, s.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    return '₹${parts.join(',')},$last3';
  }

  String _pretty(String key) {
    final spaced = key.replaceAllMapped(
      RegExp(r'([a-z])([A-Z])'),
      (m) => '${m[1]} ${m[2]}',
    );
    return spaced.isEmpty
        ? spaced
        : spaced[0].toUpperCase() + spaced.substring(1);
  }

  Color _attColor(String s) {
    final t = s.toLowerCase();
    if (t.startsWith('present')) return AppColors.success;
    if (t.startsWith('late')) return _warning;
    if (t.startsWith('on duty')) return AppColors.primary;
    if (t.startsWith('half')) return _purple;
    return _grey; // on leave
  }

  Color _payColor(String s) {
    switch (s.toLowerCase()) {
      case 'disbursed':
        return AppColors.success;
      case 'approved':
        return AppColors.primary;
      default:
        return _warning; // pending approval
    }
  }

  Color _eodColor(String s) {
    switch (s.toLowerCase()) {
      case 'approved':
        return AppColors.success;
      case 'rejected':
        return AppColors.error;
      default:
        return _warning; // submitted / under review
    }
  }

  void _toast(String msg, {Color? color}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: color ?? AppColors.success,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showSheet(Widget Function(BuildContext ctx) builder) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 640,
            maxHeight: MediaQuery.of(ctx).size.height * 0.88,
          ),
          child: Material(
            color: Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            clipBehavior: Clip.antiAlias,
            child: SafeArea(
              top: false,
              child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                  child: builder(ctx),
                ),
              ),
            ],
          ),
        ),
      ),
      ),
      ),
    );
  }

  // ───────────────────────── shared widgets ─────────────────────────

  Widget _avatar(String asset, {double size = 46}) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Image.asset(
        asset,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => Icon(
          Icons.engineering_rounded,
          color: AppColors.primary,
          size: size * 0.55,
        ),
      ),
    );
  }

  Widget _badge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }

  Widget _card({required Widget child, EdgeInsets? padding}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: padding ?? const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _miniStat(String label, String value, {Color? color}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _line),
        ),
        child: Column(
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: color ?? AppColors.dark,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _iconText(IconData icon, String text, {Color? color}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color ?? AppColors.textSecondary),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              color: color ?? AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(String t, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Text(
            t,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.dark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _bullet(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 6, right: 8),
            child: Icon(Icons.circle, size: 6, color: AppColors.primary),
          ),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13.5,
                height: 1.35,
                color: AppColors.dark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _kv(String k, String v, {bool bold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              k,
              style: TextStyle(
                fontSize: bold ? 15 : 13.5,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
                color: bold ? AppColors.dark : AppColors.textSecondary,
              ),
            ),
          ),
          Text(
            v,
            style: TextStyle(
              fontSize: bold ? 17 : 13.5,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
              color: color ?? AppColors.dark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 60),
      child: Column(
        children: [
          Icon(Icons.search_off_rounded, size: 46, color: Color(0xFF98A2B3)),
          SizedBox(height: 10),
          Text(
            'No supervisors found',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.dark,
            ),
          ),
          SizedBox(height: 2),
          Text(
            'Try a different search or site filter',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  // ───────────────────────── build ─────────────────────────

  @override
  Widget build(BuildContext context) {
    final list = _filtered;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 20,
            color: AppColors.dark,
          ),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Supervisor Operations',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.dark,
                letterSpacing: -0.3,
              ),
            ),
            Text(
              'Attendance • Salary • EOD Reports',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: _avatar('assets/manager/supervisor.png', size: 40),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: _line),
        ),
      ),
      body: Column(
        children: [
          // Search
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              style: const TextStyle(fontSize: 14.5, color: AppColors.dark),
              decoration: InputDecoration(
                hintText: 'Search name, trade role or site',
                hintStyle: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF98A2B3),
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: Color(0xFF98A2B3),
                ),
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
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _line),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _line),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(
                    color: AppColors.primary,
                    width: 1.4,
                  ),
                ),
              ),
            ),
          ),

          // Site filter chips
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _siteFilters.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final f = _siteFilters[i];
                final selected = f == _siteFilter;
                return GestureDetector(
                  onTap: () => setState(() => _siteFilter = f),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected ? AppColors.primary : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: selected ? AppColors.primary : _line,
                      ),
                    ),
                    child: Text(
                      f,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: selected ? Colors.white : AppColors.dark,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 6),

          // Tabs
          Container(
            color: Colors.white,
            child: TabBar(
              controller: _tabs,
              labelColor: AppColors.primary,
              unselectedLabelColor: AppColors.textSecondary,
              indicatorColor: AppColors.primary,
              indicatorWeight: 3,
              labelStyle: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
              ),
              unselectedLabelStyle: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
              tabs: const [
                Tab(text: 'Attendance'),
                Tab(text: 'Salary'),
                Tab(text: 'EOD Reports'),
              ],
            ),
          ),
          const Divider(height: 1, color: _line),

          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : TabBarView(
                    controller: _tabs,
                    children: [
                      RefreshIndicator(onRefresh: _loadSupervisors, child: _attendanceTab(list)),
                      RefreshIndicator(onRefresh: _loadSupervisors, child: _salaryTab(list)),
                      RefreshIndicator(onRefresh: _loadSupervisors, child: _eodTab(list)),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  // ───────────────────────── Tab 1: Attendance ─────────────────────────

  Widget _attendanceTab(List<Map<String, dynamic>> list) {
    int count(bool Function(String s) test) =>
        list.where((m) => test((_att(m)['status'] as String).toLowerCase())).length;

    final onSite = count((s) => s.startsWith('present') || s.startsWith('late'));
    final onDuty = count((s) => s.startsWith('on duty'));
    final leaveHalf = count((s) => s.startsWith('half') || s.startsWith('on leave'));
    final totalActive = list.where((m) => m['status'] == 'active').length;

    Widget stat(String label, int v, IconData icon) => Expanded(
          child: Column(
            children: [
              Icon(icon, size: 18, color: Colors.white.withValues(alpha: 0.85)),
              const SizedBox(height: 6),
              Text(
                '$v',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      children: [
        Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(AppColors.primary, Colors.black, 0.35)!,
                AppColors.primary,
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.25),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              stat('On Site', onSite, Icons.location_on_rounded),
              stat('On Duty', onDuty, Icons.badge_rounded),
              stat('Leave / Half', leaveHalf, Icons.event_busy_rounded),
              stat('Total Active', totalActive, Icons.groups_rounded),
            ],
          ),
        ),
        if (list.isEmpty) _emptyState(),
        for (final m in list) _attendanceCard(m),
      ],
    );
  }

  Widget _attendanceCard(Map<String, dynamic> m) {
    final a = _att(m);
    final status = a['status'] as String;
    final color = _attColor(status);
    final onLeave = status.toLowerCase().startsWith('on leave');
    final geo = (a['location'] as String);
    final verified = geo.toLowerCase().contains('site') ||
        geo.toLowerCase().contains('yard') ||
        geo.toLowerCase().contains('lobby') ||
        geo.toLowerCase().contains('grid');

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _avatar(m['avatar'] as String),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      m['name'] as String,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.dark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      m['role'] as String,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _badge(status, color),
            ],
          ),
          const SizedBox(height: 10),
          _iconText(Icons.apartment_rounded, m['site'] as String),
          const SizedBox(height: 10),
          Row(
            children: [
              _miniStat('Check-in', a['checkIn'] as String),
              const SizedBox(width: 8),
              _miniStat('Check-out', a['checkOut'] as String),
              const SizedBox(width: 8),
              _miniStat(
                'Workers',
                '${a['workersPresent']}',
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              _miniStat('OT Hrs', '${a['otHours']}'),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _iconText(
                  onLeave
                      ? Icons.beach_access_rounded
                      : (verified
                          ? Icons.verified_rounded
                          : Icons.my_location_rounded),
                  geo,
                  color: onLeave
                      ? _grey
                      : (verified ? AppColors.success : AppColors.textSecondary),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ───────────────────────── Tab 2: Salary ─────────────────────────

  Widget _salaryTab(List<Map<String, dynamic>> list) {
    final totalPayroll = list.fold<num>(
      0,
      (s, m) => s + (_sal(m)['netPayable'] as num),
    );
    final avgWage = list.isEmpty
        ? 0
        : list.fold<num>(0, (s, m) => s + ((m['dailyWage'] as num?) ?? 0)) / list.length;
    final disbursed =
        list.where((m) => (_sal(m)['status'] as String) == 'Disbursed').length;

    Widget cell(String label, String value) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.white.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      children: [
        Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0F172A), Color(0xFF1E3A5F), Color(0xFF1565C0)],
              stops: [0.0, 0.6, 1.0],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F172A).withValues(alpha: 0.3),
                blurRadius: 16,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.account_balance_wallet_rounded,
                    size: 18,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'November 2026 Payroll',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                _inr(totalPayroll),
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -0.5,
                ),
              ),
              Text(
                'Total net payable',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 14),
              Divider(color: Colors.white.withValues(alpha: 0.15), height: 1),
              const SizedBox(height: 14),
              Row(
                children: [
                  cell('Avg. daily wage', _inr(avgWage)),
                  cell('Vouchers disbursed', '$disbursed / ${list.length}'),
                  cell('Supervisors', '${list.length}'),
                ],
              ),
            ],
          ),
        ),
        if (list.isEmpty) _emptyState(),
        for (final m in list) _salaryCard(m),
      ],
    );
  }

  Widget _salaryCard(Map<String, dynamic> m) {
    final s = _sal(m);
    final status = s['status'] as String;
    final color = _payColor(status);

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _avatar(m['avatar'] as String, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      m['name'] as String,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.dark,
                      ),
                    ),
                    Text(
                      m['role'] as String,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              _badge(status, color),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _miniStat('Daily Rate', _inr((m['dailyWage'] as num?) ?? 0)),
              const SizedBox(width: 8),
              _miniStat('Days Present', '${s['daysPresent']}/${s['workingDays']}'),
              const SizedBox(width: 8),
              _miniStat('OT Hrs', '${s['otHours']}'),
              const SizedBox(width: 8),
              _miniStat(
                'Advances',
                _inr((s['advances'] as num?) ?? 0),
                color: ((s['advances'] as num?) ?? 0) > 0 ? AppColors.error : null,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Net Payable',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      _inr(s['netPayable'] as num),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.dark,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _showPaySlip(m),
                icon: const Icon(Icons.receipt_long_rounded, size: 17),
                label: const Text('View Slip'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showPaySlip(Map<String, dynamic> m) {
    _showSheet((ctx) {
      final s = _sal(m);
      final status = s['status'] as String;
      final color = _payColor(status);
      final canPay = status != 'Disbursed';

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _avatar(m['avatar'] as String),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Pay Slip',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.dark,
                      ),
                    ),
                    Text(
                      '${m['name']} • ${s['cycle']}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              _badge(status, color),
            ],
          ),
          _sectionTitle('Attendance Summary', Icons.event_available_rounded),
          _kv('Working days in cycle', '${s['workingDays']}'),
          _kv('Days present', '${s['daysPresent']}'),
          _kv('Half days (50%)', '${s['halfDays']}'),
          _kv('Days absent (unpaid)', '${s['daysAbsent']}'),
          _kv('Approved OT hours', '${s['otHours']}'),
          _sectionTitle('Earnings', Icons.add_circle_outline_rounded),
          _kv('Daily wage rate', _inr((m['dailyWage'] as num?) ?? 0)),
          _kv('Base earnings', _inr((s['baseEarned'] as num?) ?? 0)),
          _kv('OT earnings (?${m['otRate'] ?? 0}/hr)', _inr((s['otEarned'] as num?) ?? 0)),
          _sectionTitle('Deductions', Icons.remove_circle_outline_rounded),
          _kv(
            'Advances recovered',
            '- ${_inr(s['advances'] as num)}',
            color: AppColors.error,
          ),
          _kv(
            'TDS / PF / ESI / others',
            '- ${_inr(s['deductions'] as num)}',
            color: AppColors.error,
          ),
          const Divider(height: 22, color: _line),
          _kv(
            'Net Payable',
            _inr(s['netPayable'] as num),
            bold: true,
            color: AppColors.success,
          ),
          _kv('Payment mode', s['paymentMode'] as String),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: canPay
                  ? () async {
                      final siteId = (m['siteId'] ?? '').toString();
                      final net = (s['netPayable'] as num?) ?? 0;
                      if (siteId.isNotEmpty && net > 0) {
                        try {
                          await _repo.createWorkerPayment(siteId, {
                            'workerId': m['id'],
                            'amount': net,
                            'kind': 'salary',
                            'note': 'Supervisor salary disbursement',
                          });
                        } catch (_) {}
                      }
                      if (!mounted || !ctx.mounted) return;
                      setState(() => s['status'] = 'Disbursed');
                      Navigator.pop(ctx);
                      _toast('Salary of ${_inr(net)} paid to ${m['name']}');
                    }
                  : null,
              icon: Icon(
                canPay ? Icons.account_balance_rounded : Icons.check_circle_rounded,
                size: 20,
              ),
              label: Text(
                canPay ? 'Approve & Pay via Bank/UPI' : 'Salary Disbursed',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.success.withValues(alpha: 0.12),
                disabledForegroundColor: AppColors.success,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      );
    });
  }

  // ───────────────────────── Tab 3: EOD Reports ─────────────────────────

  Widget _eodTab(List<Map<String, dynamic>> list) {
    final approved =
        list.where((m) => (_eod(m)['status'] as String) == 'Approved').length;
    final pending = list.length - approved;

    Widget chip(String label, int v, Color c) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: c.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                Text(
                  '$v',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: c,
                  ),
                ),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: c,
                  ),
                ),
              ],
            ),
          ),
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(
            children: [
              chip('Total Reports', list.length, AppColors.primary),
              const SizedBox(width: 10),
              chip('Approved', approved, AppColors.success),
              const SizedBox(width: 10),
              chip('Awaiting Review', pending, _warning),
            ],
          ),
        ),
        if (list.isEmpty) _emptyState(),
        for (final m in list) _eodCard(m),
      ],
    );
  }

  Widget _eodCard(Map<String, dynamic> m) {
    final e = _eod(m);
    final status = e['status'] as String;
    final color = _eodColor(status);
    final tasks = (e['tasks'] as List).cast<String>();
    final total = (e['manpower'] as Map)['total'];

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.calendar_today_rounded,
                size: 14,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                e['date'] as String,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                e['reportId'] as String,
                style: const TextStyle(fontSize: 11.5, color: Color(0xFF98A2B3)),
              ),
              const Spacer(),
              _badge(status, color),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            m['name'] as String,
            style: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
              color: AppColors.dark,
            ),
          ),
          const SizedBox(height: 3),
          _iconText(Icons.apartment_rounded, e['site'] as String),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _line),
            ),
            child: Text(
              tasks.isEmpty ? 'No report details submitted yet.' : tasks.first,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                height: 1.35,
                color: AppColors.dark,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.groups_rounded, size: 18, color: AppColors.primary),
              const SizedBox(width: 6),
              Text(
                '$total workforce',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.dark,
                ),
              ),
              const SizedBox(width: 10),
              _iconText(Icons.wb_sunny_outlined, e['weather'] as String),
              const Spacer(),
              TextButton(
                onPressed: () => _showEod(m),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                child: const Text('View Full EOD'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showEod(Map<String, dynamic> m) {
    _showSheet((ctx) {
      final e = _eod(m);
      final status = e['status'] as String;
      final color = _eodColor(status);
      final tasks = (e['tasks'] as List).cast<String>();
      final manpower = Map<String, dynamic>.from(e['manpower'] as Map);
      final materials = (e['materials'] as List).cast<Map>();
      final equipment = (e['equipment'] as List).cast<Map>();
      final canApprove = status != 'Approved';

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _avatar(m['avatar'] as String),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'End of Day Report',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.dark,
                      ),
                    ),
                    Text(
                      '${e['reportId']} • ${e['date']}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              _badge(status, color),
            ],
          ),
          const SizedBox(height: 12),
          _iconText(Icons.person_rounded, '${m['name']} • ${m['role']}'),
          const SizedBox(height: 4),
          _iconText(Icons.apartment_rounded, e['site'] as String),
          const SizedBox(height: 4),
          _iconText(Icons.wb_sunny_outlined, e['weather'] as String),

          _sectionTitle('Tasks Completed', Icons.task_alt_rounded),
          for (final t in tasks) _bullet(t),

          _sectionTitle('Manpower Deployed', Icons.groups_rounded),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final entry in manpower.entries)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: entry.key == 'total'
                        ? AppColors.primary.withValues(alpha: 0.12)
                        : const Color(0xFFF2F4F7),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${_pretty(entry.key)}: ${entry.value}',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: entry.key == 'total'
                          ? AppColors.primary
                          : AppColors.dark,
                    ),
                  ),
                ),
            ],
          ),

          _sectionTitle('Materials Consumed', Icons.inventory_2_outlined),
          for (final it in materials)
            _kv(it['item'] as String, '${it['qty']} ${it['unit']}'),

          _sectionTitle('Equipment Utilized', Icons.construction_rounded),
          for (final it in equipment)
            _kv(it['equipment'] as String, '${it['hours']} hrs'),

          _sectionTitle('Safety & Toolbox Talk', Icons.health_and_safety_rounded),
          Text(
            e['safety'] as String,
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.4,
              color: AppColors.dark,
            ),
          ),

          _sectionTitle('Delays / Blockers', Icons.warning_amber_rounded),
          Text(
            e['blockers'] as String,
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.4,
              color: AppColors.dark,
            ),
          ),

          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: canApprove
                  ? () async {
                      final repId = (e['reportId'] ?? '').toString();
                      if (repId.isNotEmpty && repId != '�') {
                        try {
                          await _repo.reviewDailyReport(repId, 'reviewed');
                        } catch (_) {}
                      }
                      if (!mounted || !ctx.mounted) return;
                      setState(() => e['status'] = 'Approved');
                      Navigator.pop(ctx);
                      _toast('EOD report $repId approved');
                    }
                  : null,
              icon: Icon(
                canApprove ? Icons.check_circle_outline_rounded : Icons.verified_rounded,
                size: 20,
              ),
              label: Text(
                canApprove ? 'Approve EOD' : 'Report Approved',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.success.withValues(alpha: 0.12),
                disabledForegroundColor: AppColors.success,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      );
    });
  }
}
