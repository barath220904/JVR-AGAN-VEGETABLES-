import '../../workers/models/worker.dart';
import '../models/task.dart';

class TaskGroupProgress {
  const TaskGroupProgress(this.label, this.done, this.total);
  final String label;
  final int done;
  final int total;
  double get fraction => total == 0 ? 0 : done / total;
}

/// Worker availability and task roll-ups.
class TaskService {
  const TaskService();

  List<WorkTask> tasksFor(String workerId, Iterable<WorkTask> all) =>
      all.where((t) => t.workerIds.contains(workerId)).toList();

  /// Tasks due today (any status) for [workerId].
  List<WorkTask> todayFor(String workerId, Iterable<WorkTask> all, DateTime today) => tasksFor(workerId, all)
      .where((t) => DateTime(t.dueAt.year, t.dueAt.month, t.dueAt.day) == today)
      .toList();

  /// Busy when a task is in progress; on leave when off duty; otherwise available.
  WorkerAvailability availability(Worker w, Iterable<WorkTask> all, DateTime today) {
    if (!w.onDuty) return WorkerAvailability.onLeave;
    final busy = todayFor(w.id, all, today).any((t) => t.statusOn(today) == TaskStatus.inProgress);
    return busy ? WorkerAvailability.busy : WorkerAvailability.available;
  }

  int progressPercent(Iterable<WorkTask> tasks) {
    if (tasks.isEmpty) return 0;
    return (tasks.fold(0, (s, t) => s + t.progress) / tasks.length).round();
  }

  /// "Today's work" bars on the Manager dashboard, grouped by task type.
  List<TaskGroupProgress> todaysWork(Iterable<WorkTask> all, DateTime today) {
    final todays = all.where((t) => DateTime(t.dueAt.year, t.dueAt.month, t.dueAt.day) == today);
    const groups = {
      'Loading': [TaskType.loading],
      'Weighing and grading': [TaskType.weighing, TaskType.sorting],
      'Deliveries': [TaskType.delivery],
      'Packing': [TaskType.packing],
    };
    final out = <TaskGroupProgress>[];
    groups.forEach((label, types) {
      final list = todays.where((t) => types.contains(t.type)).toList();
      if (list.isEmpty) return;
      out.add(TaskGroupProgress(label, list.where((t) => t.progress >= 100).length, list.length));
    });
    return out;
  }
}
