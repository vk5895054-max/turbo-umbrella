import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../core/constants/app_colors.dart';
import '../accounts/accounts_controller.dart';
import '../accounts/accounts_view.dart';
import '../chat/chat_controller.dart';
import '../feed/company_home_feed_view.dart';
import '../feed/feed_controller.dart';
import '../hiring/hiring_controller.dart';
import '../hiring/hiring_view.dart';
import '../notifications/notifications_controller.dart';
import '../notifications/notifications_view.dart';
import '../profile/company_profile_form_view.dart';
import '../projects/projects_controller.dart';
import '../projects/projects_view.dart';
import '../settings/settings_controller.dart';
import '../settings/settings_view.dart';
import 'tender_controller.dart';

class CompanyHomeView extends StatefulWidget {
  const CompanyHomeView({super.key});

  @override
  State<CompanyHomeView> createState() => _CompanyHomeViewState();
}

class _CompanyHomeViewState extends State<CompanyHomeView>
    with WidgetsBindingObserver {
  final _tabIndex = 0.obs;

  late final TenderController tenderCtrl;
  late final FeedController feedCtrl;
  late final ChatController chatCtrl;
  late final ProjectsController projectsCtrl;
  late final HiringController hiringCtrl;
  late final AccountsController accountsCtrl;
  late final SettingsController settingsCtrl;
  late final NotificationsController notificationsCtrl;

  T _ensureController<T extends GetxController>(T Function() create) {
    return Get.isRegistered<T>() ? Get.find<T>() : Get.put(create());
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    tenderCtrl = _ensureController(TenderController.new);
    feedCtrl = _ensureController(FeedController.new);
    chatCtrl = _ensureController(ChatController.new);
    projectsCtrl = _ensureController(ProjectsController.new);
    hiringCtrl = _ensureController(HiringController.new);
    accountsCtrl = _ensureController(AccountsController.new);
    settingsCtrl = _ensureController(SettingsController.new);
    notificationsCtrl = _ensureController(NotificationsController.new);

    // Keep applications / notifications fresh every time the company opens
    // the Hiring tab (a seeker may have applied from another device).
    ever(_tabIndex, (index) {
      if (index == 1) {
        hiringCtrl.refreshApplications();
        notificationsCtrl.loadNotifications();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      hiringCtrl.refreshApplications();
      notificationsCtrl.loadNotifications();
      tenderCtrl.loadAll();
    }
  }

  void _openProfile() {
    Get.to(
      () => CompanyProfileFormView(
        profile: tenderCtrl.profile.value,
        isInitialSetup: false,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final idx = _tabIndex.value;
      final companyName = tenderCtrl.profile.value?['name']?.toString();
      final headerTitle =
          (companyName != null && companyName.trim().isNotEmpty)
              ? companyName
              : 'BuildHire';
      final unreadChats = chatCtrl.conversations.fold<int>(
        0,
        (sum, c) => sum + ((c['unreadCount'] as num?)?.toInt() ?? 0),
      );
      final hiringBadgeCount = unreadChats + hiringCtrl.pendingApplicationsCount;
      final unreadNotifications = notificationsCtrl.unreadCount;

      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(height: 1, color: AppColors.border),
          ),
          title: GestureDetector(
            onTap: () => _tabIndex.value = 0,
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'BH',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: AppColors.dark,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    headerTitle,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.dark,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            IconButton(
              tooltip: 'Company Profile',
              icon: const HugeIcon(
                icon: HugeIcons.strokeRoundedBuilding02,
                size: 21,
                color: AppColors.textPrimary,
                strokeWidth: 1.8,
              ),
              onPressed: _openProfile,
            ),
            Stack(
              clipBehavior: Clip.none,
              children: [
                IconButton(
                  tooltip: 'Notifications',
                  icon: const Icon(
                    Icons.notifications_none_rounded,
                    color: AppColors.textPrimary,
                    size: 23,
                  ),
                  onPressed: () {
                    notificationsCtrl.loadNotifications();
                    Get.to(() => const NotificationsView());
                  },
                ),
                if (unreadNotifications > 0)
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.error,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$unreadNotifications',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
        body: IndexedStack(
          index: idx,
          children: [
            CompanyHomeFeedView(
              onSwitchToWork: () => _tabIndex.value = 1,
              onOpenProfile: _openProfile,
              onSwitchToProjects: () => _tabIndex.value = 2,
              onSwitchToAccounts: () => _tabIndex.value = 3,
            ),
            const HiringView(),
            const ProjectsView(),
            const AccountsView(),
            SettingsView(
              onNavigateToHiring: () => _tabIndex.value = 1,
            ),
          ],
        ),
        bottomNavigationBar: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: AppColors.border, width: 1)),
          ),
          child: BottomNavigationBar(
            currentIndex: idx,
            onTap: (v) => _tabIndex.value = v,
            backgroundColor: Colors.white,
            elevation: 0,
            type: BottomNavigationBarType.fixed,
            selectedItemColor: AppColors.primaryDark,
            unselectedItemColor: const Color(0xFF6B7280),
            selectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
            unselectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.w500,
              fontSize: 11,
            ),
            items: [
              const BottomNavigationBarItem(
                icon: Padding(
                  padding: EdgeInsets.only(bottom: 3),
                  child: HugeIcon(
                    icon: HugeIcons.strokeRoundedHome01,
                    color: Color(0xFF6B7280),
                    size: 21,
                    strokeWidth: 1.8,
                  ),
                ),
                activeIcon: Padding(
                  padding: EdgeInsets.only(bottom: 3),
                  child: HugeIcon(
                    icon: HugeIcons.strokeRoundedHome02,
                    color: AppColors.primaryDark,
                    size: 21,
                    strokeWidth: 2.3,
                  ),
                ),
                label: 'Home',
              ),
              BottomNavigationBarItem(
                icon: Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: _badgedIcon(
                    const HugeIcon(
                      icon: HugeIcons.strokeRoundedBriefcase01,
                      color: Color(0xFF6B7280),
                      size: 21,
                      strokeWidth: 1.8,
                    ),
                    hiringBadgeCount,
                  ),
                ),
                activeIcon: Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: _badgedIcon(
                    const HugeIcon(
                      icon: HugeIcons.strokeRoundedBriefcase02,
                      color: AppColors.primaryDark,
                      size: 21,
                      strokeWidth: 2.3,
                    ),
                    hiringBadgeCount,
                  ),
                ),
                label: 'Hiring',
              ),
              const BottomNavigationBarItem(
                icon: Padding(
                  padding: EdgeInsets.only(bottom: 3),
                  child: Icon(Icons.folder_copy_outlined, size: 21),
                ),
                activeIcon: Padding(
                  padding: EdgeInsets.only(bottom: 3),
                  child: Icon(Icons.folder_copy_rounded, size: 21),
                ),
                label: 'Projects',
              ),
              const BottomNavigationBarItem(
                icon: Padding(
                  padding: EdgeInsets.only(bottom: 3),
                  child: Icon(Icons.account_balance_wallet_outlined, size: 21),
                ),
                activeIcon: Padding(
                  padding: EdgeInsets.only(bottom: 3),
                  child: Icon(Icons.account_balance_wallet_rounded, size: 21),
                ),
                label: 'Accounts',
              ),
              const BottomNavigationBarItem(
                icon: Padding(
                  padding: EdgeInsets.only(bottom: 3),
                  child: Icon(Icons.settings_outlined, size: 21),
                ),
                activeIcon: Padding(
                  padding: EdgeInsets.only(bottom: 3),
                  child: Icon(Icons.settings_rounded, size: 21),
                ),
                label: 'Settings',
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _badgedIcon(Widget icon, int count) {
    if (count <= 0) return icon;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        icon,
        Positioned(
          right: -7,
          top: -4,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
            decoration: BoxDecoration(
              color: AppColors.error,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$count',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 8.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
