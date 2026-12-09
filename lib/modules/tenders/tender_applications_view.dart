import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import 'tender_controller.dart';

class TenderApplicationsView extends StatefulWidget {
  final String tenderId;
  final String tenderTitle;
  final String tenderStatus;

  const TenderApplicationsView({
    super.key,
    required this.tenderId,
    required this.tenderTitle,
    required this.tenderStatus,
  });

  @override
  State<TenderApplicationsView> createState() => _TenderApplicationsViewState();
}

class _TenderApplicationsViewState extends State<TenderApplicationsView> {
  final _controller = Get.find<TenderController>();

  @override
  void initState() {
    super.initState();
    _controller.loadApplicationsForTender(widget.tenderId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Subcontractor Bids',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            Text(
              widget.tenderTitle,
              style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
      body: Obx(() {
        if (_controller.appsLoading.value) {
          return const Center(child: CircularProgressIndicator(color: AppColors.primary));
        }

        final allApps = _controller.tenderApps;
        final apps = _controller.filteredApplications;

        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => _controller.loadApplicationsForTender(widget.tenderId),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _chip('all', 'All (${allApps.length})'),
                    const SizedBox(width: 8),
                    _chip('pending', 'Pending'),
                    const SizedBox(width: 8),
                    _chip('shortlisted', 'Shortlisted'),
                    const SizedBox(width: 8),
                    _chip('accepted', 'Awarded'),
                    const SizedBox(width: 8),
                    _chip('rejected', 'Rejected'),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (apps.isEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Column(
                    children: [
                      Icon(Icons.assignment_ind_outlined, size: 44, color: AppColors.textMuted),
                      SizedBox(height: 10),
                      Text(
                        'No Bids in This Category',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Subcontractor proposals for this tender will appear here.',
                        style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              else
                ...apps.map(_bidCard),
            ],
          ),
        );
      }),
    );
  }

  Widget _chip(String value, String label) {
    final selected = _controller.appFilter.value == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: AppColors.primary,
      backgroundColor: Colors.white,
      labelStyle: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: selected ? Colors.white : AppColors.textSecondary,
      ),
      onSelected: (_) => _controller.appFilter.value = value,
    );
  }

  Widget _bidCard(Map<String, dynamic> app) {
    final appId = (app['id'] ?? '').toString();
    final sub = app['subcontractor'] is Map ? app['subcontractor'] as Map : {};
    final subName = (sub['name'] ?? sub['companyName'] ?? app['contactPerson'] ?? 'Subcontractor').toString();
    final city = (sub['city'] ?? '').toString();
    final phone = (app['contactPhone'] ?? sub['contactPhone'] ?? '').toString();
    final status = (app['status'] ?? 'pending').toString().toLowerCase();
    final quoted = num.tryParse((app['quotedAmount'] ?? '0').toString())?.toInt() ?? 0;
    final days = app['proposedDurationDays']?.toString() ?? '-';
    final workers = app['workersAvailable']?.toString() ?? app['teamStrength']?.toString() ?? '-';
    final note = (app['coverNote'] ?? app['previousWork'] ?? '').toString();

    final isAwarded = status == 'accepted' || status == 'awarded';
    final canAct = !isAwarded && status != 'withdrawn' && widget.tenderStatus.toLowerCase() != 'awarded';

    final badgeBg = switch (status) {
      'accepted' || 'awarded' => AppColors.successSoft,
      'shortlisted' => AppColors.warningSoft,
      'rejected' => AppColors.errorSoft,
      _ => AppColors.infoSoft,
    };
    final badgeFg = switch (status) {
      'accepted' || 'awarded' => AppColors.success,
      'shortlisted' => AppColors.warning,
      'rejected' => AppColors.error,
      _ => AppColors.info,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isAwarded ? AppColors.success.withValues(alpha: 0.45) : AppColors.border,
          width: isAwarded ? 1.5 : 1,
        ),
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
                      subName,
                      style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: AppColors.dark),
                    ),
                    if (city.isNotEmpty || phone.isNotEmpty)
                      Text(
                        [city, phone].where((e) => e.isNotEmpty).join(' • '),
                        style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted),
                      ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: badgeBg, borderRadius: BorderRadius.circular(20)),
                child: Text(
                  status.toUpperCase(),
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: badgeFg),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              _stat('Quote', '₹$quoted'),
              _stat('Duration', '$days days'),
              _stat('Workforce', workers),
            ],
          ),
          if (note.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              note,
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.35),
            ),
          ],
          if (canAct) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (status != 'rejected')
                    OutlinedButton(
                      onPressed: () => _controller.updateBidStatus(
                        tenderId: widget.tenderId,
                        applicationId: appId,
                        status: 'rejected',
                      ),
                      style: OutlinedButton.styleFrom(foregroundColor: AppColors.error),
                      child: const Text('Reject'),
                    ),
                  if (status == 'pending')
                    OutlinedButton(
                      onPressed: () => _controller.updateBidStatus(
                        tenderId: widget.tenderId,
                        applicationId: appId,
                        status: 'shortlisted',
                      ),
                      style: OutlinedButton.styleFrom(foregroundColor: AppColors.warning),
                      child: const Text('Shortlist'),
                    ),
                  ElevatedButton(
                    onPressed: () => Get.defaultDialog(
                      title: 'Award Tender?',
                      middleText: 'Award "${widget.tenderTitle}" to $subName? Other pending bids will be rejected.',
                      textConfirm: 'Award',
                      textCancel: 'Cancel',
                      confirmTextColor: Colors.white,
                      buttonColor: AppColors.success,
                      onConfirm: () {
                        Get.back();
                        _controller.awardTenderBid(
                          tenderId: widget.tenderId,
                          applicationId: appId,
                          subcontractorName: subName,
                        );
                      },
                    ),
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
                    child: const Text('Award Tender'),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _stat(String k, String v) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$k: $v',
        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
      ),
    );
  }
}
