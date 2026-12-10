import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/portal_widgets.dart';

class SiteCashbookTab extends StatefulWidget {
  final Map<String, dynamic> site;
  const SiteCashbookTab({super.key, required this.site});

  @override
  State<SiteCashbookTab> createState() => _SiteCashbookTabState();
