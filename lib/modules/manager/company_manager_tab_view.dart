import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import '../feed/create_feed_post_sheet.dart';
import '../profile/company_profile_form_view.dart';
import '../tenders/create_edit_tender_sheet.dart';
import '../tenders/tender_applications_view.dart';
import '../tenders/tender_controller.dart';
import 'supervisor_management_view.dart';

class CompanyManagerTabView extends StatelessWidget {
  final VoidCallback onNavigateToWork;

  const CompanyManagerTabView({
    super.key,
    required this.onNavigateToWork,
  });

  @override
  Widget build(BuildContext context) {
    final tenderCtrl = Get.find<TenderController>();

    return Obx(() {
      final totalTenders = tenderCtrl.tenders.length;
      final openCount = tenderCtrl.countByFilter('open');
      final awardedCount = tenderCtrl.countByFilter('awarded');
      final closedCount = tenderCtrl.countByFilter('closed');
      final totalBids = tenderCtrl.totalBidsCount;
      final awardRate = totalTenders > 0 ? ((awardedCount / totalTenders) * 100).round() : 0;

      return RefreshIndicator(
        color: AppColors.primary,
        onRefresh: tenderCtrl.loadAll,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Header row matching Subcontractor Manager Hub
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Manager Hub',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.dark,
                        letterSpacing: -0.3,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Tenders, subcontractor bids & site operations',
                      style: TextStyle(fontSize: 13.5, color: AppColors.textSecondary),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.successSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.bolt_rounded, size: 13, color: AppColors.success),
                      SizedBox(width: 3),
                      Text(
                        'Live',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppColors.success),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // 4 Manager Hub Cards
            LayoutBuilder(
              builder: (_, constraints) {
                final cardWidth = constraints.maxWidth < 340
                    ? constraints.maxWidth
                    : (constraints.maxWidth - 12) / 2;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: cardWidth,
                      child: _hubCard(
                        title: 'Tender Bids',
                        subtitle: 'Review proposals',
                        imageAsset: 'assets/manager/applicants.png',
                        badgeText: '$totalBids Total',
                        badgeColor: const Color(0xFF175CD3),
                        onTap: () {
                          if (tenderCtrl.tenders.isEmpty) {
                            onNavigateToWork();
                            return;
                          }
                          final first = tenderCtrl.tenders.first;
                          Get.to(
                            () => TenderApplicationsView(
                              tenderId: (first['id'] ?? '').toString(),
                              tenderTitle: (first['title'] ?? 'Tender').toString(),
                              tenderStatus: (first['status'] ?? 'open').toString(),
                            ),
                          );
                        },
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: _hubCard(
                        title: 'Supervisor',
                        subtitle: 'Attendance, salary & DPR',
                        imageAsset: 'assets/manager/supervisor.png',
                        badgeText: 'Manage Staff',
                        badgeColor: const Color(0xFF079455),
                        onTap: () => Get.to(() => const SupervisorManagementView()),
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: _hubCard(
                        title: 'Post Work',
                        subtitle: 'Publish new tender',
                        imageAsset: 'assets/manager/jobpost.png',
                        badgeText: 'Create',
                        badgeColor: const Color(0xFFF79009),
                        onTap: () => CreateEditTenderSheet.show(),
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: _hubCard(
                        title: 'Feed Post',
                        subtitle: 'Share site update',
                        imageAsset: 'assets/manager/companyProj.png',
                        badgeText: 'Publish',
                        badgeColor: AppColors.primary,
                        onTap: () => CreateFeedPostSheet.show(),
                      ),
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 24),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Tender Performance',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.dark),
                ),
                Text(
                  'Realtime insights',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 12),

            LayoutBuilder(
              builder: (_, constraints) {
                final cardWidth = constraints.maxWidth < 340
                    ? constraints.maxWidth
                    : (constraints.maxWidth - 12) / 2;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: cardWidth,
                      child: _metricCard(
                        label: 'Award Rate',
                        value: '$awardRate%',
                        subtext: '$awardedCount awarded tenders',
                        icon: Icons.check_circle_rounded,
                        color: AppColors.success,
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: _metricCard(
                        label: 'Open Packages',
                        value: '$openCount',
                        subtext: '$closedCount closed / completed',
                        icon: Icons.work_history_rounded,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 16),
            // Company verification & quick profile tile
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: AppColors.successSoft,
                    child: Icon(Icons.verified_user_rounded, color: AppColors.success),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tenderCtrl.profile.value?['name']?.toString() ?? 'Company Profile',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.dark),
                        ),
                        const Text(
                          'Auto-approved for tender creation & contractor hiring',
                          style: TextStyle(fontSize: 12.5, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => Get.to(
                      () => CompanyProfileFormView(
                        profile: tenderCtrl.profile.value,
                        isInitialSetup: false,
                      ),
                    ),
                    child: const Text('Edit Profile', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _hubCard({
    required String title,
    required String subtitle,
    required String imageAsset,
    required String badgeText,
    required Color badgeColor,
    required VoidCallback onTap,
  }) {
    final Color dark = Color.lerp(badgeColor, Colors.black, 0.45)!;
    final Color mid = Color.lerp(badgeColor, Colors.black, 0.2)!;

    return Container(
      height: 146,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: dark.withValues(alpha: 0.22),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [dark, mid, badgeColor],
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (rect) => const LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Color(0x00000000),
                      Color(0x55000000),
                      Color(0xFF000000),
                    ],
                  ).createShader(rect),
                  child: Image.asset(
                    imageAsset,
                    fit: BoxFit.cover,
                    alignment: Alignment.centerRight,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        badgeText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _metricCard({
    required String label,
    required String value,
    required String subtext,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: color)),
          const SizedBox(height: 2),
          Text(subtext, style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
        ],
      ),
    );
  }
}
