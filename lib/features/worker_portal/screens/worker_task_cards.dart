import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/tr.dart';
import '../../../core/router/routes.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/widgets.dart';
import '../../home/widgets/home_widgets.dart';
import '../../orders/providers/orders_provider.dart';
import 'task_confirm.dart';

/// The second line of a task: the store and when it is due.
String taskDetail(Task t, Tr tr) {
  final date = tr.dowDayMonth(t.order.packDate);
  final when = t.order.daysAhead > 0
      ? tr('For $date', '$date அன்று')
      : t.order.daysAhead < 0 && !t.item.packed
          ? tr('Was due $date', '$date அன்றே முடிக்க வேண்டியது')
          : tr(t.order.whenText, 'ஆர்டர் நேரம் ${AppDates.time(t.order.placedAt)}');
  return '${t.order.storeName} · $when';
}

/// A task still to do, with its "Mark completed" button.
class OpenTaskCard extends StatelessWidget {
  const OpenTaskCard(this.task, {super.key});
  final Task task;

  @override
  Widget build(BuildContext context) {
    final tr = Tr.of(context);
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 14),
      child: Column(
        children: [
          TaskRow(
            kg: task.item.kgText,
            title: tr.vegetable(task.item.vegetable),
            unit: tr.kg,
            subtitle: taskDetail(task, tr),
            trailing: const AppIcon(AppIcons.right, size: 18),
            onTap: () => context.push(Routes.myTask(task.item.id)),
          ),
          AppButton(label: tr('Mark completed', 'முடிந்தது என குறி'), icon: AppIcons.check, onPressed: () => confirmCompleted(context, task)),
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
    final tr = Tr.of(context);
    return ListCard(children: [
      for (final t in tasks)
        TaskRow(
          kg: t.item.kgText,
          title: tr.vegetable(t.item.vegetable),
          unit: tr.kg,
          subtitle: taskDetail(t, tr),
          trailing: later
              ? StatusBadge(tr('Later', 'பிறகு'), BadgeTone.pending)
              : StatusBadge(tr('Completed', 'முடிந்தது'), BadgeTone.done),
          onTap: () => context.push(Routes.myTask(t.item.id)),
        ),
    ]);
  }
}
