import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/widgets.dart';
import '../../workers/providers/workforce_provider.dart';
import '../models/order.dart';
import '../providers/orders_provider.dart';

/// Filter chips above the list.
enum _Filter {
  all('All'),
  toPack('To pack'),
  packed('Packed');

  const _Filter(this.label);
  final String label;

  bool matches(Order o) => this == all || (this == packed) == o.isPacked;
}

/// All orders, searchable and grouped by day.
class OrderListScreen extends StatefulWidget {
  const OrderListScreen({super.key});

  @override
  State<OrderListScreen> createState() => _OrderListScreenState();
}

class _OrderListScreenState extends State<OrderListScreen> {
  _Filter _filter = _Filter.all;
  String _query = '';

  /// Applies the chip and the search text (store or vegetable).
  bool _matches(Order o) {
    if (!_filter.matches(o)) return false;
    final q = _query.trim().toLowerCase();
    return q.isEmpty || '${o.storeName} ${o.items.map((i) => i.vegetable).join(' ')}'.toLowerCase().contains(q);
  }

  /// Today, then upcoming (soonest first), then earlier days (latest first).
  List<(String, List<Order>)> _groups(List<Order> orders) {
    final upcoming = orders.where((o) => o.daysAhead > 0).toList()..sort((a, b) => a.packDate.compareTo(b.packDate));
    final past = orders.where((o) => o.daysAhead < 0).toList()..sort((a, b) => b.packDate.compareTo(a.packDate));
    final groups = <(String, List<Order>)>[
      ('Today, ${AppDates.dayMonth(AppClock.today())}', orders.where((o) => o.daysAhead == 0).toList()),
      ('Upcoming', upcoming),
    ];
    for (final o in past) {
      final label = '${o.daysAhead == -1 ? 'Yesterday, ' : ''}${AppDates.dayMonth(o.packDate)}';
      if (groups.last.$1 != label) groups.add((label, <Order>[]));
      groups.last.$2.add(o);
    }
    return [
      for (final (label, list) in groups)
        if (list.any(_matches)) (label, list.where(_matches).toList()),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrdersProvider>();
    final groups = _groups(orders.orders);

    return AppScaffold(
      appBar: const WhiteAppBar(title: 'Orders', showBack: false, large: true),
      fab: AppFab(label: 'New order', icon: AppIcons.plus, onPressed: () => context.push(Routes.newOrder)),
      onRefresh: orders.refresh,
      children: [
        AppSearchField(hint: 'Search store or vegetable', onChanged: (v) => setState(() => _query = v)),
        SegmentedTabs<_Filter>(
          values: _Filter.values,
          labelOf: (f) => f.label,
          selected: _filter,
          onChanged: (f) => setState(() => _filter = f),
        ),
        AsyncSection(
          status: orders.status,
          onRetry: orders.load,
          builder: (context) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: gapped([
              if (groups.isEmpty) const EmptyState(icon: AppIcons.orders, title: 'No orders found'),
              for (final (label, list) in groups) ...[
                SectionHeader(label),
                for (final o in list) _OrderCard(o),
              ],
            ]),
          ),
        ),
      ],
    );
  }
}

/// Summary of one order; tap to open it.
class _OrderCard extends StatelessWidget {
  const _OrderCard(this.order);
  final Order order;

  @override
  Widget build(BuildContext context) {
    final workforce = context.watch<WorkforceProvider>();
    return AppCard(
      onTap: () => context.push(Routes.order(order.id)),
      child: Column(
        children: gapped([
          Row(
            children: [
              Expanded(child: Text('#${order.id} ${order.storeName}', style: AppText.bodyBold)),
              const SizedBox(width: 8),
              order.isPacked
                  ? const StatusBadge('Packed', BadgeTone.done)
                  : const StatusBadge('To pack', BadgeTone.pending),
            ],
          ),
          for (final i in order.items)
            SummaryRow(i.shortText, workforce.nameOf(i.workerId) ?? 'No worker',
                labelStyle: AppText.small, valueColor: AppText.caption.color),
          Align(alignment: Alignment.centerLeft, child: Text(order.whenText, style: AppText.caption)),
        ], gap: 10),
      ),
    );
  }
}
