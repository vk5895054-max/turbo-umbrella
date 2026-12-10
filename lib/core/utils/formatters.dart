import 'package:intl/intl.dart';

class AppFormatters {
  AppFormatters._();

  static final NumberFormat _inrGrouping = NumberFormat.decimalPattern('en_IN');

  static String formatNumber(num value) => _inrGrouping.format(value.round());

  static String inr(num value) {
    final abs = value.abs().round();
    final prefix = value < 0 ? '-' : '';
    return '${prefix}₹${_inrGrouping.format(abs)}';
  }

  static String compactInr(num value) {
    if (!value.isFinite) return '₹0';
    final abs = value.abs();
    final prefix = value < 0 ? '-' : '';
    if (abs >= 1e7) {
      return '${prefix}₹${(abs / 1e7).toStringAsFixed(1)}Cr';
    }
    if (abs >= 1e5) {
      return '${prefix}₹${(abs / 1e5).toStringAsFixed(1)}L';
    }
    if (abs >= 1e3) {
      return '${prefix}₹${(abs / 1e3).toStringAsFixed(1)}K';
    }
    return '${prefix}₹${abs.round()}';
  }

  static String todayIso() => DateFormat('yyyy-MM-dd').format(DateTime.now());

  static String currentMonthIso() => DateFormat('yyyy-MM').format(DateTime.now());

  static String daysAgoIso(int daysAgo) {
    final d = DateTime.now().subtract(Duration(days: daysAgo));
    return DateFormat('yyyy-MM-dd').format(d);
  }

  static String shortDate(String iso) {
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return iso;
    return DateFormat('d MMM').format(parsed);
  }

  static String mediumDate(String iso) {
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return iso;
    return DateFormat('d MMM yyyy').format(parsed);
  }

  static String monthShortYear(String monthIso) {
    final parts = monthIso.split('-');
    if (parts.length < 2) return monthIso;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (y == null || m == null) return monthIso;
    return DateFormat('MMM yyyy').format(DateTime(y, m, 1));
  }

  static String monthLongYear(String monthIso) {
    final parts = monthIso.split('-');
    if (parts.length < 2) return monthIso;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (y == null || m == null) return monthIso;
    return DateFormat('MMMM yyyy').format(DateTime(y, m, 1));
  }

  static String shiftMonth(String monthIso, int delta) {
    final parts = monthIso.split('-');
    if (parts.length < 2) return monthIso;
    final y = int.tryParse(parts[0]) ?? DateTime.now().year;
    final m = int.tryParse(parts[1]) ?? DateTime.now().month;
    final dt = DateTime(y, m + delta, 1);
    return DateFormat('yyyy-MM').format(dt);
  }

  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return 'BH';
    return parts.take(2).map((e) => e[0].toUpperCase()).join();
  }

  static int calcDayWage({
    required num dailyRate,
    required String status,
    required num otHours,
  }) {
    if (status == 'absent') return 0;
    final base = status == 'full' ? dailyRate : dailyRate / 2;
    final ot = otHours * (dailyRate / 8) * 1.5;
    return (base + ot).round();
  }

  static int calcBillTotal({
    required num amount,
    required num gstRate,
    required num transport,
  }) {
    return (amount + ((amount * gstRate) / 100).round() + transport).round();
  }
}
