import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../core/constants/app_colors.dart';

/// Shared Company Work Package / Tender Card rendered in Home and Work tabs.
/// Unlike Subcontractor cards ("Apply"), Company cards provide "Edit" & "View Bids".
class CompanyWorkCard extends StatelessWidget {
  final Map<String, dynamic> tender;
  final VoidCallback onEdit;
  final VoidCallback onViewBids;
  final VoidCallback? onCloseTender;
  final VoidCallback? onCancelTender;

  const CompanyWorkCard({
    super.key,
    required this.tender,
    required this.onEdit,
    required this.onViewBids,
    this.onCloseTender,
    this.onCancelTender,
  });

  String _formatBudget(dynamic amount) {
    if (amount == null) return '₹0';
    final n = num.tryParse(amount.toString()) ?? 0;
    if (n >= 10000000) {
      final cr = n / 10000000;
      return '₹${cr.toStringAsFixed(cr.truncateToDouble() == cr ? 0 : 2)} Cr';
    } else if (n >= 100000) {
      final l = n / 100000;
      return '₹${l.toStringAsFixed(l.truncateToDouble() == l ? 0 : 1)} Lakh';
    } else if (n >= 1000) {
      final k = n / 1000;
      return '₹${k.toStringAsFixed(0)}k';
    }
    return '₹${n.toInt()}';
  }

  String _formatDate(dynamic dateStr) {
    if (dateStr == null) return '';
    final d = DateTime.tryParse(dateStr.toString());
    if (d == null) return dateStr.toString();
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

  @override
  Widget build(BuildContext context) {
    final title = (tender['title'] ?? 'Civil Work Package').toString();
    final description = (tender['description'] ?? '').toString();
    final status = (tender['status'] ?? 'open').toString().toLowerCase();

    final company = tender['company'] is Map
        ? Map<String, dynamic>.from(tender['company'] as Map)
        : <String, dynamic>{};
    final companyName = (company['name'] ?? 'Your Company').toString();

    final site = tender['site'] is Map
        ? Map<String, dynamic>.from(tender['site'] as Map)
        : <String, dynamic>{};
    final siteStr = [site['name'], site['city'], site['state']]
        .where((e) => e != null && e.toString().trim().isNotEmpty)
        .join(', ');

    final bMin = tender['budgetMin'];
    final bMax = tender['budgetMax'];
    final hasBudget = bMin != null || bMax != null;
    final budgetText = hasBudget
        ? '${_formatBudget(bMin ?? 0)} - ${_formatBudget(bMax ?? bMin ?? 0)}'
        : null;

    final durationDays = tender['durationDays'];
    final deadline = _formatDate(tender['applicationDeadline']);
    final roles = (tender['roles'] as List?) ?? const [];
    final bidCount = (tender['applicationCount'] as num?)?.toInt() ?? 0;

    final statusBg = switch (status) {
      'open' || 'applications_received' => AppColors.successSoft,
      'awarded' || 'in_progress' => AppColors.warningSoft,
      'closed' || 'cancelled' => const Color(0xFFF3F4F6),
      _ => AppColors.infoSoft,
    };
    final statusFg = switch (status) {
      'open' || 'applications_received' => AppColors.success,
      'awarded' || 'in_progress' => AppColors.warning,
      'closed' || 'cancelled' => AppColors.textSecondary,
      _ => AppColors.info,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(color: Color(0x06000000), blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Avatar, Company, Status Pill + Menu
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.primarySoft,
                  child: const HugeIcon(
                    icon: HugeIcons.strokeRoundedBuilding02,
                    size: 18,
                    color: AppColors.primary,
                    strokeWidth: 1.8,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        companyName,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.dark,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (siteStr.isNotEmpty)
                        Text(
                          siteStr,
                          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(8)),
                  child: Text(
                    status.toUpperCase(),
                    style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: statusFg),
                  ),
                ),
                if ((status == 'open' || status == 'draft' || status == 'applications_received') &&
                    (onCloseTender != null || onCancelTender != null))
                  PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
                    onSelected: (v) {
                      if (v == 'close') onCloseTender?.call();
                      if (v == 'cancel') onCancelTender?.call();
                    },
                    itemBuilder: (_) => [
                      if (onCloseTender != null)
                        const PopupMenuItem(value: 'close', child: Text('Close Work Post')),
                      if (onCancelTender != null)
                        const PopupMenuItem(value: 'cancel', child: Text('Cancel Work Post')),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // Title & Description
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.dark,
              ),
            ),
            if (description.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.35,
                ),
              ),
            ],
            const SizedBox(height: 10),

            // Budget / Duration / Deadline strip
            if (budgetText != null || durationDays != null || deadline.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    if (budgetText != null)
                      Text(
                        budgetText,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.success,
                        ),
                      ),
                    if (durationDays != null)
                      Text(
                        '$durationDays days',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    if (deadline.isNotEmpty)
                      Text(
                        'Deadline: $deadline',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.error,
                        ),
                      ),
                  ],
                ),
              ),

            if (roles.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: roles.map((r) {
                  if (r is! Map) return const SizedBox.shrink();
                  final trade = (r['trade'] ?? 'Worker').toString();
                  final count = (r['workersRequired'] ?? 0).toString();
                  final wage = r['wagePerDay'];
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppColors.primaryBorder),
                    ),
                    child: Text(
                      wage != null ? '$trade: $count (₹$wage/d)' : '$trade: $count',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],

            const Divider(height: 22, color: AppColors.border),

            // Footer: Bids count + Edit (replaces Apply) + View Bids
            Row(
              children: [
                Expanded(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: onViewBids,
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const HugeIcon(
                              icon: HugeIcons.strokeRoundedUserMultiple,
                              size: 16,
                              color: AppColors.textSecondary,
                              strokeWidth: 1.8,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                '$bidCount proposals',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: onViewBids,
                  icon: const Icon(Icons.visibility_outlined, size: 15),
                  label: const Text('Bids', style: TextStyle(fontSize: 12.5)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: const BorderSide(color: AppColors.border),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 15),
                  label: const Text('Edit', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    elevation: 0,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
