import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/services/access_policy.dart';
import '../../workers/providers/workforce_provider.dart';
import '../models/order.dart';
import '../providers/orders_provider.dart';
import '../widgets/order_widgets.dart';

/// One order: its vegetables, who packs each, and for the owner, cancelling.
class OrderDetailsScreen extends StatefulWidget {
  const OrderDetailsScreen({super.key, required this.orderId});
  final String orderId;

  @override
  State<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends State<OrderDetailsScreen> {
  /// Item whose worker chips are open.
  String? _editing;

  /// Asks first, then cancels and goes back.
  Future<void> _cancel(Order order) async {
    final ok = await showConfirmSheet(
      context,
      title: 'Cancel order #${order.id}?',
      message: "It will be removed from the workers' list and from reports.",
      confirmLabel: 'Yes, cancel order',
      cancelLabel: 'Keep order',
      destructive: true,
    );
    if (!ok || !mounted) return;
    final orders = context.read<OrdersProvider>();
    if (await runGuarded(context, () => orders.cancelOrder(order.id)) && mounted) {
      goBack(context, fallback: Routes.orders);
    }
  }

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrdersProvider>();
    final workforce = context.watch<WorkforceProvider>();
    final role = context.watch<AuthProvider>().role;
    final order = orders.byId(widget.orderId);
    final phone = order == null ? '' : orders.storeByName(order.storeName)?.phone ?? '';

    /// A small icon followed by text.
    Widget iconLine(String icon, String text) => Row(
          children: [
            AppIcon(icon, size: 16, color: AppColors.muted),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: const TextStyle(color: AppColors.muted))),
          ],
        );

    /// When the order was taken and when it is to be packed.
    String placed(Order o) {
      final on = AppDates.sameDay(o.placedAt, o.packDate) && o.daysAhead == 0 ? 'today' : AppDates.dayMonth(o.placedAt);
      final pack = o.daysAhead == 0 ? 'today' : AppDates.dowDayMonth(o.packDate);
      return 'Ordered $on ${AppDates.time(o.placedAt)} · Pack for $pack';
    }

    return AppScaffold(
      appBar: WhiteAppBar(
        title: 'Order #${widget.orderId}',
        backFallback: Routes.orders,
        actions: [
          if (order != null)
            order.isPacked
                ? const StatusBadge('Completed', BadgeTone.done)
                : const StatusBadge('To pack', BadgeTone.pending),
        ],
      ),
      children: [
        if (orders.isLoading)
          const SkeletonRows(count: 3)
        else if (orders.hasError)
          ErrorState(onRetry: orders.load)
        else if (order == null)
          const EmptyState(icon: AppIcons.orders, title: 'Order not found')
        else ...[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: gapped([
                Text(order.storeName, style: AppText.barTitle),
                if (phone.isNotEmpty) iconLine(AppIcons.phone, phone),
                iconLine(AppIcons.clock, placed(order)),
              ], gap: 6),
            ),
          ),
          for (final item in order.items)
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: gapped([
                  Row(
                    children: [
                      Expanded(child: Text('${item.vegetable} · ${item.kgText} kg', style: AppText.heading)),
                      item.packed
                          ? const StatusBadge('Packed', BadgeTone.done)
                          : const StatusBadge('To pack', BadgeTone.pending),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text.rich(TextSpan(children: [
                          const TextSpan(text: 'Worker: '),
                          boldSpan(workforce.nameOf(item.workerId) ?? 'Not chosen'),
                        ])),
                      ),
                      // Once packed, the credit stays with whoever did the work.
                      if (!item.packed)
                        AppButton(
                          label: 'Change',
                          kind: ButtonKind.secondary,
                          small: true,
                          fill: false,
                          onPressed: () => setState(() => _editing = _editing == item.id ? null : item.id),
                        ),
                    ],
                  ),
                  if (_editing == item.id)
                    WorkerChips(
                      workers: workforce.onDuty,
                      selected: item.workerId,
                      onChanged: (id) {
                        setState(() => _editing = null);
                        runGuarded(context, () => orders.assignWorker(item.id, id));
                      },
                    ),
                ], gap: 10),
              ),
            ),
          if (role != null && AccessPolicy.canCancelOrders(role))
            AppButton(label: 'Cancel order', kind: ButtonKind.dangerOutline, onPressed: () => _cancel(order)),
        ],
      ],
    );
  }
}
