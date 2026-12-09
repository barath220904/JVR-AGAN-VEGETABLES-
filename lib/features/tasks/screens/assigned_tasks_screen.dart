import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/routes.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/models/app_user.dart';
import '../../auth/models/role_permissions.dart';
import '../../auth/providers/auth_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../../workers/models/worker.dart';
import '../../workers/providers/workforce_provider.dart';
import '../models/task.dart';
import '../widgets/task_widgets.dart';

/// Owner/manager view of every task with status filters.
class AssignedTasksScreen extends StatefulWidget {
  const AssignedTasksScreen({super.key});

  @override
  State<AssignedTasksScreen> createState() => _AssignedTasksScreenState();
}

class _AssignedTasksScreenState extends State<AssignedTasksScreen> {
  TaskStatus? _filter;

  @override
  Widget build(BuildContext context) {
    final workforce = context.watch<WorkforceProvider>();
    final role = context.watch<AuthProvider>().role!;
    final perms = context.watch<SettingsProvider>().permissions;
    final canAssign = role == UserRole.owner || perms.allows(role, Permission.assign);
    final today = AppClock.today();

    final all = [...workforce.tasks]..sort((a, b) {
        final ra = a.statusOn(today) == TaskStatus.completed ? 1 : 0;
        final rb = b.statusOn(today) == TaskStatus.completed ? 1 : 0;
        return ra != rb ? ra.compareTo(rb) : a.dueAt.compareTo(b.dueAt);
      });
    int count(TaskStatus? s) => s == null ? all.length : all.where((t) => t.statusOn(today) == s).length;
    final list = all.where((t) => _filter == null || t.statusOn(today) == _filter).toList();

    return AppScaffold(
      appBar: WhiteAppBar(
        title: 'Assigned tasks',
        large: true,
        showBack: role == UserRole.owner,
        backFallback: Routes.more,
        actions: [
          if (canAssign) IconBtn(icon: AppIcons.users, semanticLabel: 'Workers', onPressed: () => context.push(Routes.workers)),
        ],
      ),
      fab: canAssign ? AppFab(label: 'Assign task', icon: AppIcons.plus, onPressed: () => context.push(Routes.assignTask)) : null,
      onRefresh: workforce.refresh,
      children: [
        FilterChips<TaskStatus?>(
          values: const [null, TaskStatus.pending, TaskStatus.inProgress, TaskStatus.completed],
          labelOf: (s) => s?.label ?? 'All',
          selected: _filter,
          countOf: count,
          onChanged: (s) => setState(() => _filter = s),
        ),
        if (workforce.isLoading)
          const SkeletonRows(count: 4)
        else if (workforce.hasError)
          ErrorState(onRetry: workforce.load)
        else if (list.isEmpty)
          EmptyState(
            icon: AppIcons.tasks,
            title: 'No tasks here',
            message: 'Assign a task to a worker to see it here.',
            actionLabel: canAssign ? 'Assign task' : null,
            onAction: () => context.push(Routes.assignTask),
          )
        else
          for (final t in list)
            AssignedTaskCard(
              task: t,
              workers: t.workerIds.map(workforce.workerById).whereType<Worker>().toList(),
              onTap: () => context.push(Routes.task(t.id)),
            ),
      ],
    );
  }
}
