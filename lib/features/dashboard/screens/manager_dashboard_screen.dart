import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/routes.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/models/role_permissions.dart';
import '../../auth/providers/auth_provider.dart';
import '../../finance/providers/finance_provider.dart';
import '../../orders/models/order.dart';
import '../../orders/providers/orders_provider.dart';
import '../../orders/widgets/order_widgets.dart';
import '../../settings/providers/settings_provider.dart';
import '../../workers/providers/workforce_provider.dart';
import '../services/dashboard_stats.dart';
import '../widgets/dashboard_widgets.dart';

/// Manager home: orders, workers and (if allowed) a read-only look at balances.
class ManagerDashboardScreen extends StatelessWidget {
  const ManagerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user!;
    final perms = context.watch<SettingsProvider>().permissions;
    final orders = context.watch<OrdersProvider>();
    final finance = context.watch<FinanceProvider>();
    final workforce = context.watch<WorkforceProvider>();
    final today = AppClock.today();
    const stats = DashboardStats();
    final counts = stats.orderCounts(orders.orders, today);
    final needWorkers = stats.upcomingNeedingWorkersByDay(orders.orders);
    final needTotal = needWorkers.values.fold(0, (a, b) => a + b);
    final role = user.role;
    bool can(Permission p) => perms.allows(role, p);
    final loading = orders.isLoading || workforce.isLoading;
    final recent = orders.orders.where((o) => o.isOpen).take(2).toList();

    Future<void> refresh() async {
      await Future.wait([orders.refresh(), workforce.refresh(), finance.refresh()]);
    }

    return AppScaffold(
      appBar: GreenAppBar(
        title: 'Hello, ${user.firstName}',
        subtitle: '${role.label} · ${AppDates.full(today)}',
        actions: const [BellButton()],
      ),
      onRefresh: refresh,
      children: [
        if (orders.hasError)
          ErrorState(onRetry: orders.load)
        else if (loading)
          const SkeletonRows(count: 3)
        else ...[
          TileRow(gap: 12, tiles: [
            KpiCard(
                icon: AppIcons.orders,
                tone: IconTone.amber,
                label: 'Pending orders',
                value: '${counts.pending}',
                onTap: () => context.go(Routes.orders)),
            KpiCard(
                icon: AppIcons.calendar,
                tone: IconTone.blue,
                label: 'Upcoming orders',
                value: '${counts.upcoming}',
                onTap: () => context.push(Routes.upcoming)),
          ]),
          TileRow(gap: 12, tiles: [
            KpiCard(
                icon: AppIcons.users,
                label: 'Workers on duty',
                value: '${workforce.onDutyCount} of ${workforce.workers.length}',
                onTap: can(Permission.assign) ? () => context.push(Routes.workers) : null),
            if (can(Permission.receivables))
              KpiCard(
                  icon: AppIcons.eye,
                  tone: IconTone.grey,
                  label: 'Customers owe (view only)',
                  value: Money.rupees(finance.totalReceivable),
                  onTap: () => context.push(Routes.receivables))
            else
              KpiCard(icon: AppIcons.cash, tone: IconTone.blue, label: 'Orders in progress', value: '${counts.inProgress}'),
          ]),
          if (needTotal > 0)
            StatBanner.simple(
              tone: BannerTone.warning,
              icon: AppIcons.alert,
              bold: '$needTotal upcoming order${needTotal == 1 ? '' : 's'} need${needTotal == 1 ? 's' : ''} workers.',
              message: _needText(needWorkers),
            ),
          if (needTotal > 0 && can(Permission.assign))
            AppButton(label: 'Assign workers now', kind: ButtonKind.secondary, onPressed: () => context.push(Routes.assignTask)),
          const SectionHeader('Quick actions'),
          QuickActionsCard(actions: [
            if (can(Permission.orders)) const QuickAction('New order', AppIcons.plus, IconTone.green, Routes.newOrder),
            if (can(Permission.assign)) const QuickAction('Assign task', AppIcons.tasks, IconTone.amber, Routes.assignTask),
            if (can(Permission.orders)) const QuickAction('Upcoming', AppIcons.calendar, IconTone.blue, Routes.upcoming),
            if (can(Permission.assign)) const QuickAction('Workers', AppIcons.users, IconTone.purple, Routes.workers),
          ]),
          SectionHeader("Today's work", actionLabel: 'All tasks', onAction: () => context.go(Routes.tasks)),
          Builder(builder: (context) {
            final groups = workforce.service.todaysWork(workforce.tasks, today);
            if (groups.isEmpty) return const EmptyState(icon: AppIcons.tasks, title: 'No tasks today', message: 'Assign a task to a worker to see progress here.');
            return AppCard(
              child: Column(
                children: [
                  for (var i = 0; i < groups.length; i++) ...[
                    if (i > 0) const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(groups[i].label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                        Text('${groups[i].done} of ${groups[i].total} done', style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    AppProgressBar(fraction: groups[i].fraction),
                  ],
                ],
              ),
            );
          }),
          SectionHeader('Recent orders', actionLabel: 'See all', onAction: () => context.go(Routes.orders)),
          if (recent.isEmpty)
            const EmptyState(icon: AppIcons.orders, title: 'No open orders')
          else
            ListCard(children: [
              for (final o in recent)
                ListRow(
                  onTap: () => context.push(Routes.order(o.id)),
                  title: '#${o.id} ${o.customerName}',
                  subtitle: _when(o),
                  trailing: StatusBadge(o.status.label, orderStatusTone(o.status)),
                ),
            ]),
          if (!can(Permission.payables) || !can(Permission.expenses))
            const Footnote('Supplier payables and expenses are hidden by the owner.'),
        ],
      ],
    );
  }

  String _when(Order o) => 'Deliver ${AppDates.relativeDay(o.deliveryAt)}, ${AppDates.time(o.deliveryAt)}';

  String _needText(Map<DateTime, int> byDay) {
    final parts = byDay.entries.map((e) => '${AppDates.dowDayMonth(e.key)} has ${e.value}').toList();
    if (parts.isEmpty) return '';
    if (parts.length == 1) return '${parts.first}.';
    return '${parts.sublist(0, parts.length - 1).join(', ')} and ${parts.last}.';
  }
}
