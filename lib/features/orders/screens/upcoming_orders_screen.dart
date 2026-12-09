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
import '../models/order.dart';
import '../providers/orders_provider.dart';
import '../services/order_text.dart';

class UpcomingOrdersScreen extends StatefulWidget {
  const UpcomingOrdersScreen({super.key});

  @override
  State<UpcomingOrdersScreen> createState() => _UpcomingOrdersScreenState();
}

class _UpcomingOrdersScreenState extends State<UpcomingOrdersScreen> {
  int? _dayOffset; // 1..7 days from today

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OrdersProvider>();
    final today = AppClock.today();
    final days = List.generate(7, (i) => today.add(Duration(days: i + 1)));

    List<Order> forDay(DateTime d) => provider.orders
        .where((o) => o.status == OrderStatus.pending && AppDates.sameDay(o.deliveryAt, d))
        .toList()
      ..sort((a, b) => a.deliveryAt.compareTo(b.deliveryAt));

    final all = [for (final d in days) ...forDay(d)];
    // Default to the busiest day, as in the design.
    DateTime busiest = days.first;
    for (final d in days) {
      if (forDay(d).length > forDay(busiest).length) busiest = d;
    }
    final selected = _dayOffset == null ? busiest : days[_dayOffset! - 1];
    final shown = forDay(selected);
    final busiestOrders = forDay(busiest);
    final needWorkers = busiestOrders.where((o) => o.workerIds.isEmpty).length;

    return AppScaffold(
      appBar: WhiteAppBar(
        title: 'Upcoming orders',
        backFallback: Routes.orders,
        actions: [IconBtn(icon: AppIcons.plus, semanticLabel: 'New order', onPressed: () => context.push(Routes.newOrder))],
      ),
      onRefresh: provider.refresh,
      children: [
        if (provider.isLoading)
          const SkeletonRows(count: 4)
        else if (provider.hasError)
          ErrorState(onRetry: provider.load)
        else ...[
          HeroCard(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Next 7 days', style: TextStyle(fontSize: 13, color: Color(0xE6FFFFFF))),
                    Text('${all.length} order${all.length == 1 ? '' : 's'}', style: AppText.xl.copyWith(color: Colors.white)),
                  ],
                ),
                if (busiestOrders.isNotEmpty)
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('${AppDates.dowDayMonth(busiest)} is busiest',
                            textAlign: TextAlign.end, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
                        Text('${busiestOrders.length} orders, $needWorkers need workers',
                            textAlign: TextAlign.end, style: const TextStyle(fontSize: 13, color: Color(0xE6FFFFFF))),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(
            height: 70,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: days.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) => _DayChip(
                day: days[i],
                count: forDay(days[i]).length,
                selected: AppDates.sameDay(days[i], selected),
                onTap: () => setState(() => _dayOffset = i + 1),
              ),
            ),
          ),
          SectionHeader(AppDates.dowDayMonth(selected)),
          if (shown.isEmpty)
            EmptyState(
              icon: AppIcons.calendar,
              title: 'No orders on this day',
              message: 'Customers can book ahead. Create an order for a future date.',
              actionLabel: 'New order',
              onAction: () => context.push(Routes.newOrder),
            )
          else
            for (final o in shown) _UpcomingCard(order: o),
        ],
      ],
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({required this.day, required this.count, required this.selected, required this.onTap});

  final DateTime day;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : AppColors.muted;
    return Semantics(
      button: true,
      selected: selected,
      label: '${AppDates.dowDayMonth(day)}, $count orders',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 66,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: selected ? AppColors.forest : Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: selected ? AppColors.forest : AppColors.border, width: 1.5),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(AppDates.dow(day), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg)),
              Text('${day.day}', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: fg)),
              Text('$count orders', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg)),
            ],
          ),
        ),
      ),
    );
  }
}

class _UpcomingCard extends StatelessWidget {
  const _UpcomingCard({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final n = order.workerIds.length;
    return AppCard(
      onTap: () => context.push(Routes.order(order.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('#${order.id} · ${order.customerName}', maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.bodyBold)),
              const StatusBadge('Pending', BadgeTone.pending),
            ],
          ),
          const SizedBox(height: 10),
          Text(order.itemsSummary + (order.notes.isEmpty ? '' : ' (${order.notes.replaceAll('.', '').toLowerCase()})')),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Placed ${AppDates.dayMonth(order.placedAt)}', style: AppText.caption),
              StatusBadge(OrderText.workers(n), n == 0 ? BadgeTone.pending : BadgeTone.done),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Delivery ${AppDates.time(order.deliveryAt)}', style: AppText.caption),
              Text(Money.rupees(order.total), style: AppText.num.copyWith(fontSize: 17, fontWeight: FontWeight.w700)),
            ],
          ),
        ],
      ),
    );
  }
}
