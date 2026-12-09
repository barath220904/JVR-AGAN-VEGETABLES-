import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/app_exception.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/models/app_user.dart';
import '../../auth/models/role_permissions.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/services/access_policy.dart';
import '../../finance/models/party.dart';
import '../../finance/providers/finance_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../../workers/models/worker.dart';
import '../../workers/providers/workforce_provider.dart';
import '../models/order.dart';
import '../providers/orders_provider.dart';
import '../services/order_text.dart';
import '../widgets/order_widgets.dart';

class OrderDetailsScreen extends StatelessWidget {
  const OrderDetailsScreen({super.key, required this.orderId});
  final String orderId;

  Future<void> _advance(BuildContext context, Order o) async {
    final next = o.status == OrderStatus.pending ? OrderStatus.inProgress : OrderStatus.completed;
    final by = context.read<AuthProvider>().user!.name;
    await _run(
      context,
      () => context.read<OrdersProvider>().setStatus(o.id, next, by: by),
      next == OrderStatus.inProgress ? 'Order moved to In Progress' : 'Order marked as completed',
    );
  }

  Future<void> _cancel(BuildContext context, Order o) async {
    final by = context.read<AuthProvider>().user!.name;
    final yes = await showConfirmSheet(
      context,
      icon: AppIcons.alert,
      title: 'Cancel order #${o.id}?',
      message: '${o.customerName} will be marked as cancelled and assigned workers will be told.'
          '${o.paidAmount > 0 ? ' The ${Money.rupees(o.paidAmount)} already received stays in the customer ledger.' : ''}',
      confirmLabel: 'Yes, cancel order',
      cancelLabel: 'Keep order',
      destructive: true,
    );
    if (yes && context.mounted) {
      await _run(context, () => context.read<OrdersProvider>().setStatus(o.id, OrderStatus.cancelled, by: by), 'Order cancelled');
    }
  }

