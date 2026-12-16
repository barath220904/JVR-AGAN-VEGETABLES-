import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/providers/auth_provider.dart';
import '../../orders/providers/orders_provider.dart';
import '../../orders/widgets/order_widgets.dart';
import '../../reports/services/report_service.dart';
import '../../workers/providers/workforce_provider.dart';
import '../widgets/home_widgets.dart';

/// The manager's home: today's progress and the items that still need a worker.
class ManagerHomeScreen extends StatefulWidget {
  const ManagerHomeScreen({super.key});

  @override
  State<ManagerHomeScreen> createState() => _ManagerHomeScreenState();
}

class _ManagerHomeScreenState extends State<ManagerHomeScreen> {
  /// Items given a worker here stay listed, so a wrong tap can be corrected.
  final _given = <String>{};

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrdersProvider>();
    final workforce = context.watch<WorkforceProvider>();
    final user = context.watch<AuthProvider>().user;

    final tasks = orders.todayTasks;
    final done = tasks.where((t) => t.item.packed).length;
    final soon = orders.tasks.where((t) => t.order.daysAhead == 0 || t.order.daysAhead == 1);
    final open = soon.where((t) => !t.item.packed && (t.item.workerId == null || _given.contains(t.item.id))).toList();
    final free = open.where((t) => t.item.workerId == null).length;

    return HomeScaffold(
      header: HomeHeader(
        title: 'Vanakkam, ${user?.firstName ?? ''}',
        subtitle: '${AppDates.full(AppClock.now())} · Manager',
        bellLabel: 'Reminders',
        showDot: orders.tomorrow.isNotEmpty || orders.overdue.isNotEmpty,
        onBell: () => context.push(Routes.reminders),
        left: HomeStat(value: '${orders.today.length}', label: 'Orders', sub: 'today', route: Routes.orders),
        right: HomeStat(
            value: '$free',
            label: 'To assign',
            sub: free == 0 ? 'all given' : (free == 1 ? 'task' : 'tasks'),
            route: Routes.orders),
        pct: percent(done, tasks.length),
        pctRoute: Routes.reports,
      ),
      bottomBar: ActionBar(children: [
        Expanded(child: AppButton(label: 'New order', icon: AppIcons.plus, onPressed: () => context.push(Routes.newOrder))),
      ]),
      children: [
        if (orders.overdue.isNotEmpty) ...[const SectionHeader('Overdue'), OverdueTaskList(tasks: orders.overdueTasks)],
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 4, 2, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Flexible(child: Text('Needs a worker', style: AppText.heading)),
              const SizedBox(width: 8),
              Flexible(
                child: Text(open.any((t) => t.order.daysAhead == 0) ? 'Today and tomorrow' : 'For tomorrow',
                    textAlign: TextAlign.right, style: AppText.caption),
              ),
            ],
          ),
        ),
        if (open.isEmpty)
          const AppCard(child: Text('Every order has a worker.', style: AppText.bodyBold))
        else
          ListCard(children: [
            for (final t in open)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TaskRow(
                      kg: t.item.kgText,
                      title: t.item.vegetable,
                      subtitle: t.item.workerId == null
                          ? t.order.storeName
                          : '${t.order.storeName} · given to ${workforce.nameOf(t.item.workerId)}',
                    ),
                    WorkerChips(
                      workers: workforce.onDuty,
                      selected: t.item.workerId,
                      onChanged: (id) {
                        setState(() => _given.add(t.item.id));
                        runGuarded(context, () => orders.assignWorker(t.item.id, id));
                      },
                    ),
                  ],
                ),
              ),
          ]),
        SectionHeader('Workers today', actionLabel: 'Report', onAction: () => context.go(Routes.reports)),
        WorkerProgressCard(
          stats: ReportService.today(workforce.onDuty, tasks),
          extraNote: (id) {
            final next = open.where((t) => t.order.daysAhead == 1 && t.item.workerId == id).length;
            return next == 0 ? null : '$next for tomorrow';
          },
        ),
      ],
    );
  }
}
