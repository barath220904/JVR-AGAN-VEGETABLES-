import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/providers/auth_provider.dart';
import '../../home/widgets/home_widgets.dart';
import '../../orders/providers/orders_provider.dart';
import '../../reports/services/report_service.dart';
import 'worker_task_cards.dart';

class WorkerHomeScreen extends StatelessWidget {
  const WorkerHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrdersProvider>();
    final user = context.watch<AuthProvider>().user;
    final mine = orders.tasksOf(user?.workerId);
    final today = mine.where((t) => t.order.daysAhead == 0).toList();
    final todo = today.where((t) => !t.item.packed).toList();
    final finished = today.where((t) => t.item.packed).toList();
    final later = mine.where((t) => t.order.daysAhead > 0).toList();
    final overdue = mine.where((t) => t.order.daysAhead < 0 && !t.item.packed).toList()
      ..sort((a, b) => a.order.packDate.compareTo(b.order.packDate));
    final leftKg = todo.fold<double>(0, (s, t) => s + t.item.kg);

    return HomeScaffold(
      header: HomeHeader(
        title: 'Vanakkam, ${user?.firstName ?? ''}',
        subtitle: '${AppDates.full(AppClock.now())} · Worker',
        bellLabel: 'Notifications',
        showDot: mine.any((t) => t.order.daysAhead <= 0 && !t.item.packed),
        onBell: () => context.go(Routes.workerNotifications),
        left: HomeStat(value: '${today.length}', label: 'Tasks', sub: 'today', route: Routes.myTasks),
        right: HomeStat(value: '${todo.length}', label: 'Left', sub: '${Money.format(leftKg)} kg', route: Routes.myTasks),
        pct: percent(finished.length, today.length),
        pctRoute: Routes.myTasks,
      ),
      children: [
        if (overdue.isNotEmpty) ...[const SectionHeader('Overdue'), for (final t in overdue) OpenTaskCard(t)],
        const SectionHeader('To do now'),
        if (todo.isEmpty)
          const AppCard(child: Text('All your tasks for today are completed.', style: AppText.bodyBold))
        else
          for (final t in todo) OpenTaskCard(t),
        if (finished.isNotEmpty) ...[const SectionHeader('Completed today'), TaskListCard(tasks: finished, later: false)],
        if (later.isNotEmpty) ...[const SectionHeader('Coming later'), TaskListCard(tasks: later, later: true)],
      ],
    );
  }
}
