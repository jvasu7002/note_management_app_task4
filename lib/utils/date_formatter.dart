import 'package:intl/intl.dart';

/// Human-friendly date/time labels used across the app.
class DateFormatter {
  const DateFormatter._();

  /// Formats an ISO-8601 timestamp for note cards:
  ///
  /// * today      -> `Today, 4:30 PM`
  /// * yesterday  -> `Yesterday, 9:12 AM`
  /// * this year  -> `8 Dec, 4:30 PM`
  /// * older      -> `8 Dec 2025, 4:30 PM`
  static String lastUpdated(String isoTimestamp) {
    final parsed = DateTime.tryParse(isoTimestamp);
    if (parsed == null) {
      return '';
    }
    final dateTime = parsed.toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(dateTime.year, dateTime.month, dateTime.day);
    final daysAgo = today.difference(day).inDays;
    final time = DateFormat('h:mm a').format(dateTime);

    if (daysAgo == 0) {
      return 'Today, $time';
    }
    if (daysAgo == 1) {
      return 'Yesterday, $time';
    }
    if (dateTime.year == now.year) {
      return '${DateFormat('d MMM').format(dateTime)}, $time';
    }
    return '${DateFormat('d MMM yyyy').format(dateTime)}, $time';
  }

  /// Full creation/modification timestamp used inside the editor.
  static String fullTimestamp(String isoTimestamp) {
    final parsed = DateTime.tryParse(isoTimestamp);
    if (parsed == null) {
      return '';
    }
    return DateFormat('d MMM yyyy, h:mm a').format(parsed.toLocal());
  }
}
