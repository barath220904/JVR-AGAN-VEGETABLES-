import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/providers/auth_provider.dart';
import '../../finance/models/money_transaction.dart';
import '../../finance/widgets/finance_widgets.dart';
import '../../finance/providers/finance_provider.dart';
import '../../orders/providers/orders_provider.dart';
import '../../workers/providers/workforce_provider.dart';
import '../services/activity_feed.dart';
import '../services/dashboard_stats.dart';
import '../widgets/dashboard_widgets.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  DashboardPeriod _period = DashboardPeriod.daily;

  Future<void> _refresh() async {
    await Future.wait([
      context.read<OrdersProvider>().refresh(),
      context.read<FinanceProvider>().refresh(),
      context.read<WorkforceProvider>().refresh(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user!;
    final finance = context.watch<FinanceProvider>();
    final orders = context.watch<OrdersProvider>();
    final workforce = context.watch<WorkforceProvider>();
    final today = AppClock.today();
    final summary = finance.periodSummary(_period);
    final counts = const DashboardStats().orderCounts(orders.orders, today);
    final loading = finance.isLoading || orders.isLoading;

    return AppScaffold(
      appBar: GreenAppBar(
        title: 'Namaste, ${user.firstName}',
        subtitle: '${AppDates.full(today)} · ${user.role.label}',
        actions: const [BellButton()],
      ),
      onRefresh: _refresh,
      children: [
        SegmentedTabs<DashboardPeriod>(
          values: DashboardPeriod.values,
          labelOf: (p) => p.label,
          selected: _period,
          onChanged: (p) => setState(() => _period = p),
        ),
        if (finance.hasError)
          ErrorState(onRetry: finance.load)
        else if (loading)
          const SkeletonRows(count: 3)
        else ...[
          HeroCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${_period.heading} sales', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xE6FFFFFF))),
                    const StatusBadge('Billed to customers', BadgeTone.done, background: Color(0x2EFFFFFF), foreground: Colors.white),
                  ],
                ),
                const SizedBox(height: 6),
                Text(Money.rupees(summary.sales), style: AppText.display.copyWith(color: Colors.white)),
                const SizedBox(height: 12),
                AppProgressBar(fraction: summary.collectedPercent / 100, onDark: true),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Collected ${Money.rupees(summary.collected)}', style: const TextStyle(fontSize: 13)),
                    Text('${summary.collectedPercent}% of sales', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  ],
                ),
              ],
            ),
          ),
          TileRow(gap: 12, tiles: [
            KpiCard(
              icon: AppIcons.cash,
              tag: const MoneyTag('Collected', MoneyTagKind.collection),
              label: 'Amount received',
              value: Money.rupees(summary.collected),
              valueColor: AppColors.green,
              onTap: () => context.push(Routes.transactions),
            ),
            KpiCard(
              icon: AppIcons.receipt,
              tone: IconTone.red,
              tag: const MoneyTag('Expense', MoneyTagKind.expense),
              label: '${_period.heading} expenses',
              value: Money.rupees(summary.expenses),
              onTap: () => context.push(Routes.expenses),
            ),
          ]),
          TileRow(gap: 12, tiles: [
            KpiCard(
              icon: AppIcons.users,
              tone: IconTone.amber,
              tag: const MoneyTag('Receivable', MoneyTagKind.receivable),
              label: 'Customers owe you',
              value: Money.rupees(finance.totalReceivable),
              onTap: () => context.push(Routes.receivables),
            ),
            KpiCard(
              icon: AppIcons.truck,
              tone: IconTone.purple,
              tag: const MoneyTag('Payable', MoneyTagKind.payable),
              label: 'You owe suppliers',
              value: Money.rupees(finance.totalPayable),
              onTap: () => context.push(Routes.payables),
            ),
          ]),
          TileRow(tiles: [
            CountTile(label: 'Pending', value: counts.pending, color: AppColors.amberText, onTap: () => context.go(Routes.orders)),
            CountTile(label: 'Completed', value: counts.completed, color: AppColors.green, onTap: () => context.go(Routes.orders)),
            CountTile(label: 'Upcoming', value: counts.upcoming, color: AppColors.blueText, onTap: () => context.push(Routes.upcoming)),
          ]),
          const SectionHeader('Quick actions'),
          const QuickActionsCard(actions: [
            QuickAction('New order', AppIcons.plus, IconTone.green, Routes.newOrder),
            QuickAction('Take payment', AppIcons.cash, IconTone.blue, Routes.receivables),
            QuickAction('Add expense', AppIcons.receipt, IconTone.red, Routes.addExpense),
            QuickAction('Assign task', AppIcons.tasks, IconTone.amber, Routes.assignTask),
          ]),
          SectionHeader('Recent transactions', actionLabel: 'See all', onAction: () => context.push(Routes.transactions)),
          if (finance.transactions.isEmpty)
            const EmptyState(icon: AppIcons.activity, title: 'No transactions yet', message: 'Collections, supplier payments and expenses appear here.')
          else
            ListCard(children: [for (final t in finance.transactions.take(4)) TransactionRow(t)]),
          const SectionHeader('Recent activity'),
          Builder(builder: (context) {
            final feed = const ActivityFeed().recent(orders.orders, workforce.tasks, workforce.workers, now: AppClock.now());
            if (feed.isEmpty) return const EmptyState(icon: AppIcons.activity, title: 'No activity yet');
            return ListCard(children: [
              for (final a in feed)
                ListRow(
                  leading: Avatar(Avatar.initialsOf(a.actor), size: 36),
                  title: '',
                  titleWidget: Text.rich(TextSpan(children: [
                    TextSpan(text: a.actor, style: const TextStyle(fontWeight: FontWeight.w700)),
                    TextSpan(text: ' ${a.text}'),
                  ])),
                  subtitle: AppDates.ago(a.at),
                ),
            ]);
          }),
        ],
      ],
    );
  }
}
