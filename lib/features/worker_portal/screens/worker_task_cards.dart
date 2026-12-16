import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/widgets.dart';
import '../../home/widgets/home_widgets.dart';
import '../../orders/providers/orders_provider.dart';
import 'task_confirm.dart';

String taskDetail(Task t) {
  final date = AppDates.dowDayMonth(t.order.packDate);
  final when = t.order.daysAhead > 0
      ? 'For $date'
      : t.order.daysAhead < 0 && !t.item.packed
          ? 'Was due $date'
          : t.order.whenText;
  return '${t.order.storeName} · $when';
}

/// A task still to do, with its "Mark completed" button.
class OpenTaskCard extends StatelessWidget {
  const OpenTaskCard(this.task, {super.key});
  final Task task;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 14),
      child: Column(
        children: [
          TaskRow(
            kg: task.item.kgText,
            title: task.item.vegetable,
            subtitle: taskDetail(task),
            trailing: const AppIcon(AppIcons.right, size: 18),
            onTap: () => context.push(Routes.myTask(task.item.id)),
          ),
          AppButton(label: 'Mark completed', icon: AppIcons.check, onPressed: () => confirmCompleted(context, task)),
        ],
      ),
    );
  }
}

/// Completed or later tasks, listed with a status pill.
class TaskListCard extends StatelessWidget {
  const TaskListCard({super.key, required this.tasks, required this.later});
  final List<Task> tasks;
  final bool later;

  @override
  Widget build(BuildContext context) {
    return ListCard(children: [
      for (final t in tasks)
        TaskRow(
          kg: t.item.kgText,
          title: t.item.vegetable,
          subtitle: taskDetail(t),
          trailing: later
              ? const StatusBadge('Later', BadgeTone.pending)
              : const StatusBadge('Completed', BadgeTone.done),
          onTap: () => context.push(Routes.myTask(t.item.id)),
        ),
    ]);
  }
}
