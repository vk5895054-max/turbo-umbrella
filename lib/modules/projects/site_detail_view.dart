import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import 'projects_controller.dart';
import 'site_attendance_tab.dart';
import 'site_cashbook_tab.dart';
import 'site_documents_tab.dart';
import 'site_fleet_tab.dart';
import 'site_inventory_tab.dart';
import 'site_overview_tab.dart';

class SiteDetailView extends StatefulWidget {
  final String siteId;
  final int initialTab;

  const SiteDetailView({
    super.key,
    required this.siteId,
    this.initialTab = 0,
  });

  @override
  State<SiteDetailView> createState() => _SiteDetailViewState();
}

class _SiteDetailViewState extends State<SiteDetailView>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  final _ctrl = Get.find<ProjectsController>();
  bool _dataLoaded = false;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(
      length: 6,
      vsync: this,
      initialIndex: widget.initialTab,
    );
    _loadSiteData();
  }

  Future<void> _loadSiteData() async {
    if (_dataLoaded) return;
    _dataLoaded = true;
    await _ctrl.loadSiteData(widget.siteId);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final site = _ctrl.sites.firstWhereOrNull((s) => s['id'] == widget.siteId);
      if (site == null) {
        return Scaffold(
          appBar: AppBar(title: const Text('Site')),
          body: const Center(child: Text('Site not found')),
        );
      }

      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      (site['name'] ?? 'Site').toString(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                    ),
                  ),
                  Text(
                    '${site['progress'] ?? 0}%',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              Text(
                (site['location'] ?? '').toString(),
                style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
              ),
            ],
          ),
          bottom: TabBar(
            controller: _tabCtrl,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            indicatorColor: AppColors.primary,
            labelColor: AppColors.dark,
            unselectedLabelColor: AppColors.textMuted,
            labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            tabs: const [
              Tab(text: 'Overview'),
              Tab(text: 'Attendance'),
              Tab(text: 'Inventory'),
              Tab(text: 'Fleet'),
              Tab(text: 'Cashbook'),
              Tab(text: 'Documents'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabCtrl,
          children: [
            SiteOverviewTab(
              site: site,
              onSwitchTab: (idx) => _tabCtrl.animateTo(idx),
            ),
            SiteAttendanceTab(site: site),
            SiteInventoryTab(site: site),
            SiteFleetTab(site: site),
            SiteCashbookTab(site: site),
            SiteDocumentsTab(site: site),
          ],
        ),
      );
    });
  }
}
