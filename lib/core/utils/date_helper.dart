import 'package:intl/intl.dart';

/// Date formatting and manipulation utilities
class DateHelper {
  DateHelper._();

  static final _dayMonthYear = DateFormat('dd MMM yyyy');
  static final _dayMonth = DateFormat('dd MMM');
  static final _dayMonthYearHi = DateFormat('dd MMM yyyy', 'hi');
  static final _dayMonthHi = DateFormat('dd MMM', 'hi');
  static final _fullDate = DateFormat('EEEE, dd MMMM yyyy');
  static final _time = DateFormat('hh:mm a');
  static final _dateTime = DateFormat('dd MMM yyyy, hh:mm a');
  static final _dateKey = DateFormat('yyyy-MM-dd');

  /// Format as "12 Jun 2026"
  static String format(DateTime date, {bool hindi = false}) {
    return hindi ? _dayMonthYearHi.format(date) : _dayMonthYear.format(date);
  }

  /// Format as "12 Jun"
  static String formatShort(DateTime date, {bool hindi = false}) {
    return hindi ? _dayMonthHi.format(date) : _dayMonth.format(date);
  }

  /// Format as "Thursday, 12 June 2026"
  static String formatFull(DateTime date) {
    return _fullDate.format(date);
  }

  /// Format as "02:30 PM"
  static String formatTime(DateTime date) {
    return _time.format(date);
  }

  /// Format as "12 Jun 2026, 02:30 PM"
  static String formatDateTime(DateTime date) {
    return _dateTime.format(date);
  }

  /// Format as "2026-06-12" (for Firestore document IDs)
  static String formatKey(DateTime date) {
    return _dateKey.format(date);
  }

  /// Get relative time string like "2 hours ago", "3 days ago"
  static String timeAgo(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    if (diff.inDays < 30) return '${(diff.inDays / 7).floor()}w ago';
    if (diff.inDays < 365) return '${(diff.inDays / 30).floor()}mo ago';
    return '${(diff.inDays / 365).floor()}y ago';
  }

  /// Get "Today", "Yesterday", or formatted date
  static String friendlyDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dateOnly = DateTime(date.year, date.month, date.day);

    if (dateOnly == today) return 'Today';
    if (dateOnly == today.subtract(const Duration(days: 1))) return 'Yesterday';
    if (dateOnly == today.add(const Duration(days: 1))) return 'Tomorrow';
    return format(date);
  }

  /// Check if same day
  static bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  /// Get start of day
  static DateTime startOfDay(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  /// Get end of day
  static DateTime endOfDay(DateTime date) {
    return DateTime(date.year, date.month, date.day, 23, 59, 59, 999);
  }

  /// Get start of week (Monday)
  static DateTime startOfWeek(DateTime date) {
    return startOfDay(date.subtract(Duration(days: date.weekday - 1)));
  }

  /// Get end of week (Sunday)
  static DateTime endOfWeek(DateTime date) {
    return endOfDay(date.add(Duration(days: 7 - date.weekday)));
  }

  /// Get start of month
  static DateTime startOfMonth(DateTime date) {
    return DateTime(date.year, date.month, 1);
  }

  /// Get end of month
  static DateTime endOfMonth(DateTime date) {
    return DateTime(date.year, date.month + 1, 0, 23, 59, 59, 999);
  }

  /// Get days between two dates
  static int daysBetween(DateTime from, DateTime to) {
    final fromDate = DateTime(from.year, from.month, from.day);
    final toDate = DateTime(to.year, to.month, to.day);
    return toDate.difference(fromDate).inDays;
  }
}
