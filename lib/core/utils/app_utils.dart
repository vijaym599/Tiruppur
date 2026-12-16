import 'package:intl/intl.dart';

class AppUtils {
  static final _currency = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );
  static final _date = DateFormat('dd MMM yyyy');
  static final _dateKey = DateFormat('yyyy-MM-dd');

  static String formatCurrency(num value) => _currency.format(value);
  static String formatDate(DateTime d) => _date.format(d);
  static String dateKey(DateTime d) =>
      _dateKey.format(DateTime(d.year, d.month, d.day));
  static DateTime parseDateKey(String s) => DateTime.parse(s);

  /// ISO week key like 2026-W41 (Monday-based)
  static String weekKey(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    final thursday = d.add(
      Duration(days: 4 - (d.weekday == 7 ? 0 : d.weekday)),
    );
    final yearStart = DateTime(thursday.year, 1, 1);
    final week = ((thursday.difference(yearStart).inDays) / 7).floor() + 1;
    return '${thursday.year}-W${week.toString().padLeft(2, '0')}';
  }

  static String weekLabel(String weekKey) => weekKey; // e.g. 2026-W41

  static String nowIso() => DateTime.now().toIso8601String();

  static double asDouble(Object? v) {
    if (v is num) return v.toDouble();
    return double.tryParse(v?.toString() ?? '') ?? 0.0;
  }

  static int asInt(Object? v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '') ?? 0;
  }
}
