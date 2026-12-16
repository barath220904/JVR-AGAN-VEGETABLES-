import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/tr.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/providers/auth_provider.dart';
import '../../home/widgets/home_widgets.dart';
import '../../orders/providers/orders_provider.dart';
import '../../reports/services/report_service.dart';
import '../../workers/providers/workforce_provider.dart';
import 'worker_task_cards.dart';

/// The worker's home: today's count, then overdue, current, finished and later tasks.
class WorkerHomeScreen extends StatelessWidget {
  const WorkerHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tr = Tr.of(context);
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
        title: '${tr('Vanakkam', 'வணக்கம்')}, ${user?.firstName ?? ''}',
        subtitle: '${tr.full(AppClock.now())} · ${tr('Worker', 'பணியாளர்')}',
        bellLabel: tr('Notifications', 'அறிவிப்பு'),
        doneLabel: tr('Done', 'முடிந்தது'),
        showDot: mine.any((t) => t.order.daysAhead <= 0 && !t.item.packed),
        onBell: () => context.go(Routes.workerNotifications),
        left: HomeStat(value: '${today.length}', label: tr('Tasks', 'வேலைகள்'), sub: tr('today', 'இன்று'), route: Routes.myTasks),
        right: HomeStat(value: '${todo.length}', label: tr('Left', 'மீதம்'), sub: '${Money.format(leftKg)} ${tr.kg}', route: Routes.myTasks),
        pct: percent(finished.length, today.length),
        pctRoute: Routes.myTasks,
      ),
      error: tr.error(() {
        orders.load();
        context.read<WorkforceProvider>().load();
      }),
      children: [
        if (overdue.isNotEmpty) ...[SectionHeader(tr('Overdue', 'தாமதமானவை')), for (final t in overdue) OpenTaskCard(t)],
        SectionHeader(tr('To do now', 'இப்போது செய்ய வேண்டியவை')),
        if (todo.isEmpty)
          AppCard(
              child: Text(tr('All your tasks for today are completed.', 'இன்றைய எல்லா வேலைகளும் முடிந்தன.'), style: AppText.bodyBold))
        else
          for (final t in todo) OpenTaskCard(t),
        if (finished.isNotEmpty) ...[SectionHeader(tr('Completed today', 'இன்று முடித்தவை')), TaskListCard(tasks: finished, later: false)],
        if (later.isNotEmpty) ...[SectionHeader(tr('Coming later', 'அடுத்து வருபவை')), TaskListCard(tasks: later, later: true)],
      ],
    );
  }
}
