import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/widgets.dart';
import '../models/order.dart';
import '../services/order_text.dart';

BadgeTone orderStatusTone(OrderStatus s) => switch (s) {
      OrderStatus.pending => BadgeTone.pending,
      OrderStatus.inProgress => BadgeTone.progress,
      OrderStatus.completed => BadgeTone.done,
      OrderStatus.cancelled => BadgeTone.cancelled,
    };

BadgeTone payStateTone(PayState s) => switch (s) {
      PayState.paid => BadgeTone.done,
      PayState.partial => BadgeTone.pending,
      PayState.unpaid => BadgeTone.cancelled,
    };

/// Order summary card used on the Order list.
class OrderCard extends StatelessWidget {
  const OrderCard({super.key, required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () => context.push(Routes.order(order.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('#${order.id} · ${order.customerName}',
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.bodyBold),
              ),
              const SizedBox(width: 8),
              StatusBadge(order.status.label, orderStatusTone(order.status)),
            ],
          ),
          const SizedBox(height: 10),
          Text(order.itemsSummary, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted)),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const AppIcon(AppIcons.clock, size: 14, color: AppColors.muted),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(OrderText.when(order),
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(order.payState.label, payStateTone(order.payState)),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Order total', style: TextStyle(fontSize: 12, color: AppColors.muted)),
              Text(Money.rupees(order.total), style: AppText.num.copyWith(fontSize: 17, fontWeight: FontWeight.w700)),
            ],
          ),
        ],
      ),
    );
  }
}

enum TimelineState { done, current, todo }

class TimelineStep {
  const TimelineStep(this.title, this.subtitle, this.state);
  final String title;
  final String subtitle;
  final TimelineState state;
}

/// Vertical order timeline (`.tl`).
class OrderTimeline extends StatelessWidget {
  const OrderTimeline({super.key, required this.steps});
  final List<TimelineStep> steps;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < steps.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 18,
                  child: Column(
                    children: [
                      _Dot(steps[i].state),
                      if (i != steps.length - 1)
                        Expanded(
                          child: Container(
                            width: 2,
                            margin: const EdgeInsets.symmetric(vertical: 2),
                            color: steps[i].state == TimelineState.done ? AppColors.emerald : AppColors.border,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(bottom: i == steps.length - 1 ? 0 : 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(steps[i].title, style: AppText.bodyBold),
                        Text(steps[i].subtitle, style: AppText.caption),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot(this.state);
  final TimelineState state;

  @override
  Widget build(BuildContext context) {
    final done = state == TimelineState.done;
    final cur = state == TimelineState.current;
    return Container(
      margin: const EdgeInsets.only(top: 2),
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? AppColors.emerald : Colors.white,
        border: Border.all(color: done ? AppColors.emerald : (cur ? AppColors.blue : AppColors.switchOff), width: 2),
        boxShadow: cur ? const [BoxShadow(color: AppColors.blue50, spreadRadius: 4)] : null,
      ),
    );
  }
}
