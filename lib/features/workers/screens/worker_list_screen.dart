import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/widgets.dart';
import '../../dashboard/widgets/dashboard_widgets.dart';
import '../models/worker.dart';
import '../providers/workforce_provider.dart';

class WorkerListScreen extends StatefulWidget {
  const WorkerListScreen({super.key});

  @override
  State<WorkerListScreen> createState() => _WorkerListScreenState();
}

class _WorkerListScreenState extends State<WorkerListScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WorkforceProvider>();
    final q = _query.trim().toLowerCase();
    final list = provider.workers
        .where((w) => q.isEmpty || w.name.toLowerCase().contains(q) || w.role.title.toLowerCase().contains(q))
        .toList();

    return AppScaffold(
      appBar: WhiteAppBar(
        title: 'Workers',
        backFallback: Routes.more,
        actions: [IconBtn(icon: AppIcons.tasks, semanticLabel: 'Assigned tasks', onPressed: () => context.push(Routes.tasks))],
      ),
      fab: AppFab(label: 'Add worker', icon: AppIcons.userPlus, onPressed: () => context.push(Routes.newWorker)),
      onRefresh: provider.refresh,
      children: [
        if (provider.hasError)
          ErrorState(onRetry: provider.load)
        else if (provider.isLoading)
          const SkeletonRows(count: 5)
        else ...[
          TileRow(tiles: [
            KpiCard(label: 'Workers', value: '${provider.workers.length}', centered: true),
            KpiCard(label: 'On duty', value: '${provider.onDutyCount}', valueColor: AppColors.green, centered: true),
            KpiCard(label: 'On leave', value: '${provider.onLeaveCount}', valueColor: AppColors.amberText, centered: true),
          ]),
          AppSearchField(hint: 'Search worker by name or role', onChanged: (v) => setState(() => _query = v)),
          if (list.isEmpty)
            EmptyState(
              icon: AppIcons.users,
              title: _query.isEmpty ? 'No workers yet' : 'No matching workers',
              message: _query.isEmpty ? 'Add your first worker to assign tasks.' : 'Try a different name or role.',
              actionLabel: _query.isEmpty ? 'Add worker' : null,
              onAction: () => context.push(Routes.newWorker),
            )
          else
            ListCard(children: [for (final w in list) _WorkerRow(worker: w, provider: provider)]),
        ],
      ],
    );
  }
}

class _WorkerRow extends StatelessWidget {
  const _WorkerRow({required this.worker, required this.provider});
  final Worker worker;
  final WorkforceProvider provider;

  @override
  Widget build(BuildContext context) {
    final a = provider.availability(worker);
    final n = provider.tasksTodayFor(worker);
    final sub = a == WorkerAvailability.onLeave
        ? '${worker.role.title} · ${worker.backOn == null ? 'on leave' : 'back on ${AppDates.dayMonth(worker.backOn!)}'}'
        : '${worker.role.title} · $n task${n == 1 ? '' : 's'}${a == WorkerAvailability.busy ? ' today' : ''}';
    final badge = switch (a) {
      WorkerAvailability.busy => const StatusBadge('Busy', BadgeTone.progress),
      WorkerAvailability.available => const StatusBadge('Available', BadgeTone.done),
      WorkerAvailability.onLeave => const StatusBadge('On leave', BadgeTone.grey),
    };
    return ListRow(
      onTap: () => context.push(Routes.worker(worker.id)),
      leading: a == WorkerAvailability.onLeave ? Avatar.grey(Avatar.initialsOf(worker.name)) : Avatar(Avatar.initialsOf(worker.name)),
      title: worker.name,
      subtitle: sub,
      trailing: badge,
    );
  }
}
