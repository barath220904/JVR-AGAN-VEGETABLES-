import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/routes.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/providers/auth_provider.dart';
import '../../tasks/models/task.dart';
import '../../tasks/widgets/task_widgets.dart';
import '../../workers/providers/workforce_provider.dart';

enum _Tab { today, pending, completed, upcoming }

/// Worker's own tasks, filtered by tab.
class MyTasksScreen extends StatefulWidget {
  const MyTasksScreen({super.key});

  @override
  State<MyTasksScreen> createState() => _MyTasksScreenState();
}

class _MyTasksScreenState extends State<MyTasksScreen> {
  _Tab _tab = _Tab.today;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user!;
    final workforce = context.watch<WorkforceProvider>();
    final today = AppClock.today();
    final mine = workforce.service.tasksFor(user.workerId ?? '', workforce.tasks)..sort((a, b) => a.dueAt.compareTo(b.dueAt));

    bool inTab(WorkTask t) {
      final s = t.statusOn(today);
      return switch (_tab) {
        _Tab.today => DateTime(t.dueAt.year, t.dueAt.month, t.dueAt.day) == today,
        _Tab.pending => s == TaskStatus.pending,
        _Tab.completed => s == TaskStatus.completed,
        _Tab.upcoming => s == TaskStatus.upcoming,
      };
    }

    final list = mine.where(inTab).toList();
    String label(_Tab t) => switch (t) {
          _Tab.today => 'Today',
          _Tab.pending => 'Pending',
          _Tab.completed => 'Completed',
          _Tab.upcoming => 'Upcoming',
        };

    return AppScaffold(
      appBar: const WhiteAppBar(title: 'My tasks', large: true, showBack: false),
      onRefresh: workforce.refresh,
      children: [
        SegmentedTabs<_Tab>(values: _Tab.values, labelOf: label, selected: _tab, onChanged: (t) => setState(() => _tab = t), fontSize: 12),
        if (workforce.isLoading)
          const SkeletonRows(count: 3)
        else if (workforce.hasError)
          ErrorState(onRetry: workforce.load)
        else if (list.isEmpty)
          const EmptyState(icon: AppIcons.tasks, title: 'Nothing here', message: 'New tasks from your manager will show up here.')
        else
          for (final t in list) WorkerTaskCard(task: t, showProgress: false, onTap: () => context.push(Routes.myTask(t.id))),
      ],
    );
  }
}
