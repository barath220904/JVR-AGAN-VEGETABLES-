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
import '../../orders/providers/orders_provider.dart';
import '../../reports/services/report_service.dart';
import '../../workers/providers/workforce_provider.dart';
import '../widgets/home_widgets.dart';

/// The owner's home: today's progress, unfinished work, coming orders and the week chart.
class OwnerHomeScreen extends StatelessWidget {
  const OwnerHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrdersProvider>();
    final workforce = context.watch<WorkforceProvider>();
    final user = context.watch<AuthProvider>().user;

    final tasks = orders.todayTasks;
    final done = tasks.where((t) => t.item.packed).length;
    final left = tasks.where((t) => !t.item.packed).toList()..sort((a, b) => b.item.kg.compareTo(a.item.kg));
    final today = orders.today;
    final tomorrow = orders.tasks.where((t) => t.order.daysAhead == 1).toList();

    return HomeScaffold(
      header: HomeHeader(
        title: 'Vanakkam, ${user?.firstName ?? ''}',
        subtitle: AppDates.full(AppClock.now()),
        bellLabel: 'Reminders',
        showDot: tomorrow.isNotEmpty || orders.overdue.isNotEmpty,
        onBell: () => context.push(Routes.reminders),
        left: HomeStat(
            value: '${today.length}',
            label: 'Orders',
            sub: '${today.where((o) => o.isPacked).length} ready',
            route: Routes.orders),
        right: HomeStat(value: '$done/${tasks.length}', label: 'Tasks', sub: '${left.length} left', route: Routes.orders),
        pct: percent(done, tasks.length),
        pctRoute: Routes.reports,
      ),
      bottomBar: ActionBar(children: [
        Expanded(child: AppButton(label: 'New order', icon: AppIcons.plus, onPressed: () => context.push(Routes.newOrder))),
      ]),
      children: [
        if (orders.overdue.isNotEmpty) ...[const SectionHeader('Overdue'), OverdueTaskList(tasks: orders.overdueTasks)],
        SectionHeader('Still to pack', actionLabel: 'All orders', onAction: () => context.go(Routes.orders)),
        if (left.isEmpty)
          const AppCard(child: Text('All loads are packed.', style: AppText.bodyBold))
        else
          ListCard(children: [
            for (final t in left)
              TaskRow(
                kg: t.item.kgText,
                title: t.item.vegetable,
                subtitle: '${workforce.nameOf(t.item.workerId) ?? 'No worker'} · ${t.order.storeName}',
                trailing: const AppIcon(AppIcons.right, size: 18),
                onTap: () => context.push(Routes.order(t.order.id)),
              ),
          ]),
        if (tomorrow.isNotEmpty)
          InkWell(
            onTap: () => context.push(Routes.reminders),
            child: StatBanner.simple(
              tone: BannerTone.warning,
              icon: AppIcons.bell,
              bold: 'Tomorrow:',
              message: '${tomorrow.first.item.shortText} for ${tomorrow.first.order.storeName}'
                  ' (${workforce.nameOf(tomorrow.first.item.workerId) ?? 'no worker yet'})'
                  '${tomorrow.length > 1 ? ' and ${tomorrow.length - 1} more' : ''}',
            ),
          ),
        SectionHeader('Workers today', actionLabel: 'Report', onAction: () => context.go(Routes.reports)),
        WorkerProgressCard(stats: ReportService.today(workforce.onDuty, tasks)),
        const _SectionWithNote('Last 7 days', 'kg packed'),
        _WeekChart(orders: orders),
      ],
    );
  }
}

/// A section heading with a short note beside it.
class _SectionWithNote extends StatelessWidget {
  const _SectionWithNote(this.title, this.note);
  final String title;
  final String note;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 4, 2, 0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [Text(title, style: AppText.heading), Text(note, style: AppText.caption)],
        ),
      );
}

/// Six earlier days, then today: the pale bar is today's total, the dark part is packed.
class _WeekChart extends StatelessWidget {
  const _WeekChart({required this.orders});
  final OrdersProvider orders;

  @override
  Widget build(BuildContext context) {
    final now = AppClock.today();
    final past = [for (var ago = 6; ago >= 1; ago--) DateTime(now.year, now.month, now.day - ago)];
    final kgOf = {for (final d in orders.dayTotals) d.date: d.kg};
    final todayAll = orders.todayTasks.fold<double>(0, (s, t) => s + t.item.kg);
    final todayDone = ReportService.packedKg(orders.todayTasks);
    final top = [todayAll, ...past.map((d) => (kgOf[d] ?? 0).toDouble())].reduce((a, b) => a > b ? a : b);

    Widget day(String label, num kg, double total, {double? packed}) {
      final height = top == 0 ? 0.0 : 96 * total / top;
      return Expanded(
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(Money.format(kg), style: AppText.num.copyWith(fontSize: 11, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(height: 6),
            Container(
              height: 96,
              alignment: Alignment.bottomCenter,
              child: Container(
                height: height,
                width: double.infinity,
                alignment: Alignment.bottomCenter,
                clipBehavior: Clip.antiAlias,
                decoration: const BoxDecoration(
                  color: AppColors.emerald100,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(4)),
                ),
                child: packed == null || total == 0
                    ? null
                    : FractionallySizedBox(
                        widthFactor: 1,
                        heightFactor: (packed / total).clamp(0, 1),
                        child: const ColoredBox(color: AppColors.forest),
                      ),
              ),
            ),
            const SizedBox(height: 6),
            Text(label, maxLines: 1, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
          ],
        ),
      );
    }

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final d in past) ...[day(AppDates.dow(d), kgOf[d] ?? 0, (kgOf[d] ?? 0).toDouble()), const SizedBox(width: 8)],
          day('Today', todayDone, todayAll, packed: todayDone),
        ],
      ),
    );
  }
}
