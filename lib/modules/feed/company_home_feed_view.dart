import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../projects/projects_controller.dart';
import '../tenders/company_work_card.dart';
import '../tenders/create_edit_tender_sheet.dart';
import '../tenders/tender_applications_view.dart';
import '../tenders/tender_controller.dart';
import 'create_feed_post_sheet.dart';
import 'feed_controller.dart';

class CompanyHomeFeedView extends StatelessWidget {
  final VoidCallback onSwitchToWork;
  final VoidCallback onOpenProfile;
  final VoidCallback? onSwitchToProjects;
  final VoidCallback? onSwitchToAccounts;

  const CompanyHomeFeedView({
    super.key,
    required this.onSwitchToWork,
    required this.onOpenProfile,
    this.onSwitchToProjects,
    this.onSwitchToAccounts,
  });

  String _formatTime(dynamic rawDate) {
    final time = DateTime.tryParse((rawDate ?? '').toString());
    if (time == null) return 'Just now';
    final diff = DateTime.now().difference(time.toLocal());
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${time.day}/${time.month}/${time.year}';
  }

  void _openPostMenu() {
    Get.bottomSheet(
      Material(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD0D5DD),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'What would you like to post?',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.dark,
                  ),
                ),
                const SizedBox(height: 14),
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: AppColors.primaryBorder),
                  ),
                  tileColor: AppColors.primarySoft,
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.primary,
                    child: Icon(
                      Icons.work_outline_rounded,
                      color: Colors.white,
                    ),
                  ),
                  title: const Text(
                    'Post Work Package / Tender',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.dark,
                    ),
                  ),
                  subtitle: const Text(
                    'Publish site work for verified subcontractors to bid',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  onTap: () {
                    Get.back();
                    CreateEditTenderSheet.show();
                  },
                ),
                const SizedBox(height: 10),
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  tileColor: Colors.white,
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFF175CD3),
                    child: Icon(
                      Icons.dynamic_feed_rounded,
                      color: Colors.white,
                    ),
                  ),
                  title: const Text(
                    'Create Feed Post',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.dark,
                    ),
                  ),
                  subtitle: const Text(
                    'Share company progress updates & project milestones',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  onTap: () {
                    Get.back();
                    CreateFeedPostSheet.show();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }

  void _openCommentsSheet(
    BuildContext context,
    FeedController feedCtrl,
    String postId,
  ) {
    feedCtrl.loadComments(postId);
    final commentCtrl = TextEditingController();
    Get.bottomSheet(
      LayoutBuilder(
        builder: (context, constraints) {
          final maxSheetHeight = constraints.maxHeight * 0.95;

          return Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 640,
                maxHeight: maxSheetHeight,
              ),
              child: Material(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
                clipBehavior: Clip.antiAlias,
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(height: 10),
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFD0D5DD),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Comments',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      const Divider(height: 1),
                      Flexible(
                        child: Obx(() {
                          if (feedCtrl.commentsLoading.value) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 48),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: AppColors.primary,
                                ),
                              ),
                            );
                          }
                          if (feedCtrl.comments.isEmpty) {
                            return const SingleChildScrollView(
                              keyboardDismissBehavior:
                                  ScrollViewKeyboardDismissBehavior.onDrag,
                              padding: EdgeInsets.symmetric(
                                vertical: 48,
                                horizontal: 18,
                              ),
                              child: Center(
                                child: Text(
                                  'No comments yet. Be the first to comment!',
                                  style: TextStyle(color: AppColors.textMuted),
                                ),
                              ),
                            );
                          }
                          return ListView.separated(
                            shrinkWrap: true,
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            padding: const EdgeInsets.all(16),
                            itemCount: feedCtrl.comments.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (_, i) {
                              final c = feedCtrl.comments[i];
                              final author = c['author'] is Map
                                  ? c['author'] as Map
                                  : {};
                              final name =
                                  (author['fullName'] ??
                                          author['name'] ??
                                          'User')
                                      .toString();
                              final body = (c['text'] ?? c['comment'] ?? '')
                                  .toString();
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CircleAvatar(
                                    radius: 16,
                                    backgroundColor: AppColors.primarySoft,
                                    child: Text(
                                      name.isNotEmpty
                                          ? name[0].toUpperCase()
                                          : 'U',
                                      style: const TextStyle(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: AppColors.background,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            name,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 13,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            body,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          );
                        }),
                      ),
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: commentCtrl,
                                decoration: const InputDecoration(
                                  hintText: 'Write a comment...',
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              style: IconButton.styleFrom(
                                backgroundColor: AppColors.primary,
                              ),
                              icon: const Icon(
                                Icons.send_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                              onPressed: () {
                                final text = commentCtrl.text.trim();
                                if (text.isEmpty) return;
                                commentCtrl.clear();
                                feedCtrl.addComment(postId, text);
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
      isScrollControlled: true,
      ignoreSafeArea: false,
      backgroundColor: Colors.transparent,
    );
  }

  @override
  Widget build(BuildContext context) {
    final feedCtrl = Get.find<FeedController>();
    final tenderCtrl = Get.find<TenderController>();

    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'home_post_fab',
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: _openPostMenu,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Post',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      body: Obx(() {
        final companyProfile = tenderCtrl.profile.value;
        final companyName =
            companyProfile?['name']?.toString() ?? 'Company Portal';
        final filter = feedCtrl.selectedFilter.value;
        final allTenders = tenderCtrl.tenders;
        final allFeedPosts = feedCtrl.posts;
        final isLoading = feedCtrl.loading.value && tenderCtrl.loading.value;

        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () =>
              Future.wait([tenderCtrl.loadAll(), feedCtrl.loadPosts()]),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // Subcontractor-style Gradient Header
              SliverToBoxAdapter(
                child: Container(
                  padding: EdgeInsets.fromLTRB(
                    18,
                    MediaQuery.paddingOf(context).top + 14,
                    18,
                    20,
                  ),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.primaryDark, AppColors.primary],
                    ),
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(24),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          GestureDetector(
                            onTap: onOpenProfile,
                            child: CircleAvatar(
                              radius: 21,
                              backgroundColor: Colors.white.withValues(
                                alpha: 0.2,
                              ),
                              child: const HugeIcon(
                                icon: HugeIcons.strokeRoundedBuilding02,
                                color: Colors.white,
                                size: 22,
                                strokeWidth: 2,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: GestureDetector(
                              onTap: onOpenProfile,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    companyName,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 17.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const Row(
                                    children: [
                                      Icon(
                                        Icons.verified_rounded,
                                        color: Color(0xFF86EFAC),
                                        size: 14,
                                      ),
                                      SizedBox(width: 4),
                                      Text(
                                        'Approved Company Account',
                                        style: TextStyle(
                                          color: Colors.white70,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: _openPostMenu,
                            icon: const Icon(
                              Icons.add_circle_outline_rounded,
                              color: Colors.white,
                              size: 26,
                            ),
                            tooltip: 'Post Update or Tender',
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Quick Stats strip (mirrors FeedStatsBar)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Row(
                          children: [
                            _headerStat('${allTenders.length}', 'Posted Works'),
                            _headerDivider(),
                            _headerStat(
                              '${tenderCtrl.countByFilter('open')}',
                              'Open Packages',
                            ),
                            _headerDivider(),
                            _headerStat(
                              '${tenderCtrl.totalBidsCount}',
                              'Total Bids',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Live Site Operations KPI Strip (matches HTML HomeScreen)
              if (Get.isRegistered<ProjectsController>())
                SliverToBoxAdapter(
                  child: _buildSiteKpiStrip(Get.find<ProjectsController>()),
                ),

              // Filter Chips Row (All Updates, Work Packages, Community, My Posts)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _filterChip(feedCtrl, 'All Updates', 0),
                        const SizedBox(width: 8),
                        _filterChip(
                          feedCtrl,
                          'Work Packages (${allTenders.length})',
                          1,
                        ),
                        const SizedBox(width: 8),
                        _filterChip(
                          feedCtrl,
                          'Community (${allFeedPosts.length})',
                          2,
                        ),
                        const SizedBox(width: 8),
                        _filterChip(feedCtrl, 'My Posts', 3),
                      ],
                    ),
                  ),
                ),
              ),

              if (isLoading)
                const SliverFillRemaining(
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate(
                      _buildFeedBody(
                        context,
                        feedCtrl,
                        tenderCtrl,
                        filter,
                        allTenders,
                        allFeedPosts,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }

  List<Widget> _buildFeedBody(
    BuildContext context,
    FeedController feedCtrl,
    TenderController tenderCtrl,
    int filter,
    List<Map<String, dynamic>> allTenders,
    List<Map<String, dynamic>> allFeedPosts,
  ) {
    final List<Widget> children = [];

    if (filter == 1) {
      if (allTenders.isEmpty) {
        children.add(
          _emptyCard(
            'No Work Packages Yet',
            'Tap + Post to publish a work package for subcontractors.',
          ),
        );
      } else {
        for (final t in allTenders) {
          children.add(_buildTenderItem(tenderCtrl, t));
        }
      }
      return children;
    }

    if (filter == 2) {
      if (allFeedPosts.isEmpty) {
        children.add(
          _emptyCard(
            'No Community Posts',
            'Tap + Post to share an industry update.',
          ),
        );
      } else {
        for (final p in allFeedPosts) {
          children.add(_buildCommunityPostCard(context, feedCtrl, p));
        }
      }
      return children;
    }

    if (filter == 3) {
      final mine = allFeedPosts.where(feedCtrl.isMyPost).toList();
      if (mine.isEmpty) {
        children.add(
          _emptyCard('No Posts Yet', 'Updates you publish will appear here.'),
        );
      } else {
        for (final p in mine) {
          children.add(_buildCommunityPostCard(context, feedCtrl, p));
        }
      }
      return children;
    }

    // Filter 0: All Updates
    if (allTenders.isEmpty && allFeedPosts.isEmpty) {
      children.add(
        _emptyCard(
          'Feed is Empty',
          'Tap + Post below to publish a work package or feed update.',
        ),
      );
      return children;
    }

    if (allTenders.isNotEmpty) {
      children.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            children: [
              const Icon(
                Icons.engineering_rounded,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              const Text(
                'Your Posted Work Packages',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: AppColors.dark,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: onSwitchToWork,
                child: const Text(
                  'Manage All',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
      for (final t in allTenders) {
        children.add(_buildTenderItem(tenderCtrl, t));
      }
    }

    if (allFeedPosts.isNotEmpty) {
      children.add(
        const Padding(
          padding: EdgeInsets.only(top: 6, bottom: 10),
          child: Row(
            children: [
              Icon(
                Icons.dynamic_feed_rounded,
                size: 18,
                color: AppColors.primary,
              ),
              SizedBox(width: 6),
              Text(
                'Community Updates',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: AppColors.dark,
                ),
              ),
            ],
          ),
        ),
      );
      for (final p in allFeedPosts) {
        children.add(_buildCommunityPostCard(context, feedCtrl, p));
      }
    }

    return children;
  }

  Widget _buildTenderItem(TenderController tenderCtrl, Map<String, dynamic> t) {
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
  }

  Widget _buildCommunityPostCard(
    BuildContext context,
    FeedController feedCtrl,
    Map<String, dynamic> post,
  ) {
    final postId = (post['id'] ?? '').toString();
    final author = post['author'] is Map ? post['author'] as Map : {};
    final authorName =
        (author['fullName'] ?? author['name'] ?? post['authorName'] ?? 'Member')
            .toString();
    final role = (author['role'] ?? post['authorRole'] ?? 'member').toString();
    final title = (post['title'] ?? '').toString();
    final content = (post['description'] ?? post['content'] ?? '').toString();
    final location = (post['location'] ?? '').toString();
    final tags = post['tags'] is List ? (post['tags'] as List) : const [];
    final likesCount = (post['likesCount'] as num?)?.toInt() ?? 0;
    final commentsCount = (post['commentsCount'] as num?)?.toInt() ?? 0;
    final isLiked = post['isLiked'] == true;
    final mine = feedCtrl.isMyPost(post);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 19,
                backgroundColor: AppColors.primarySoft,
                child: Text(
                  authorName.isNotEmpty ? authorName[0].toUpperCase() : 'C',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      authorName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                        color: AppColors.dark,
                      ),
                    ),
                    Text(
                      '${role.toUpperCase()} • ${_formatTime(post['createdAt'])}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (mine)
                PopupMenuButton<String>(
                  onSelected: (v) {
                    if (v == 'edit')
                      CreateFeedPostSheet.show(initialPost: post);
                    if (v == 'delete') feedCtrl.deletePost(postId);
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit Post')),
                    PopupMenuItem(value: 'delete', child: Text('Delete Post')),
                  ],
                ),
            ],
          ),
          if (title.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 15,
                color: AppColors.dark,
              ),
            ),
          ],
          if (content.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              content,
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ],
          if (location.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  size: 14,
                  color: AppColors.textMuted,
                ),
                const SizedBox(width: 4),
                Text(
                  location,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ],
          if (tags.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: tags
                  .map(
                    (t) => Chip(
                      label: Text('#$t', style: const TextStyle(fontSize: 11)),
                      backgroundColor: AppColors.background,
                      padding: EdgeInsets.zero,
                      visualDensity: VisualDensity.compact,
                    ),
                  )
                  .toList(),
            ),
          ],
          const Divider(height: 20, color: AppColors.border),
          Row(
            children: [
              InkWell(
                onTap: () => feedCtrl.toggleLike(postId),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isLiked
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        size: 18,
                        color: isLiked
                            ? AppColors.error
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '$likesCount',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              InkWell(
                onTap: () => _openCommentsSheet(context, feedCtrl, postId),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '$commentsCount Comments',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _headerStat(String val, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(
            val,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 11.5),
          ),
        ],
      ),
    );
  }

  Widget _headerDivider() {
    return Container(
      width: 1,
      height: 28,
      color: Colors.white.withValues(alpha: 0.25),
    );
  }

  Widget _filterChip(FeedController feedCtrl, String label, int idx) {
    final selected = feedCtrl.selectedFilter.value == idx;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => feedCtrl.selectedFilter.value = idx,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.primarySoft : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? AppColors.primary : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSiteKpiStrip(ProjectsController projCtrl) {
    final cashNet = projCtrl.cashEntries.fold<int>(
      0,
      (sum, e) {
        final amt = (e['amount'] as num?)?.toInt() ?? 0;
        if (e['kind'] == 'income') return sum + amt;
        if (e['kind'] == 'expense') return sum - amt;
        return sum;
      },
    );
    final marked = projCtrl.totalWorkersMarkedToday;
    final present = projCtrl.totalWorkersPresentToday;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          _siteKpiCell(
            'Active sites',
            '${projCtrl.activeSitesCount}/${projCtrl.sites.length}',
            onSwitchToProjects,
          ),
          _siteKpiCell(
            'On site',
            marked == 0 ? '—' : '$present/$marked',
            onSwitchToProjects,
          ),
          _siteKpiCell(
            'Requests',
            '${projCtrl.openMaterialRequestsCount}',
            onSwitchToProjects,
          ),
          _siteKpiCell(
            'Cash',
            AppFormatters.compactInr(cashNet),
            onSwitchToAccounts,
          ),
        ],
      ),
    );
  }

  Widget _siteKpiCell(String label, String val, VoidCallback? onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
          child: Column(
            children: [
              Text(
                label.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 8.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                val,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.dark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyCard(String title, String subtitle) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 42, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          const Icon(Icons.feed_outlined, size: 42, color: AppColors.primary),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              color: AppColors.dark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
