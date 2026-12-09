enum TaskType {
  loading('Loading', 'Load'),
  weighing('Weighing', 'Weigh'),
  sorting('Sorting', 'Sort'),
  delivery('Delivery', 'Deliver'),
  packing('Packing', 'Pack');

  const TaskType(this.label, this.verb);
  final String label;
  final String verb;
}

enum TaskPriority {
  low('Low'),
  normal('Normal'),
  urgent('Urgent');

  const TaskPriority(this.label);
  final String label;
}

enum TaskStatus {
  pending('Pending'),
  inProgress('In Progress'),
  completed('Completed'),
  upcoming('Upcoming');

  const TaskStatus(this.label);
  final String label;
}

class WorkTask {
  const WorkTask({
    required this.id,
    required this.title,
    required this.type,
    required this.workerIds,
    required this.dueAt,
    this.orderId,
    this.customerName = '',
    this.priority = TaskPriority.normal,
    this.progress = 0,
    this.instructions = '',
    this.assignedBy = 'Suresh',
    this.completedAt,
    this.subtitle,
  });

  final String id;
  final String title;
  final TaskType type;
  final List<String> workerIds;
  final DateTime dueAt;
  final String? orderId;
  final String customerName;
  final TaskPriority priority;

  /// 0-100.
  final int progress;
  final String instructions;
  final String assignedBy;
  final DateTime? completedAt;

  /// Optional custom caption (e.g. incoming stock tasks without an order).
  final String? subtitle;

  /// Derived: 100 = completed, >0 = in progress, 0 = pending (or upcoming when
  /// due after today).
  TaskStatus statusOn(DateTime today) {
    if (progress >= 100) return TaskStatus.completed;
    if (progress > 0) return TaskStatus.inProgress;
    final dueDay = DateTime(dueAt.year, dueAt.month, dueAt.day);
    return dueDay.isAfter(today) ? TaskStatus.upcoming : TaskStatus.pending;
  }

  WorkTask copyWith({int? progress, DateTime? completedAt}) => WorkTask(
        id: id,
        title: title,
        type: type,
        workerIds: workerIds,
        dueAt: dueAt,
        orderId: orderId,
        customerName: customerName,
        priority: priority,
        progress: progress ?? this.progress,
        instructions: instructions,
        assignedBy: assignedBy,
        completedAt: completedAt ?? this.completedAt,
        subtitle: subtitle,
      );
}

class NewTaskInput {
  const NewTaskInput({
    required this.orderId,
    required this.type,
    required this.priority,
    required this.dueAt,
    required this.workerIds,
    required this.instructions,
    required this.assignedBy,
  });

  final String orderId;
  final TaskType type;
  final TaskPriority priority;
  final DateTime dueAt;
  final List<String> workerIds;
  final String instructions;
  final String assignedBy;
}
