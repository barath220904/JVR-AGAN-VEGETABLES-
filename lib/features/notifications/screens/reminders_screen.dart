import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/widgets.dart';
import '../../orders/models/order.dart';
import '../../orders/providers/orders_provider.dart';
import '../../workers/providers/workforce_provider.dart';

/// Reminders are worked out from the orders and only shown here; nothing is sent to the phone.
class RemindersScreen extends StatelessWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrdersProvider>();
    final workforce = context.watch<WorkforceProvider>();

    /// A list of the given orders.
    Widget card(List<Order> list, {required bool today}) => ListCard(children: [
          for (final o in list)
            ListRow(
              tint: today ? AppColors.unreadTint : null,
              crossAxisAlignment: CrossAxisAlignment.start,
              leading: IconBox(today ? AppIcons.bell : AppIcons.calendar, tone: today ? IconTone.amber : IconTone.blue),
              title: today ? 'Order for tomorrow' : 'Order for ${AppDates.dowDayMonth(o.packDate)}',
              subtitleWidget: Text(
                '${o.storeName} · ${o.items.map((i) => '${i.shortText} (${workforce.nameOf(i.workerId) ?? 'no worker yet'})').join(', ')}',
                style: AppText.small,
              ),
              subtitle: today
                  ? 'Pack for ${AppDates.dowDayMonth(o.packDate)}'
                  : 'Moves to Tomorrow on ${AppDates.dowDayMonth(o.reminderDate)}',
              onTap: () => context.push(Routes.order(o.id)),
            ),
        ]);

    final overdue = orders.overdue;
    final overdueCard = ListCard(children: [
      for (final o in overdue)
        ListRow(
          tint: AppColors.unreadTint,
          crossAxisAlignment: CrossAxisAlignment.start,
          leading: const IconBox(AppIcons.alert, tone: IconTone.amber),
          title: 'Was due ${AppDates.dowDayMonth(o.packDate)}',
          subtitleWidget: Text(
            '${o.storeName} · ${o.items.where((i) => !i.packed).map((i) => '${i.shortText} (${workforce.nameOf(i.workerId) ?? 'no worker yet'})').join(', ')}',
            style: AppText.small,
          ),
          subtitle: 'Not packed yet',
          onTap: () => context.push(Routes.order(o.id)),
        ),
    ]);

    final tomorrow = orders.tomorrow;
    final later = orders.later;

    return AppScaffold(
      appBar: const WhiteAppBar(title: 'Reminders'),
      children: [
        AsyncSection(
          status: orders.status,
          onRetry: orders.load,
          builder: (context) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: gapped([
              if (overdue.isNotEmpty) ...[const SectionHeader('Overdue'), overdueCard],
              const SectionHeader('Tomorrow'),
              if (tomorrow.isEmpty)
                const AppCard(child: Text('Nothing to pack tomorrow.'))
              else
                card(tomorrow, today: true),
              if (later.isNotEmpty) ...[const SectionHeader('Coming later'), card(later, today: false)],
              const Text('No message is sent to your phone. Check this screen for upcoming orders.',
                  textAlign: TextAlign.center, style: AppText.caption),
            ]),
          ),
        ),
      ],
    );
  }
}
