import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';

/// Supervisor Operations Hub
/// lib/screens/company/supervisor_management_screen.dart
///
/// Tabs: Attendance & Muster â€¢ Salary & Wage Payouts â€¢ EOD / DPR Reports
/// Uses local dummy data (6 records) matching the spec JSON.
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

  static const _siteFilters = [
    'All Sites',
    'Prestige Tower B',
    'Infyle Logistics Park',
    'Brigade Tech Zone',
    'Godrej Horizon',
  ];

  late final TabController _tabs;
  final _searchCtrl = TextEditingController();
  String _query = '';
  String _siteFilter = 'All Sites';
  late final List<Map<String, dynamic>> _all;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    _all = _buildSupervisors();
  }

  @override
  void dispose() {
    _tabs.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  // â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€ helpers â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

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

  /// Indian digit grouping: 1234567 -> â‚¹12,34,567
  String _inr(num v) {
    final s = v.round().toString();
    if (s.length <= 3) return 'â‚¹$s';
    final last3 = s.substring(s.length - 3);
    var rest = s.substring(0, s.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    return 'â‚¹${parts.join(',')},$last3';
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

  // â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€ shared widgets â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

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

  // â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€ build â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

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
              'Attendance â€¢ Salary â€¢ EOD Reports',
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
            child: TabBarView(
              controller: _tabs,
              children: [
                _attendanceTab(list),
                _salaryTab(list),
                _eodTab(list),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€ Tab 1: Attendance â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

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

  // â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€ Tab 2: Salary â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  Widget _salaryTab(List<Map<String, dynamic>> list) {
    final totalPayroll = list.fold<num>(
      0,
      (s, m) => s + (_sal(m)['netPayable'] as num),
    );
    final avgWage = list.isEmpty
        ? 0
        : list.fold<num>(0, (s, m) => s + (m['dailyWage'] as num)) / list.length;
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
              _miniStat('Daily Rate', _inr(m['dailyWage'] as num)),
              const SizedBox(width: 8),
              _miniStat('Days Present', '${s['daysPresent']}/${s['workingDays']}'),
              const SizedBox(width: 8),
              _miniStat('OT Hrs', '${s['otHours']}'),
              const SizedBox(width: 8),
              _miniStat(
                'Advances',
                _inr(s['advances'] as num),
                color: (s['advances'] as num) > 0 ? AppColors.error : null,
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
                      '${m['name']} â€¢ ${s['cycle']}',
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
          _kv('Daily wage rate', _inr(m['dailyWage'] as num)),
          _kv('Base earnings', _inr(s['baseEarned'] as num)),
          _kv('OT earnings (â‚¹${m['otRate']}/hr)', _inr(s['otEarned'] as num)),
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
                  ? () {
                      setState(() => s['status'] = 'Disbursed');
                      Navigator.pop(ctx);
                      _toast('Salary of ${_inr(s['netPayable'] as num)} paid to ${m['name']}');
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

  // â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€ Tab 3: EOD Reports â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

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
              tasks.first,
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
                      '${e['reportId']} â€¢ ${e['date']}',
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
          _iconText(Icons.person_rounded, '${m['name']} â€¢ ${m['role']}'),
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
                  ? () {
                      setState(() => e['status'] = 'Approved');
                      Navigator.pop(ctx);
                      _toast('EOD report ${e['reportId']} approved');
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

  // â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€ dummy data â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  List<Map<String, dynamic>> _buildSupervisors() {
    return <Map<String, dynamic>>[
      {
        'id': 'SUP-001',
        'name': 'Rajesh V. Verma',
        'role': 'Senior Civil & Structural Lead',
        'site': 'Prestige Tower B (Bengaluru)',
        'phone': '+91 98765 43210',
        'experience': '8 Years',
        'avatar': 'assets/manager/supervisor.png',
        'status': 'active',
        'baseMonthlySalary': 42000,
        'dailyWage': 1615,
        'otRate': 202,
        'activeSiteWorkforce': 42,
        'attendance': {
          'date': '2026-11-30',
          'checkIn': '07:55 AM',
          'checkOut': '05:30 PM',
          'status': 'Present',
          'otHours': 1.5,
          'location': '12.9279Â° N, 77.6761Â° E (Within Site Perimeter)',
          'workersPresent': 42,
        },
        'salary': {
          'cycle': 'November 2026',
          'workingDays': 26,
          'daysPresent': 25,
          'halfDays': 0,
          'daysAbsent': 1,
          'otHours': 16.5,
          'baseEarned': 40375,
          'otEarned': 3333,
          'advances': 5000,
          'deductions': 1200,
          'netPayable': 37508,
          'status': 'Approved',
          'paymentMode': 'NEFT (HDFC000182749)',
        },
        'eodReport': {
          'reportId': 'EOD-20261130-001',
          'date': '2026-11-30',
          'site': 'Prestige Tower B, Floor 8',
          'weather': 'Sunny / 28Â°C',
          'tasks': [
            'Completed 450 sq.ft of 200mm solid concrete block masonry on Floor 8 West Wing.',
            'Internal 1:4 cement sand plastering completed for Units 801 and 802 (320 sq.m).',
            'Electrical conduit grooving & GI box embedding verified by MEP consultant.',
          ],
          'manpower': {
            'total': 42,
            'masons': 14,
            'helpers': 20,
            'barBenders': 4,
            'electricians': 4,
          },
          'materials': [
            {'item': 'OPC 53 Grade Cement', 'qty': 48, 'unit': 'bags'},
            {'item': 'Manufactured Sand (M-Sand)', 'qty': 1.5, 'unit': 'brass'},
            {'item': '200mm Solid Concrete Blocks', 'qty': 650, 'unit': 'pieces'},
          ],
          'equipment': [
            {'equipment': 'Passenger & Material Hoist', 'hours': 6.5},
            {'equipment': 'Concrete Pan Mixer', 'hours': 4.0},
          ],
          'safety':
              'Zero accidents. Morning toolbox talk conducted on edge protection & safety harnesses at 08:15 AM.',
          'blockers':
              'Minor delay of 40 mins due to 3-phase power tripping at 11:30 AM.',
          'status': 'Approved',
        },
      },
      {
        'id': 'SUP-002',
        'name': 'Anand Kulkarni',
        'role': 'Concrete & Shuttering In-charge',
        'site': 'Infyle Logistics Park (Hyderabad)',
        'phone': '+91 98123 45678',
        'experience': '6 Years',
        'avatar': 'assets/manager/supervisor.png',
        'status': 'active',
        'baseMonthlySalary': 38000,
        'dailyWage': 1461,
        'otRate': 182,
        'activeSiteWorkforce': 35,
        'attendance': {
          'date': '2026-11-30',
          'checkIn': '08:05 AM',
          'checkOut': 'Active on site',
          'status': 'Present',
          'otHours': 0.0,
          'location': '17.3850Â° N, 78.4867Â° E (Site Main Gate)',
          'workersPresent': 35,
        },
        'salary': {
          'cycle': 'November 2026',
          'workingDays': 26,
          'daysPresent': 24,
          'halfDays': 0,
          'daysAbsent': 2,
          'otHours': 12.0,
          'baseEarned': 35064,
          'otEarned': 2184,
          'advances': 4000,
          'deductions': 1000,
          'netPayable': 32248,
          'status': 'Pending Approval',
          'paymentMode': 'Direct Bank Transfer',
        },
        'eodReport': {
          'reportId': 'EOD-20261130-002',
          'date': '2026-11-30',
          'site': 'Warehouse Section B - Grade Slab',
          'weather': 'Humid / 31Â°C',
          'tasks': [
            'Erection of 12mm waterproof plywood formwork for plinth tie beams Grid 4 to 9.',
            'Application of shuttering oil and leveling checking with auto-level instrument.',
            'Pre-pour checklist cleared with client QA/QC inspector.',
          ],
          'manpower': {
            'total': 35,
            'carpenters': 12,
            'helpers': 18,
            'barBenders': 5,
          },
          'materials': [
            {'item': 'Waterproof Shuttering Ply (12mm)', 'qty': 42, 'unit': 'sheets'},
            {'item': 'Formwork Tie Rods & Clamps', 'qty': 120, 'unit': 'sets'},
            {'item': 'Shuttering Release Oil', 'qty': 35, 'unit': 'litres'},
          ],
          'equipment': [
            {'equipment': 'Mobile Tower Scaffolding', 'hours': 8.0},
          ],
          'safety':
              'All carpenters wore safety helmets, safety shoes, and gloves. Scaffolding tagged green.',
          'blockers':
              'None. Ready for M25 concrete casting tomorrow morning at 07:00 AM.',
          'status': 'Submitted',
        },
      },
      {
        'id': 'SUP-003',
        'name': 'Vikram Singh Rathore',
        'role': 'Masonry & Finishing In-charge',
        'site': 'Prestige Tower B (Bengaluru)',
        'phone': '+91 97654 32109',
        'experience': '5 Years',
        'avatar': 'assets/manager/supervisor.png',
        'status': 'active',
        'baseMonthlySalary': 35000,
        'dailyWage': 1346,
        'otRate': 168,
        'activeSiteWorkforce': 28,
        'attendance': {
          'date': '2026-11-30',
          'checkIn': '08:35 AM',
          'checkOut': '05:45 PM',
          'status': 'Late (35 mins)',
          'otHours': 0.5,
          'location': '12.9281Â° N, 77.6759Â° E (Tower B Lobby)',
          'workersPresent': 28,
        },
        'salary': {
          'cycle': 'November 2026',
          'workingDays': 26,
          'daysPresent': 23,
          'halfDays': 1,
          'daysAbsent': 2,
          'otHours': 8.0,
          'baseEarned': 31631,
          'otEarned': 1344,
          'advances': 3000,
          'deductions': 800,
          'netPayable': 29175,
          'status': 'Approved',
          'paymentMode': 'UPI Payout',
        },
        'eodReport': {
          'reportId': 'EOD-20261129-003',
          'date': '2026-11-29',
          'site': 'Prestige Tower B, Floors 4 to 6 Staircases',
          'weather': 'Partly Cloudy / 26Â°C',
          'tasks': [
            'External balcony parapet wall plastering with waterproofing compound admixture.',
            'Staircase railing MS anchor baseplates grouting with non-shrink grout.',
            'Curing ponding test for floor 5 sunken slab toilets.',
          ],
          'manpower': {
            'total': 28,
            'masons': 10,
            'helpers': 14,
            'welders': 4,
          },
          'materials': [
            {'item': 'Fosroc GP2 Non-Shrink Grout', 'qty': 12, 'unit': 'bags'},
            {'item': 'Integral Waterproofing Liquid', 'qty': 20, 'unit': 'litres'},
            {'item': 'River Sand (Washed)', 'qty': 1.0, 'unit': 'brass'},
          ],
          'equipment': [
            {'equipment': 'Portable Welding Machine (250A)', 'hours': 5.5},
          ],
          'safety':
              'Hot work permit issued for baseplate welding. Fire extinguisher placed on site.',
          'blockers':
              'Water pressure low on 6th floor line from 02:00 PM to 03:30 PM.',
          'status': 'Approved',
        },
      },
      {
        'id': 'SUP-004',
        'name': 'Mohammed Farooq',
        'role': 'MEP & Electrical Works Lead',
        'site': 'Brigade Tech Zone (Bengaluru)',
        'phone': '+91 98451 23987',
        'experience': '7 Years',
        'avatar': 'assets/manager/supervisor.png',
        'status': 'active',
        'baseMonthlySalary': 40000,
        'dailyWage': 1538,
        'otRate': 192,
        'activeSiteWorkforce': 18,
        'attendance': {
          'date': '2026-11-30',
          'checkIn': '08:00 AM',
          'checkOut': 'Active on site',
          'status': 'On Duty (Inspection)',
          'otHours': 2.0,
          'location': '12.9845Â° N, 77.7291Â° E (Server Hall Grid C)',
          'workersPresent': 18,
        },
        'salary': {
          'cycle': 'November 2026',
          'workingDays': 26,
          'daysPresent': 26,
          'halfDays': 0,
          'daysAbsent': 0,
          'otHours': 20.0,
          'baseEarned': 40000,
          'otEarned': 3840,
          'advances': 0,
          'deductions': 1200,
          'netPayable': 42640,
          'status': 'Disbursed',
          'paymentMode': 'NEFT (SBI00049281)',
        },
        'eodReport': {
          'reportId': 'EOD-20261130-004',
          'date': '2026-11-30',
          'site': 'Brigade Tech Zone - 2nd Floor Data Center',
          'weather': 'Indoor Air Conditioned / 24Â°C',
          'tasks': [
            'Installed 180 meters of perforated GI cable trays (300mm x 50mm) on ceiling trapeze hangers.',
            'Earthing strip interconnection using 25x3mm copper flats with exothermically welded joints.',
            'Insulation resistance (Megger) test conducted on primary feeder cables (Result: >1000 MÎ©).',
          ],
          'manpower': {
            'total': 18,
            'electricians': 8,
            'helpers': 8,
            'safetySupervisor': 2,
          },
          'materials': [
            {'item': 'Perforated GI Cable Tray (300mm)', 'qty': 60, 'unit': 'meters'},
            {'item': 'Copper Earthing Strip (25x3mm)', 'qty': 45, 'unit': 'meters'},
            {'item': 'M10 Threaded Rods & Drop-in Anchors', 'qty': 80, 'unit': 'sets'},
          ],
          'equipment': [
            {'equipment': 'Scissor Lift (Electric)', 'hours': 7.0},
            {'equipment': 'Digital Megger Tester', 'hours': 3.0},
          ],
          'safety':
              'Lockout/Tagout (LOTO) protocols strictly followed for sub-station switchgear.',
          'blockers': 'None. Project is 2 days ahead of master schedule.',
          'status': 'Approved',
        },
      },
      {
        'id': 'SUP-005',
        'name': 'Pradeep Jena',
        'role': 'Rebar & Bar Bending In-charge',
        'site': 'Infyle Logistics Park (Hyderabad)',
        'phone': '+91 99371 88234',
        'experience': '4 Years',
        'avatar': 'assets/manager/supervisor.png',
        'status': 'active',
        'baseMonthlySalary': 32000,
        'dailyWage': 1230,
        'otRate': 154,
        'activeSiteWorkforce': 22,
        'attendance': {
          'date': '2026-11-30',
          'checkIn': '08:00 AM',
          'checkOut': '01:00 PM',
          'status': 'Half Day',
          'otHours': 0.0,
          'location': '17.3855Â° N, 78.4870Â° E (Rebar Yard)',
          'workersPresent': 22,
        },
        'salary': {
          'cycle': 'November 2026',
          'workingDays': 26,
          'daysPresent': 21,
          'halfDays': 2,
          'daysAbsent': 3,
          'otHours': 6.0,
          'baseEarned': 27060,
          'otEarned': 924,
          'advances': 6000,
          'deductions': 500,
          'netPayable': 21484,
          'status': 'Pending Approval',
          'paymentMode': 'Direct Bank Transfer',
        },
        'eodReport': {
          'reportId': 'EOD-20261128-005',
          'date': '2026-11-28',
          'site': 'Rebar Fabrication Yard - Block C Columns',
          'weather': 'Dry / 32Â°C',
          'tasks': [
            'Cut and bend 4.2 metric tonnes of 20mm & 16mm TMT Fe550D rebar per Bar Bending Schedule (BBS).',
            'Prefabricated 16 column cage units (size: 450mm x 600mm, height: 4.8m).',
            'Tied stirrups with 8mm rings at 100mm c/c spacing using double annealed binding wire.',
          ],
          'manpower': {
            'total': 22,
            'barBenders': 14,
            'helpers': 8,
          },
          'materials': [
            {'item': 'TMT Rebar Fe550D (20mm)', 'qty': 2.4, 'unit': 'tonnes'},
            {'item': 'TMT Rebar Fe550D (16mm)', 'qty': 1.8, 'unit': 'tonnes'},
            {'item': 'GI Binding Wire (18 Gauge)', 'qty': 45, 'unit': 'kg'},
          ],
          'equipment': [
            {'equipment': 'Automatic Rebar Bending Machine', 'hours': 6.5},
            {'equipment': 'Rebar Cutting Machine', 'hours': 5.0},
          ],
          'safety':
              'Mandatory cut-resistant gloves & face shields worn during rebar shearing.',
          'blockers':
              'Bending machine motor belt replaced after minor wear; 20 min downtime.',
          'status': 'Approved',
        },
      },
      {
        'id': 'SUP-006',
        'name': 'Dinesh Chandra Pal',
        'role': 'Site Safety & Quality Inspector',
        'site': 'Godrej Horizon High-Rise (Pune)',
        'phone': '+91 98230 45612',
        'experience': '9 Years',
        'avatar': 'assets/manager/supervisor.png',
        'status': 'on_leave',
        'baseMonthlySalary': 45000,
        'dailyWage': 1730,
        'otRate': 216,
        'activeSiteWorkforce': 0,
        'attendance': {
          'date': '2026-11-30',
          'checkIn': 'â€”',
          'checkOut': 'â€”',
          'status': 'On Leave',
          'otHours': 0.0,
          'location': 'Authorized Leave (Annual Leave)',
          'workersPresent': 0,
        },
        'salary': {
          'cycle': 'November 2026',
          'workingDays': 26,
          'daysPresent': 20,
          'halfDays': 0,
          'daysAbsent': 6,
          'otHours': 4.0,
          'baseEarned': 34600,
          'otEarned': 864,
          'advances': 2000,
          'deductions': 1500,
          'netPayable': 31964,
          'status': 'Approved',
          'paymentMode': 'NEFT (ICIC0002819)',
        },
        'eodReport': {
          'reportId': 'EOD-20261126-006',
          'date': '2026-11-26',
          'site': 'Godrej Horizon - Site-wide Safety Audit',
          'weather': 'Moderate / 25Â°C',
          'tasks': [
            'Comprehensive safety audit conducted across all 14 active building floors and basement.',
            'Inspected 120 perimeter safety net anchors and safety harness lifeline ropes.',
            'Conducted testing of earthing resistance across all site electrical distribution boards.',
          ],
          'manpower': {
            'total': 120,
            'auditedSupervisors': 6,
            'safetyStewards': 4,
          },
          'materials': [
            {'item': 'Caution / Danger Barricade Tape', 'qty': 4, 'unit': 'rolls'},
            {'item': 'Safety Signage Boards (IS 9457)', 'qty': 18, 'unit': 'pieces'},
          ],
          'equipment': [
            {'equipment': 'Digital Earth Resistance Tester', 'hours': 4.0},
          ],
          'safety':
              'Issued 2 safety improvement notices for missing toe-boards on 11th floor staging.',
          'blockers':
              'None. Both non-conformances resolved and verified within 2 hours.',
          'status': 'Approved',
        },
      },
    ];
  }
}
