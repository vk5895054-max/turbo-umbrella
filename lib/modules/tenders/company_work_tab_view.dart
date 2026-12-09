import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../core/constants/app_colors.dart';
import '../tenders/company_work_card.dart';
import '../tenders/create_edit_tender_sheet.dart';
import '../tenders/tender_applications_view.dart';
import '../tenders/tender_controller.dart';

/// Work Tab: Same clean Work screen layout as Subcontractor's Work tab,
/// tailored for Company to post, search, filter, Edit, and review Subcontractor Bids.
class CompanyWorkTabView extends StatelessWidget {
  const CompanyWorkTabView({super.key});

  @override
  Widget build(BuildContext context) {
    final tenderCtrl = Get.find<TenderController>();

    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'work_post_fab',
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => CreateEditTenderSheet.show(),
        icon: const Icon(Icons.add),
        label: const Text('Post Work', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: Obx(() {
        if (tenderCtrl.loading.value) {
          return const Center(child: CircularProgressIndicator(color: AppColors.primary));
        }

        final filtered = tenderCtrl.filteredTenders;

        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: tenderCtrl.loadAll,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              // Search bar
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: TextField(
                  controller: tenderCtrl.searchCtrl,
                  onChanged: (v) => tenderCtrl.searchQuery.value = v,
                  decoration: InputDecoration(
                    hintText: 'Search work packages, civil trades, city...',
                    hintStyle: const TextStyle(fontSize: 13.5, color: AppColors.textMuted),
                    prefixIcon: const Padding(
                      padding: EdgeInsets.all(12),
                      child: HugeIcon(
                        icon: HugeIcons.strokeRoundedSearch01,
                        size: 20,
                        color: AppColors.textSecondary,
                        strokeWidth: 1.8,
                      ),
                    ),
                    suffixIcon: tenderCtrl.searchQuery.value.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              tenderCtrl.searchCtrl.clear();
                              tenderCtrl.searchQuery.value = '';
                            },
                          )
                        : null,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Filter Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _chip(tenderCtrl, 'all', 'All Packages (${tenderCtrl.tenders.length})'),
                    const SizedBox(width: 8),
                    _chip(tenderCtrl, 'open', 'Open (${tenderCtrl.countByFilter('open')})'),
                    const SizedBox(width: 8),
                    _chip(tenderCtrl, 'awarded', 'Awarded (${tenderCtrl.countByFilter('awarded')})'),
                    const SizedBox(width: 8),
                    _chip(tenderCtrl, 'closed', 'Closed (${tenderCtrl.countByFilter('closed')})'),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              if (filtered.isEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      const HugeIcon(
                        icon: HugeIcons.strokeRoundedBriefcase01,
                        size: 46,
                        color: AppColors.textMuted,
                        strokeWidth: 1.6,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'No Work Packages Found',
                        style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: AppColors.dark),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Tap "+ Post Work" to publish a work package for subcontractors.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13.5, color: AppColors.textMuted),
                      ),
                      const SizedBox(height: 14),
                      ElevatedButton.icon(
                        onPressed: () => CreateEditTenderSheet.show(),
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Post Work Package'),
                      ),
                    ],
                  ),
                )
              else
                ...filtered.map((t) {
                  final id = (t['id'] ?? '').toString();
                  final title = (t['title'] ?? 'Tender').toString();
                  final status = (t['status'] ?? 'open').toString();
                  return CompanyWorkCard(
                    tender: t,
                    onEdit: () => CreateEditTenderSheet.show(initialTender: t),
                    onViewBids: () => Get.to(
                      () => TenderApplicationsView(
                        tenderId: id,
                        tenderTitle: title,
                        tenderStatus: status,
                      ),
                    ),
                    onCloseTender: () => tenderCtrl.closeTender(id),
                    onCancelTender: () => tenderCtrl.cancelTender(id),
                  );
                }),
            ],
          ),
        );
      }),
    );
  }

  Widget _chip(TenderController ctrl, String value, String label) {
    final selected = ctrl.statusFilter.value == value;
    return GestureDetector(
      onTap: () => ctrl.statusFilter.value = value,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? AppColors.primary : AppColors.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
