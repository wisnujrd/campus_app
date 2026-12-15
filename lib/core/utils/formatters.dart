import 'package:intl/intl.dart';

abstract final class Formatters {
  static String idr(num value, String locale) => NumberFormat.currency(
    locale: locale,
    symbol: 'Rp',
    decimalDigits: 0,
  ).format(value);

  /// Asia/Jakarta is UTC+7 all year (no daylight saving).
  static String date(DateTime value, String locale) => DateFormat.yMMMMEEEEd(
    locale,
  ).format(value.toUtc().add(const Duration(hours: 7)));
}
