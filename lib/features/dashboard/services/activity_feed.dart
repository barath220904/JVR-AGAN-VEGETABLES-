import '../../../core/utils/date_format.dart';
import '../../orders/models/order.dart';
import '../../tasks/models/task.dart';
import '../../workers/models/worker.dart';

class ActivityItem {
  const ActivityItem({required this.actor, required this.text, required this.at});
  final String actor;
  final String text;
  final DateTime at;
}

/// Builds the "Recent activity" list on the owner dashboard from orders and tasks.
class ActivityFeed {
  const ActivityFeed();

  List<ActivityItem> recent(
    Iterable<Order> orders,
    Iterable<WorkTask> tasks,
    Iterable<Worker> workers, {
    required DateTime now,
    int limit = 3,
  }) {
    String workerName(List<String> ids) {
      for (final id in ids) {
        for (final w in workers) {
          if (w.id == id) return w.name;
        }
      }
      return 'Team';
    }

    final out = <ActivityItem>[];
    for (final o in orders) {
      if (!o.placedAt.isAfter(now)) {
        final day = AppDates.daysFromToday(o.deliveryAt) > 0 ? ' for ${AppDates.dowDayMonth(o.deliveryAt)}' : '';
        out.add(ActivityItem(actor: o.placedBy.split(' ').first, text: 'created Order #${o.id}$day', at: o.placedAt));
      }
      final started = o.startedAt;
      if (started != null && !started.isAfter(now)) {
        out.add(ActivityItem(actor: workerName(o.workerIds), text: 'started Order #${o.id}', at: started));
      }
    }
    for (final t in tasks) {
      final done = t.completedAt;
      if (done != null && !done.isAfter(now)) {
        out.add(ActivityItem(actor: workerName(t.workerIds), text: 'completed ${t.title.toLowerCase()}', at: done));
      }
    }
    out.sort((a, b) => b.at.compareTo(a.at));
    return out.take(limit).toList();
  }
}
