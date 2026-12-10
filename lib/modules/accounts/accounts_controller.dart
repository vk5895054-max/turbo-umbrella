import 'package:get/get.dart';

import '../../core/utils/formatters.dart';
import '../projects/projects_controller.dart';

class AccountsController extends GetxController {
  ProjectsController get projCtrl => Get.find<ProjectsController>();

  final selectedSiteId = 'all'.obs;
  final selectedTab = 0.obs; // 0: Cashbook, 1: Attendance, 2: Inventory, 3: Fleet

  // Cashbook filters
  final cashMonth = 'all'.obs;
  final cashKindFilter = 'all'.obs; // all | income | expense | transfer
  final cashMethodFilter = 'all'.obs; // all | cash | bank | upi | cheque
  final cashReviewFilter = 'all'.obs; // all | checked | note | corrected
  final cashSearch = ''.obs;
  final cashFromDate = ''.obs;
  final cashToDate = ''.obs;
  final partySearch = ''.obs;

  // Attendance wage report filters
  final wagePeriod = 'month'.obs; // day | month | year
  final wageAnchorDate = AppFormatters.todayIso().obs;

  // Inventory cost filters
  final invMonth = 'all'.obs;
  final billFilter = 'all'.obs; // all | unpaid | paid | note
  final billSearch = ''.obs;
  final selectedBillIds = <String>[].obs;
  final requestsShowAll = false.obs;

  // Fleet cost filters
  final fleetMonth = 'all'.obs;
  final fleetSearch = ''.obs;

  List<Map<String, dynamic>> get activeSites {
    final sId = selectedSiteId.value;
    if (sId == 'all') return projCtrl.sites;
    return projCtrl.sites.where((s) => s['id'] == sId).toList();
  }

  Set<String> get activeSiteIds =>
      activeSites.map((s) => s['id'].toString()).toSet();

  void toggleBillSelection(String id) {
    if (selectedBillIds.contains(id)) {
      selectedBillIds.remove(id);
    } else {
      selectedBillIds.add(id);
    }
  }

  Future<void> markSelectedBillsPaid(bool paid) async {
    if (selectedBillIds.isEmpty) return;
    final ids = List<String>.from(selectedBillIds);
    await projCtrl.bulkSetBillsPaid(ids, paid);
    selectedBillIds.clear();
  }

  void shiftWagePeriod(int delta) {
    final cur = wageAnchorDate.value;
    if (wagePeriod.value == 'day') {
      final dt = DateTime.tryParse(cur) ?? DateTime.now();
      final shifted = dt.add(Duration(days: delta));
      wageAnchorDate.value =
          '${shifted.year}-${shifted.month.toString().padLeft(2, '0')}-${shifted.day.toString().padLeft(2, '0')}';
    } else if (wagePeriod.value == 'month') {
      final shiftedMonth = AppFormatters.shiftMonth(cur.substring(0, 7), delta);
      wageAnchorDate.value = '$shiftedMonth-01';
    } else {
      final y = int.tryParse(cur.substring(0, 4)) ?? DateTime.now().year;
      wageAnchorDate.value = '${y + delta}${cur.substring(4)}';
    }
  }

  String buildCashbookCsv(List<Map<String, dynamic>> entries) {
    final partiesMap = {
      for (final p in projCtrl.parties) p['id'].toString(): p['name'].toString()
    };
    final lines = <String>[
      '"Date","Type","Category","Party","Method","Amount","Note","Review"'
    ];
    for (final e in entries) {
      final party = partiesMap[e['partyId']?.toString() ?? ''] ?? 'No party';
      final cols = [
        (e['date'] ?? '').toString(),
        (e['kind'] ?? '').toString(),
        (e['category'] ?? '').toString(),
        party,
        (e['method'] ?? '').toString(),
        (e['amount'] ?? 0).toString(),
        (e['note'] ?? '').toString(),
        (e['review'] ?? 'checked').toString(),
      ];
      lines.add(cols.map((c) => '"${c.replaceAll('"', '""')}"').join(','));
    }
    return lines.join('\n');
  }
}
