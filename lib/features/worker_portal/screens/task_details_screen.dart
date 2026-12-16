import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/tr.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/providers/auth_provider.dart';
import '../../orders/providers/orders_provider.dart';
import '../../workers/providers/workforce_provider.dart';
import 'task_confirm.dart';

/// One task in large text, the other items on the order, and the button to finish it.
class TaskDetailsScreen extends StatelessWidget {
  const TaskDetailsScreen({super.key, required this.itemId});
  final String itemId;

  @override
  Widget build(BuildContext context) {
    final tr = Tr.of(context);
    final orders = context.watch<OrdersProvider>();
    final workforce = context.watch<WorkforceProvider>();
    final found = orders.taskById(itemId);
    // A worker only ever sees their own task.
    final task = found?.item.workerId == context.watch<AuthProvider>().user?.workerId ? found : null;
    final others = task == null ? const [] : task.order.items.where((i) => i.id != itemId).toList();
    final today = task != null && task.order.daysAhead <= 0;

    return AppScaffold(
      appBar: WhiteAppBar(
        title: tr('Task details', 'வேலை விவரம்'),
        backFallback: Routes.myTasks,
        actions: [
          if (task != null)
            task.item.packed
                ? StatusBadge(tr('Completed', 'முடிந்தது'), BadgeTone.done)
                : StatusBadge(today ? tr('To do', 'செய்ய') : tr('Later', 'பிறகு'), BadgeTone.pending),
        ],
      ),
      bottomBar: task == null
          ? null
          : ActionBar(children: [
              Expanded(
                child: !task.item.packed && today
                    ? AppButton(
                        label: tr('Mark completed', 'முடிந்தது என குறி'), icon: AppIcons.check, onPressed: () => confirmCompleted(context, task))
                    : AppButton(
                        label: tr('Back to my tasks', 'என் வேலைகளுக்கு திரும்பு'),
                        kind: ButtonKind.outline,
                        onPressed: () => goBack(context, fallback: Routes.myTasks)),
              ),
            ]),
      children: [
        if (orders.isLoading)
          const SkeletonRows(count: 2)
        else if (orders.hasError)
          tr.error(orders.load)
        else if (task == null)
          EmptyState(icon: AppIcons.tasks, title: tr('Task not found', 'வேலை கிடைக்கவில்லை'))
        else ...[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: gapped([
                Text('${tr.vegetable(task.item.vegetable)} · ${task.item.kgText} ${tr.kg}', style: AppText.xl.copyWith(fontSize: 30)),
                Text(task.order.storeName, style: AppText.heading),
                Row(children: [
                  const AppIcon(AppIcons.clock, size: 16, color: AppColors.muted),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${tr('Order', 'ஆர்டர்')} #${task.order.id} · ${tr('Pack for', 'பேக் செய்ய:')} '
                      '${today ? tr('today', 'இன்று') : tr.dowDayMonth(task.order.packDate)}',
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ),
                ]),
              ], gap: 6),
            ),
          ),
          if (others.isNotEmpty) ...[
            SectionHeader(tr('Also on this order', 'இதே ஆர்டரில்')),
            ListCard(children: [
              for (final i in others)
                ListRow(
                  leading: Avatar(Avatar.initialsOf(workforce.nameOf(i.workerId) ?? '?')),
                  title: workforce.nameOf(i.workerId) ?? tr('No worker yet', 'பணியாளர் இல்லை'),
                  trailing: Text(tr.item(i.vegetable, i.kgText), style: AppText.caption),
                ),
            ]),
          ],
        ],
      ],
    );
  }
}
