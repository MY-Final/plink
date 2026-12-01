/// Formatting utilities for currency, percentages, and grouped dates.
class LedgerFormatters {
  LedgerFormatters._();

  /// Formats [amount] with thousands separators and 2 decimal places (e.g., 9,800.00).
  static String formatAmount(double amount, {bool includeDecimals = true}) {
    final abs = amount.abs();
    final fixed = includeDecimals
        ? abs.toStringAsFixed(2)
        : abs.toStringAsFixed(0);
    final parts = fixed.split('.');
    final intPart = parts[0];
    final buffer = StringBuffer();
    for (int i = 0; i < intPart.length; i++) {
      final reverseIndex = intPart.length - i;
      buffer.write(intPart[i]);
      if (reverseIndex > 1 && reverseIndex % 3 == 1) {
        buffer.write(',');
      }
    }
    if (parts.length > 1) {
      buffer.write('.${parts[1]}');
    }
    return buffer.toString();
  }

  static String formatCurrency(
    double amount, {
    bool privacyMode = false,
    bool includeDecimals = true,
  }) {
    if (privacyMode) return '¥****';
    final sign = amount < 0 ? '-' : '';
    return '$sign¥${formatAmount(amount, includeDecimals: includeDecimals)}';
  }

  static String formatMonth(DateTime month) {
    return '${month.year}年 ${month.month}月';
  }

  static String formatTime(DateTime dt) {
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  static String formatGroupDate(DateTime date, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diffDays = today.difference(target).inDays;
    if (diffDays == 0) return '今天';
    if (diffDays == 1) return '昨天';
    if (date.year == now.year) {
      return '${date.month}月${date.day}日';
    }
    return '${date.year}年${date.month}月${date.day}日';
  }

  static const List<String> _weekdays = <String>[
    '周一',
    '周二',
    '周三',
    '周四',
    '周五',
    '周六',
    '周日',
  ];

  static String formatFullDateWithWeekday(DateTime date) {
    final weekday = _weekdays[(date.weekday - 1).clamp(0, 6)];
    return '${date.year}年${date.month}月${date.day}日 $weekday';
  }
}
