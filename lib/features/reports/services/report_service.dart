import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../orders/models/order.dart';
import '../../orders/providers/orders_provider.dart';
import '../../workers/models/worker.dart';

/// Share of [done] in [all] as a whole percentage.
int percent(num done, num all) => all == 0 ? 0 : (done * 100 / all).round();

/// What one worker did in a period.
class WorkerStat {
  const WorkerStat({required this.worker, required this.done, required this.given, required this.kg, this.tasks = const []});

  final Worker worker;
  final int done;
  final int given;

  /// Kilograms packed.
  final double kg;

  /// The individual tasks (daily view only).
  final List<Task> tasks;

  /// Tasks still to do.
  int get left => given - done;
  /// Percentage done.
  int get pct => percent(done, given);
}

/// Numbers behind the Home screens, Reports and the Excel files.
abstract final class ReportService {
  /// Kilograms of the lines already packed.
  static double packedKg(Iterable<Task> tasks) => tasks.where((t) => t.item.packed).fold(0, (s, t) => s + t.item.kg);

  /// Today's work for each of [workers].
  static List<WorkerStat> today(List<Worker> workers, List<Task> todayTasks) => [
        for (final w in workers) _stat(w, todayTasks.where((t) => t.item.workerId == w.id).toList()),
      ];

  /// Figures for one worker from their tasks.
  static WorkerStat _stat(Worker w, List<Task> mine) => WorkerStat(
        worker: w,
        done: mine.where((t) => t.item.packed).length,
        given: mine.length,
        kg: packedKg(mine),
        tasks: mine,
      );

  /// This month for each of [workers]: earlier days plus today.
  static List<WorkerStat> month(List<Worker> workers, List<WorkerTotal> earlier, List<Task> todayTasks) => [
        for (final s in today(workers, todayTasks))
          () {
            final e = earlier.where((t) => t.workerId == s.worker.id).firstOrNull;
            return WorkerStat(
                worker: s.worker, done: s.done + (e?.done ?? 0), given: s.given + (e?.given ?? 0), kg: s.kg + (e?.kg ?? 0));
          }(),
      ];

  /// One row per day of this month, oldest first, ending with today.
  static List<DayTotal> days(List<DayTotal> earlier, List<Order> todayOrders) {
    final now = AppClock.today();
    return [
      ...earlier.where((d) => d.date.month == now.month && d.date.year == now.year && d.date.isBefore(now)),
      DayTotal(
        date: now,
        orders: todayOrders.length,
        kg: packedKg(todayOrders.expand((o) => o.items.map((i) => (order: o, item: i)))).round(),
      ),
    ]..sort((a, b) => a.date.compareTo(b.date));
  }

  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December' //
  ];

  /// `December 2026`
  static String monthName(DateTime d) => '${_months[d.month - 1]} ${d.year}';

  /// `December 2026 (1 to 8 Dec)`
  static String monthPeriod(DateTime d) => '${monthName(d)} (1 to ${d.day} ${AppDates.monthShort(d)})';
}
