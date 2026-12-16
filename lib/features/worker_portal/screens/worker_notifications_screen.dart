import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/providers/auth_provider.dart';
import '../../orders/providers/orders_provider.dart';

/// Notices are worked out from the worker's own tasks.
class WorkerNotificationsScreen extends StatelessWidget {
  const WorkerNotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrdersProvider>();
    final mine = orders.tasksOf(context.watch<AuthProvider>().user?.workerId);

    ListRow row(Task t,
            {required String icon,
            required IconTone tone,
            required String title,
            required String line,
            required String note,
            bool unread = false}) =>
        ListRow(
          tint: unread ? AppColors.unreadTint : null,
          crossAxisAlignment: CrossAxisAlignment.start,
          leading: IconBox(icon, tone: tone),
          title: title,
          subtitleWidget: Text(line, style: AppText.small),
          subtitle: note,
          onTap: () => context.push(Routes.myTask(t.item.id)),
        );

    // Unpacked tasks from today or earlier, the oldest first.
    final due = mine.where((t) => t.order.daysAhead <= 0 && !t.item.packed).toList()
      ..sort((a, b) => a.order.packDate.compareTo(b.order.packDate));

    final rows = [
      for (final t in due)
        row(t,
            icon: AppIcons.bell,
            tone: IconTone.amber,
            title: '${t.order.daysAhead < 0 ? 'Overdue' : 'New task'}: ${t.item.shortText}',
            line: t.order.storeName,
            note: t.order.daysAhead < 0 ? 'Was due ${AppDates.dowDayMonth(t.order.packDate)}' : AppDates.dayTime(t.order.placedAt),
            unread: true),
      for (final t in mine.where((t) => t.order.daysAhead > 0 && !t.item.packed))
        row(t,
            icon: AppIcons.calendar,
            tone: IconTone.blue,
            title: 'Coming later: ${t.item.shortText}',
            line: '${t.order.storeName} · pack for ${AppDates.dowDayMonth(t.order.packDate)}',
            note: t.order.daysAhead > 1 ? 'Not due yet' : 'Pack tomorrow'),
      for (final t in mine.where((t) => t.order.daysAhead == 0 && t.item.packed))
        row(t,
            icon: AppIcons.check,
            tone: IconTone.blue,
            title: 'Task completed',
            line: '${t.item.shortText} · ${t.order.storeName}',
            note: 'Today'),
    ];

    return AppScaffold(
      appBar: const WhiteAppBar(title: 'Notifications', showBack: false, large: true),
      onRefresh: orders.refresh,
      children: [
        AsyncSection(
          status: orders.status,
          onRetry: orders.load,
          builder: (context) => rows.isEmpty
              ? const EmptyState(icon: AppIcons.bell, title: 'No notifications')
              : ListCard(children: rows),
        ),
      ],
    );
  }
}
