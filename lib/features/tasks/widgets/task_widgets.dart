import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/widgets.dart';
import '../../workers/models/worker.dart';
import '../models/task.dart';

BadgeTone taskStatusTone(TaskStatus s) => switch (s) {
      TaskStatus.pending => BadgeTone.pending,
      TaskStatus.inProgress => BadgeTone.progress,
      TaskStatus.completed => BadgeTone.done,
      TaskStatus.upcoming => BadgeTone.grey,
    };

/// "Today 2:30 PM" / "Sun, 13 Dec, 4:00 AM"
String taskDueText(WorkTask t) {
  final days = AppDates.daysFromToday(t.dueAt);
  if (days == 0) return 'Today ${AppDates.time(t.dueAt)}';
  return '${AppDates.dowDayMonth(t.dueAt)}, ${AppDates.time(t.dueAt)}';
}

/// Task card used on the worker's Home and My tasks screens.
class WorkerTaskCard extends StatelessWidget {
  const WorkerTaskCard({super.key, required this.task, required this.onTap, this.showProgress = true, this.compact = false});

  final WorkTask task;
  final VoidCallback onTap;
  final bool showProgress;

  /// Home variant: one line of detail with the due time.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final status = task.statusOn(AppClock.today());
    final done = status == TaskStatus.completed;
    final detail = task.subtitle ??
        (task.orderId == null ? task.customerName : 'Order #${task.orderId} · ${task.customerName}');
    final when = done
        ? 'Done at ${AppDates.time(task.completedAt ?? task.dueAt)}'
        : (AppDates.daysFromToday(task.dueAt) == 0 ? 'By ${AppDates.time(task.dueAt)} today' : '${AppDates.dowDayMonth(task.dueAt)}, ${AppDates.time(task.dueAt)}');
    return AppCard(
      onTap: onTap,
      opacity: compact && done ? .8 : 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(task.title, style: AppText.bodyBold)),
              const SizedBox(width: 8),
              StatusBadge(status.label, taskStatusTone(status)),
            ],
          ),
          const SizedBox(height: 10),
          Text(compact ? (done ? when : '$detail · ${when.toLowerCase().replaceFirst('by', 'by')}') : detail, style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
          if (!compact) ...[
            const SizedBox(height: 10),
            Row(children: [
              const AppIcon(AppIcons.clock, size: 14, color: AppColors.muted),
              const SizedBox(width: 6),
              Text(when, style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
            ]),
          ],
          if (showProgress && status == TaskStatus.inProgress) ...[
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: AppProgressBar(fraction: task.progress / 100)),
              const SizedBox(width: 10),
              Text('${task.progress}%', style: AppText.num.copyWith(fontSize: 12, fontWeight: FontWeight.w700)),
            ]),
          ],
        ],
      ),
    );
  }
}

/// Task card used by owner/manager on the Assigned tasks list.
class AssignedTaskCard extends StatelessWidget {
  const AssignedTaskCard({super.key, required this.task, required this.workers, required this.onTap});

  final WorkTask task;
  final List<Worker> workers;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = task.statusOn(AppClock.today());
    final names = workers.map((w) => w.name).join(', ');
    final first = workers.isEmpty ? '?' : Avatar.initialsOf(workers.first.name);
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(task.title, style: AppText.bodyBold)),
              const SizedBox(width: 8),
              StatusBadge(status.label, taskStatusTone(status)),
            ],
          ),
          const SizedBox(height: 10),
          Text(task.orderId == null ? (task.subtitle ?? task.customerName) : 'Order #${task.orderId} · ${task.customerName}',
              style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
          const SizedBox(height: 10),
          Row(children: [
            Avatar(first, size: 28),
            const SizedBox(width: 10),
            Expanded(child: Text(names, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.small)),
            Text(taskDueText(task), style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: AppProgressBar(fraction: task.progress / 100)),
            const SizedBox(width: 10),
            Text('${task.progress}%', style: AppText.num.copyWith(fontSize: 12, fontWeight: FontWeight.w700)),
          ]),
        ],
      ),
    );
  }
}
