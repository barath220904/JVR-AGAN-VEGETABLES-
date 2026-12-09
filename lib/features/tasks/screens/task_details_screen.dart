import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/app_exception.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/models/app_user.dart';
import '../../auth/models/role_permissions.dart';
import '../../auth/providers/auth_provider.dart';
import '../../orders/providers/orders_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../../workers/models/worker.dart';
import '../../workers/providers/workforce_provider.dart';
import '../models/task.dart';
import '../widgets/task_widgets.dart';

/// Task details with progress steps. Shared by the worker portal and by managers.
class TaskDetailsScreen extends StatelessWidget {
  const TaskDetailsScreen({super.key, required this.taskId});
  final String taskId;

  Future<void> _setProgress(BuildContext context, WorkTask t, int value) async {
    final workforce = context.read<WorkforceProvider>();
    if (value >= 100) {
      final yes = await showConfirmSheet(
        context,
        title: 'Mark task as completed?',
        message: 'Your manager will be told that ${t.title.toLowerCase()}${t.orderId == null ? '' : ' for order #${t.orderId}'} is finished.',
        confirmLabel: 'Yes, it is done',
        cancelLabel: 'Not yet',
      );
      if (!yes || !context.mounted) return;
    }
    try {
      await workforce.updateProgress(t.id, value);
      if (context.mounted) {
        AppToast.show(context, value >= 100 ? 'Task completed. Manager notified.' : 'Progress updated to $value%');
      }
    } on AppException catch (e) {
      if (context.mounted) AppToast.error(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final workforce = context.watch<WorkforceProvider>();
    final orders = context.watch<OrdersProvider>();
    final auth = context.watch<AuthProvider>();
    final perms = context.watch<SettingsProvider>().permissions;
    final user = auth.user!;
    final isWorker = user.role == UserRole.worker;
    final fallback = isWorker ? Routes.myTasks : Routes.tasks;
    final task = workforce.taskById(taskId);

    if (workforce.isLoading && task == null) {
      return AppScaffold(appBar: WhiteAppBar(title: 'Task details', backFallback: fallback), children: const [SkeletonRows(count: 3)]);
    }
    if (task == null) {
      return AppScaffold(
        appBar: WhiteAppBar(title: 'Task details', backFallback: fallback),
        children: [EmptyState(icon: AppIcons.tasks, title: 'Task not found', actionLabel: 'Back', onAction: () => goBack(context, fallback: fallback))],
      );
    }

    final today = AppClock.today();
    final status = task.statusOn(today);
    final order = task.orderId == null ? null : orders.byId(task.orderId!);
    final team = task.workerIds.map(workforce.workerById).whereType<Worker>().toList();
    final canUpdate = isWorker
        ? task.workerIds.contains(user.workerId)
        : (user.role == UserRole.owner || perms.allows(user.role, Permission.status));
    final dueDay = AppDates.daysFromToday(task.dueAt);
    final finishText = dueDay == 0 ? 'Finish by ${AppDates.time(task.dueAt)} today' : 'Due ${AppDates.dowDayMonth(task.dueAt)}, ${AppDates.time(task.dueAt)}';

    return AppScaffold(
      appBar: WhiteAppBar(title: 'Task details', backFallback: fallback, actions: [StatusBadge(status.label, taskStatusTone(status))]),
      bottomBar: canUpdate && task.progress < 100
          ? ActionBar(children: [
              Expanded(child: AppButton(label: 'Mark task completed', icon: AppIcons.check, onPressed: () => _setProgress(context, task, 100))),
            ])
          : null,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(task.title, style: AppText.barTitle),
              const SizedBox(height: 10),
              if (task.orderId != null) _Line(AppIcons.orders, 'Order #${task.orderId} · ${task.customerName}') else if (task.subtitle != null) _Line(AppIcons.orders, task.subtitle!),
              if (order != null && order.location.isNotEmpty) ...[const SizedBox(height: 10), _Line(AppIcons.pin, order.location)],
              const SizedBox(height: 10),
              _Line(AppIcons.clock, finishText, color: AppColors.blueText, bold: true),
              if (task.priority == TaskPriority.urgent) ...[const SizedBox(height: 10), const StatusBadge('Urgent', BadgeTone.cancelled)],
            ],
          ),
        ),
        if (order != null || task.instructions.isNotEmpty)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (order != null) ...[
                  CapsLabel('Items to ${task.type.verb.toLowerCase()}'),
                  const SizedBox(height: 10),
                  for (final i in order.items) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [Text(i.vegetable, style: AppText.bodyBold), Text('${Money.qty(i.quantity)} ${i.unit}')],
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
                if (task.instructions.isNotEmpty)
                  StatBanner(
                    tone: BannerTone.warning,
                    icon: AppIcons.alert,
                    text: TextSpan(children: [
                      TextSpan(text: 'Note from ${task.assignedBy}: ', style: const TextStyle(fontWeight: FontWeight.w700)),
                      TextSpan(text: task.instructions),
                    ]),
                  ),
              ],
            ),
          ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [const CapsLabel('Progress'), Text('${task.progress}%', style: AppText.num.copyWith(fontSize: 18, fontWeight: FontWeight.w700))],
              ),
              const SizedBox(height: 12),
              AppProgressBar(fraction: task.progress / 100, height: 12),
              if (canUpdate) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    for (final v in const [0, 25, 50, 75, 100]) ...[
                      if (v > 0) const SizedBox(width: 6),
                      Expanded(
                        child: _StepChip(label: '$v%', selected: task.progress == v, onTap: () => _setProgress(context, task, v)),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
        if (team.isNotEmpty)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CapsLabel('Team'),
                for (final w in team)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(children: [
                      Avatar(Avatar.initialsOf(w.name), size: 36),
                      const SizedBox(width: 12),
                      Expanded(child: Text(w.id == user.workerId ? 'You (${w.name})' : w.name, style: AppText.bodyBold)),
                    ]),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.icon, this.text, {this.color = AppColors.muted, this.bold = false});
  final String icon;
  final String text;
  final Color color;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(padding: const EdgeInsets.only(top: 2), child: AppIcon(icon, size: 16, color: color)),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: TextStyle(color: color, fontWeight: bold ? FontWeight.w700 : FontWeight.w400))),
      ],
    );
  }
}

class _StepChip extends StatelessWidget {
  const _StepChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.forest : Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: selected ? AppColors.forest : AppColors.border, width: 1.5),
          ),
          child: Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: selected ? Colors.white : AppColors.muted)),
        ),
      ),
    );
  }
}
