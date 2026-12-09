import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/routes.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/providers/auth_provider.dart';
import '../../notifications/providers/notifications_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../models/order.dart';
import '../providers/orders_provider.dart';
import '../widgets/order_widgets.dart';

class OrderListScreen extends StatefulWidget {
  const OrderListScreen({super.key});

  @override
  State<OrderListScreen> createState() => _OrderListScreenState();
}

class _OrderListScreenState extends State<OrderListScreen> {
  OrderStatus? _filter; // null = All
  String _query = '';

  bool _matches(Order o) {
    if (_filter != null && o.status != _filter) return false;
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return o.customerName.toLowerCase().contains(q) || o.id.contains(q) || o.itemsSummary.toLowerCase().contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrdersProvider>();
    final auth = context.watch<AuthProvider>();
    final perms = context.watch<SettingsProvider>().permissions;
    final unread = context.watch<NotificationsProvider>().unreadStaff(auth.role!, perms);
    final list = orders.orders.where(_matches).toList();
    final filters = <OrderStatus?>[null, ...OrderStatus.values];

    return AppScaffold(
      appBar: WhiteAppBar(
        title: 'Orders',
        large: true,
        showBack: false,
        actions: [
          IconBtn(icon: AppIcons.calendar, semanticLabel: 'Upcoming orders', onPressed: () => context.push(Routes.upcoming)),
          IconBtn(icon: AppIcons.bell, semanticLabel: 'Notifications', showDot: unread > 0, onPressed: () => context.push(Routes.notifications)),
        ],
      ),
      fab: AppFab(label: 'New order', icon: AppIcons.plus, onPressed: () => context.push(Routes.newOrder)),
      onRefresh: orders.refresh,
      children: [
        AppSearchField(hint: 'Search customer, order no. or vegetable', onChanged: (v) => setState(() => _query = v)),
        FilterChips<OrderStatus?>(
          values: filters,
          labelOf: (s) => s?.label ?? 'All',
          selected: _filter,
          countOf: (s) => orders.countFor(s),
          onChanged: (s) => setState(() => _filter = s),
        ),
        if (orders.isLoading)
          const SkeletonRows(count: 4)
        else if (orders.hasError)
          ErrorState(onRetry: orders.load)
        else if (list.isEmpty)
          EmptyState(
            icon: AppIcons.orders,
            title: _query.isNotEmpty ? 'No matching orders' : 'No orders here',
            message: _query.isNotEmpty ? 'Try a different name or order number.' : 'Orders with this status will show up here.',
            actionLabel: _filter == null && _query.isEmpty ? 'New order' : null,
            onAction: () => context.push(Routes.newOrder),
          )
        else
          for (final o in list) OrderCard(order: o),
      ],
    );
  }
}
