import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/providers/auth_provider.dart';
import '../../dashboard/widgets/dashboard_widgets.dart';
import '../../tasks/models/task.dart';
import '../../tasks/widgets/task_widgets.dart';
import '../../workers/providers/workforce_provider.dart';

/// Worker home: today's tasks and upcoming assignments. No money, no settings.
class WorkerDashboardScreen extends StatelessWidget {
  const WorkerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user!;
    final workforce = context.watch<WorkforceProvider>();
    final today = AppClock.today();
    final worker = workforce.workerById(user.workerId);
    final mine = workforce.service.tasksFor(user.workerId ?? '', workforce.tasks);
    final todays = workforce.service.todayFor(user.workerId ?? '', workforce.tasks, today)
      ..sort((a, b) => a.dueAt.compareTo(b.dueAt));
    TaskStatus st(WorkTask t) => t.statusOn(today);
    final pending = todays.where((t) => st(t) == TaskStatus.pending).length;
    final working = todays.where((t) => st(t) == TaskStatus.inProgress).length;
    final done = todays.where((t) => st(t) == TaskStatus.completed).length;
    final upcoming = mine.where((t) => st(t) == TaskStatus.upcoming).toList()..sort((a, b) => a.dueAt.compareTo(b.dueAt));

    return AppScaffold(
      appBar: GreenAppBar(
        title: 'Hello, ${user.firstName}',
        subtitle: '${worker?.role.title ?? 'Worker'} · ${AppDates.full(today)}',
        actions: const [BellButton(worker: true)],
      ),
      onRefresh: workforce.refresh,
      children: [
        if (workforce.isLoading)
          const SkeletonRows(count: 3)
        else if (workforce.hasError)
          ErrorState(onRetry: workforce.load)
        else ...[
          HeroCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Today's tasks", style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xE6FFFFFF))),
                Text('${todays.length} task${todays.length == 1 ? '' : 's'}',
                    style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -0.6, color: Colors.white)),
                const SizedBox(height: 10),
                AppProgressBar(fraction: workforce.service.progressPercent(todays) / 100, onDark: true),
                const SizedBox(height: 8),
                Text('$done done · $working in progress · $pending waiting', style: const TextStyle(fontSize: 13)),
              ],
            ),
          ),
          TileRow(tiles: [
            CountTile(label: 'Pending', value: pending, color: AppColors.amberText, onTap: () => context.go(Routes.myTasks)),
            CountTile(label: 'Working', value: working, color: AppColors.blueText, onTap: () => context.go(Routes.myTasks)),
            CountTile(label: 'Done', value: done, color: AppColors.green, onTap: () => context.go(Routes.myTasks)),
          ]),
          SectionHeader("Today's tasks", actionLabel: 'See all', onAction: () => context.go(Routes.myTasks)),
          if (todays.isEmpty)
            const EmptyState(icon: AppIcons.tasks, title: 'No tasks today', message: 'New tasks from your manager will show up here.')
          else
            for (final t in todays) WorkerTaskCard(task: t, compact: true, onTap: () => context.push(Routes.myTask(t.id))),
          if (upcoming.isNotEmpty) ...[
            const SectionHeader('Upcoming assignments'),
            ListCard(children: [
              for (final t in upcoming)
                ListRow(
                  leading: const IconBox(AppIcons.calendar, tone: IconTone.blue),
                  title: t.title,
                  subtitle: '${AppDates.dowDayMonth(t.dueAt)} · ${AppDates.time(t.dueAt)}',
                  onTap: () => context.push(Routes.myTask(t.id)),
                ),
            ]),
          ],
        ],
      ],
    );
  }
}