  Future<void> _run(BuildContext context, Future<void> Function() action, String success) async {
    try {
      await action();
      if (context.mounted) AppToast.show(context, success);
    } on AppException catch (e) {
      if (context.mounted) AppToast.error(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrdersProvider>();
    final workforce = context.watch<WorkforceProvider>();
    final finance = context.watch<FinanceProvider>();
    final settings = context.watch<SettingsProvider>();
    final role = context.watch<AuthProvider>().role!;
    final order = orders.byId(orderId);

    if (orders.isLoading && order == null) {
      return const AppScaffold(
          appBar: WhiteAppBar(title: 'Order', backFallback: Routes.orders), children: [SkeletonRows(count: 3)]);
    }
    if (order == null) {
      return AppScaffold(
        appBar: const WhiteAppBar(title: 'Order', backFallback: Routes.orders),
        children: [
          EmptyState(
              icon: AppIcons.orders,
              title: 'Order not found',
              message: 'It may have been removed.',
              actionLabel: 'Back to orders',
              onAction: () => goBack(context, fallback: Routes.orders)),
        ],
      );
    }

    final canUpdate = role == UserRole.owner || settings.permissions.allows(role, Permission.status);
    final canAssign = role == UserRole.owner || settings.permissions.allows(role, Permission.assign);
    final canSeeLedger = AccessPolicy.canOpen(role, settings.permissions, Routes.customerLedger(order.customerId));
    final canRecord = AccessPolicy.canRecordPayments(role);
    final customer = finance.customerAccount(order.customerId)?.customer;
    final assigned = order.workerIds.map(workforce.workerById).whereType<Worker>().toList();

    return AppScaffold(
      appBar: WhiteAppBar(
        title: 'Order #${order.id}',
        backFallback: Routes.orders,
        actions: [StatusBadge(order.status.label, orderStatusTone(order.status))],
      ),
      bottomBar: order.isOpen && canUpdate
          ? ActionBar(children: [
              Expanded(
                  child: AppButton(
                      label: 'Cancel order', kind: ButtonKind.dangerOutline, onPressed: () => _cancel(context, order))),
              Expanded(
                flex: 2,
                child: AppButton(
                  label: order.status == OrderStatus.pending ? 'Start order' : 'Mark completed',
                  onPressed: () => _advance(context, order),
                ),
              ),
            ])
          : null,
      children: [
        _customerCard(context, order, customer, canSeeLedger),
        _productsCard(order),
        _paymentCard(context, order, canRecord),
        _workersCard(context, order, assigned, canAssign),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CapsLabel('Order timeline'),
              const SizedBox(height: 12),
              OrderTimeline(steps: _steps(order, assigned.map((w) => w.name).toList())),
            ],
          ),
        ),
      ],
    );
  }

  Widget _customerCard(BuildContext context, Order order, Customer? customer, bool canSeeLedger) {
    return AppCard(
      onTap: canSeeLedger ? () => context.push(Routes.customerLedger(order.customerId)) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Avatar(Avatar.initialsOf(order.customerName)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(order.customerName, style: AppText.heading),
                if (customer != null) Text(OrderText.customerSince(customer.since), style: AppText.caption),
              ]),
            ),
            if (customer != null)
              IconBtn(
                icon: AppIcons.phone,
                size: 20,
                semanticLabel: 'Call customer',
                background: AppColors.emerald50,
                color: AppColors.forest,
                onPressed: () => AppToast.show(context, 'Calling ${customer.phone}'),
              ),
          ]),
          const SizedBox(height: 12),
          if (customer != null) _InfoLine(AppIcons.phone, customer.phone),
          if (order.location.isNotEmpty) ...[const SizedBox(height: 8), _InfoLine(AppIcons.pin, order.location)],
          const SizedBox(height: 8),
          _InfoLine(AppIcons.calendar, OrderText.when(order), color: AppColors.blueText, bold: true),
          if (order.notes.isNotEmpty) ...[const SizedBox(height: 8), _InfoLine(AppIcons.list, order.notes)],
        ],
      ),
    );
  }

  Widget _productsCard(Order order) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const CapsLabel('Products'),
          const SizedBox(height: 12),
          for (final i in order.items) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(i.vegetable, style: AppText.bodyBold),
                  Text(i.priceText, style: AppText.caption),
                ]),
                Text(Money.rupees(i.amount), style: AppText.num.copyWith(fontWeight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 12),
          ],
          const Divider(),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [const Text('Total', style: AppText.heading), Text(Money.rupees(order.total), style: AppText.xl)],
          ),
        ],
      ),
    );
  }

  Widget _paymentCard(BuildContext context, Order order, bool canRecord) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const CapsLabel('Payment'),
              StatusBadge(order.payState == PayState.partial ? 'Partially paid' : order.payState.label,
                  payStateTone(order.payState)),
            ],
          ),
          const SizedBox(height: 10),
          AppProgressBar(fraction: order.paidFraction),
          const SizedBox(height: 10),
          SummaryRow('Received', Money.rupees(order.paidAmount), valueColor: AppColors.green, bold: true),
          const SizedBox(height: 10),
          SummaryRow('Balance due', Money.rupees(order.due),
              valueColor: order.due > 0 ? AppColors.amberText : null, bold: true),
          if (canRecord && order.due > 0 && order.status != OrderStatus.cancelled) ...[
            const SizedBox(height: 10),
            AppButton(
                label: 'Record payment',
                kind: ButtonKind.secondary,
                small: true,
                onPressed: () => context.push(Routes.recordPayment(order.customerId))),
          ],
        ],
      ),
    );
  }

  Widget _workersCard(BuildContext context, Order order, List<Worker> assigned, bool canAssign) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const CapsLabel('Assigned workers'),
              if (canAssign && order.isOpen)
                InkWell(
                  onTap: () => context.push('${Routes.assignTask}?orderId=${order.id}'),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 44),
                    child: Align(
                      widthFactor: 1,
                      child: Text(assigned.isEmpty ? 'Assign' : 'Change',
                          style: const TextStyle(color: AppColors.emerald, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ),
            ],
          ),
          if (assigned.isEmpty)
            const Padding(
                padding: EdgeInsets.only(bottom: 4),
                child: Text('No workers assigned yet.', style: TextStyle(color: AppColors.muted)))
          else
            for (final w in assigned)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(children: [
                  Avatar(Avatar.initialsOf(w.name), size: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(w.name, style: AppText.bodyBold),
                      Text(w.role.title, style: AppText.caption),
                    ]),
                  ),
                ]),
              ),
        ],
      ),
    );
  }

  List<TimelineStep> _steps(Order o, List<String> workerNames) {
    String at(DateTime d) => '${AppDates.dayMonth(d)}, ${AppDates.time(d)}';
    final cancelled = o.status == OrderStatus.cancelled;
    return [
      TimelineStep('Order placed', '${at(o.placedAt)} · ${o.placedBy}', TimelineState.done),
      TimelineStep(
        'Workers assigned',
        o.assignedAt == null ? 'No workers assigned yet' : '${at(o.assignedAt!)} · ${workerNames.join(', ')}',
        o.assignedAt == null ? TimelineState.todo : TimelineState.done,
      ),
      if (cancelled)
        TimelineStep('Cancelled', '${o.cancelledAt == null ? '' : '${at(o.cancelledAt!)} · '}by ${o.cancelledBy ?? 'owner'}',
            TimelineState.done)
      else ...[
        TimelineStep(
          'In progress',
          o.startedAt != null ? 'Started ${AppDates.relativeDay(o.startedAt!)}, ${AppDates.time(o.startedAt!)}' : 'Not started yet',
          o.status == OrderStatus.inProgress ? TimelineState.current : (o.status == OrderStatus.completed ? TimelineState.done : TimelineState.todo),
        ),
        TimelineStep(
          'Delivered',
          o.status == OrderStatus.completed ? at(o.completedAt ?? o.deliveryAt) : '${AppDates.dayTime(o.deliveryAt)} expected',
          o.status == OrderStatus.completed ? TimelineState.done : TimelineState.todo,
        ),
      ],
    ];
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine(this.icon, this.text, {this.color = AppColors.muted, this.bold = false});
  final String icon;
  final String text;
  final Color color;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(padding: const EdgeInsets.only(top: 2), child: AppIcon(icon, size: 16, color: color)),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: TextStyle(color: color, fontWeight: bold ? FontWeight.w700 : FontWeight.w400))),
      ],
    );
  }
}
