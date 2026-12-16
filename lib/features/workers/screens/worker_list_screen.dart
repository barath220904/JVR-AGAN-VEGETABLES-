import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../../orders/providers/orders_provider.dart';
import '../../reports/services/report_service.dart';
import '../providers/workforce_provider.dart';

/// The team with today's progress; tap a person to edit them.
class WorkerListScreen extends StatelessWidget {
  const WorkerListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final workforce = context.watch<WorkforceProvider>();
    final orders = context.watch<OrdersProvider>();
    final stats = ReportService.today(workforce.workers, orders.todayTasks);

    return AppScaffold(
      appBar: const WhiteAppBar(title: 'Workers', backFallback: Routes.more),
      fab: AppFab(label: 'Add worker', icon: AppIcons.userPlus, onPressed: () => context.push(Routes.newWorker)),
      children: [
        AsyncSection(
          status: workforce.status,
          onRetry: workforce.load,
          builder: (context) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: gapped([
              if (workforce.managers.isNotEmpty) ...[
                const SectionHeader('Manager'),
                ListCard(children: [
                  for (final m in workforce.managers)
                    ListRow(
                      leading: Avatar(Avatar.initialsOf(m.name)),
                      title: m.name,
                      subtitle: '+91 ${m.phone}',
                      trailing: const StatusBadge('Manager', BadgeTone.done),
                      onTap: () => context.push(Routes.worker(m.id)),
                    ),
                ]),
              ],
              const SectionHeader('Workers'),
              ListCard(children: [
                for (final s in stats)
                  ListRow(
                    leading: s.worker.onDuty
                        ? Avatar(Avatar.initialsOf(s.worker.name))
                        : Avatar.grey(Avatar.initialsOf(s.worker.name)),
                    title: s.worker.name,
                    subtitle: s.worker.onDuty ? 'Today: ${s.done} of ${s.given} tasks done' : 'On leave',
                    trailing: s.worker.onDuty && s.given > 0
                        ? Text('${s.pct}%', style: AppText.num.copyWith(fontWeight: FontWeight.w700))
                        : null,
                    onTap: () => context.push(Routes.worker(s.worker.id)),
                  ),
              ]),
            ]),
          ),
        ),
      ],
    );
  }
}
