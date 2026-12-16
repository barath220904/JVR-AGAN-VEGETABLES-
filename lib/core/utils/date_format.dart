import 'app_clock.dart';

/// Lightweight date/time formatting that matches the design copy
/// ("Tue, 8 Dec 2026", "4:00 PM", "Today, 10:42 AM") without needing locale data.
abstract final class AppDates {
  static const _dow = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _mon = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  /// Short weekday name, such as `Tue`.
  static String dow(DateTime d) => _dow[d.weekday - 1];
  /// Short month name, such as `Dec`.
  static String monthShort(DateTime d) => _mon[d.month - 1];

  /// `8 Dec`
  static String dayMonth(DateTime d) => '${d.day} ${monthShort(d)}';

  /// `Sat, 12 Dec`
  static String dowDayMonth(DateTime d) => '${dow(d)}, ${dayMonth(d)}';

  /// `Tue, 8 Dec 2026`
  static String full(DateTime d) => '${dowDayMonth(d)} ${d.year}';

  /// `4:00 PM`
  static String time(DateTime d) {
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final m = d.minute.toString().padLeft(2, '0');
    return '$h:$m ${d.hour >= 12 ? 'PM' : 'AM'}';
  }

  /// True when both fall on the same calendar day.
  static bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  /// Days from today to [d]; negative for the past.
  static int daysFromToday(DateTime d) {
    final t = AppClock.today();
    return DateTime(d.year, d.month, d.day).difference(t).inDays;
  }

  /// `today` / `tomorrow` / `8 Dec`
  static String relativeDay(DateTime d) {
    final diff = daysFromToday(d);
    if (diff == 0) return 'today';
    if (diff == 1) return 'tomorrow';
    return dayMonth(d);
  }

  /// `Today, 10:42 AM` or `7 Dec, 6:40 PM`
  static String dayTime(DateTime d) {
    final diff = daysFromToday(d);
    final day = diff == 0 ? 'Today' : dayMonth(d);
    return '$day, ${time(d)}';
  }

  /// `5 min ago`, `2 hr ago`, or `Today, 2:00 AM` / `7 Dec, 2:00 AM`
  static String ago(DateTime d) {
    final diff = AppClock.now().difference(d);
    if (!diff.isNegative && diff.inMinutes < 60) return '${diff.inMinutes.clamp(1, 59)} min ago';
    if (!diff.isNegative && diff.inHours < 12 && sameDay(d, AppClock.now())) return '${diff.inHours} hr ago';
    return dayTime(d);
  }
}
