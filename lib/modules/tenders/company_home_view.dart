import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../core/constants/app_colors.dart';
import '../auth/auth_controller.dart';
import '../chat/chat_controller.dart';
import '../chat/company_chats_tab_view.dart';
import '../feed/company_home_feed_view.dart';
import '../feed/feed_controller.dart';
import '../manager/company_manager_tab_view.dart';
import '../profile/company_profile_form_view.dart';
import 'company_work_tab_view.dart';
import 'tender_controller.dart';

class CompanyHomeView extends StatefulWidget {
  const CompanyHomeView({super.key});

  @override
  State<CompanyHomeView> createState() => _CompanyHomeViewState();
}

class _CompanyHomeViewState extends State<CompanyHomeView> {
  final _tabIndex = 0.obs;

  late final TenderController tenderCtrl;
  late final FeedController feedCtrl;
  late final ChatController chatCtrl;
  final authCtrl = Get.find<AuthController>();

  @override
  void initState() {
    super.initState();
    tenderCtrl = Get.put(TenderController());
    feedCtrl = Get.put(FeedController());
    chatCtrl = Get.put(ChatController());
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
      final companyName = tenderCtrl.profile.value?['name']?.toString() ?? 'Company Portal';

      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: idx == 0
            ? null
            : AppBar(
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      companyName,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      switch (idx) {
                        1 => 'Work Packages & Subcontractor Bids',
                        2 => 'Subcontractor Conversations',
                        3 => 'Operations & Manager Hub',
                        _ => 'Company Portal',
                      },
                      style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                    ),
                  ],
                ),
                actions: [
                  IconButton(
                    tooltip: 'Company Profile',
                    icon: const HugeIcon(
                      icon: HugeIcons.strokeRoundedBuilding02,
                      size: 22,
                      color: AppColors.textPrimary,
                      strokeWidth: 1.8,
                    ),
                    onPressed: _openProfile,
                  ),
                  IconButton(
                    tooltip: 'Logout',
                    icon: const Icon(Icons.logout_rounded, color: AppColors.error, size: 22),
                    onPressed: () => Get.defaultDialog(
                      title: 'Log Out?',
                      middleText: 'Are you sure you want to log out of your company account?',
                      textConfirm: 'Log Out',
                      textCancel: 'Cancel',
                      confirmTextColor: Colors.white,
                      buttonColor: AppColors.error,
                      onConfirm: () {
                        Get.back();
                        authCtrl.logout();
                      },
                    ),
                  ),
                ],
              ),
        body: IndexedStack(
          index: idx,
          children: [
            CompanyHomeFeedView(
              onSwitchToWork: () => _tabIndex.value = 1,
              onOpenProfile: _openProfile,
            ),
            const CompanyWorkTabView(),
            const CompanyChatsTabView(),
            CompanyManagerTabView(
              onNavigateToWork: () => _tabIndex.value = 1,
            ),
          ],
        ),
        bottomNavigationBar: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Color(0xFFF1F5F9), width: 1)),
          ),
          child: BottomNavigationBar(
            currentIndex: idx,
            onTap: (v) => _tabIndex.value = v,
            backgroundColor: Colors.white,
            elevation: 0,
            type: BottomNavigationBarType.fixed,
            selectedItemColor: AppColors.primary,
            unselectedItemColor: const Color(0xFF6B7280),
            selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 11.5),
            unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 11.5),
            items: const [
              BottomNavigationBarItem(
                icon: Padding(
                  padding: EdgeInsets.only(bottom: 3),
                  child: HugeIcon(
                    icon: HugeIcons.strokeRoundedHome01,
                    color: Color(0xFF6B7280),
                    size: 22,
                    strokeWidth: 1.8,
                  ),
                ),
                activeIcon: Padding(
                  padding: EdgeInsets.only(bottom: 3),
                  child: HugeIcon(
                    icon: HugeIcons.strokeRoundedHome02,
                    color: AppColors.primary,
                    size: 22,
                    strokeWidth: 2.3,
                  ),
                ),
                label: 'Home',
              ),
              BottomNavigationBarItem(
                icon: Padding(
                  padding: EdgeInsets.only(bottom: 3),
                  child: HugeIcon(
                    icon: HugeIcons.strokeRoundedBriefcase01,
                    color: Color(0xFF6B7280),
                    size: 22,
                    strokeWidth: 1.8,
                  ),
                ),
                activeIcon: Padding(
                  padding: EdgeInsets.only(bottom: 3),
                  child: HugeIcon(
                    icon: HugeIcons.strokeRoundedBriefcase02,
                    color: AppColors.primary,
                    size: 22,
                    strokeWidth: 2.3,
                  ),
                ),
                label: 'Work',
              ),
              BottomNavigationBarItem(
                icon: Padding(
                  padding: EdgeInsets.only(bottom: 3),
                  child: HugeIcon(
                    icon: HugeIcons.strokeRoundedBubbleChat,
                    color: Color(0xFF6B7280),
                    size: 22,
                    strokeWidth: 1.8,
                  ),
                ),
                activeIcon: Padding(
                  padding: EdgeInsets.only(bottom: 3),
                  child: HugeIcon(
                    icon: HugeIcons.strokeRoundedChatting01,
                    color: AppColors.primary,
                    size: 22,
                    strokeWidth: 2.3,
                  ),
                ),
                label: 'Chat',
              ),
              BottomNavigationBarItem(
                icon: Padding(
                  padding: EdgeInsets.only(bottom: 3),
                  child: HugeIcon(
                    icon: HugeIcons.strokeRoundedChartHistogram,
                    color: Color(0xFF6B7280),
                    size: 22,
                    strokeWidth: 1.8,
                  ),
                ),
                activeIcon: Padding(
                  padding: EdgeInsets.only(bottom: 3),
                  child: HugeIcon(
                    icon: HugeIcons.strokeRoundedChartHistogram,
                    color: AppColors.primary,
                    size: 22,
                    strokeWidth: 2.3,
                  ),
                ),
                label: 'Manager',
              ),
            ],
          ),
        ),
      );
    });
  }
}
