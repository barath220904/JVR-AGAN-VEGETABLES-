/// Single source of "now". The mock data is anchored on the design's date
/// (Tue, 8 Dec 2026, 11:30 AM). When the backend is connected, flip [useRealTime].
abstract final class AppClock {
  static bool useRealTime = false;
  static final DateTime _mockNow = DateTime(2026, 12, 8, 11, 30);

  static DateTime now() => useRealTime ? DateTime.now() : _mockNow;
  static DateTime today() {
    final n = now();
    return DateTime(n.year, n.month, n.day);
  }
}
