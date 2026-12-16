import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/tr.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/providers/auth_provider.dart';
import '../../orders/providers/orders_provider.dart';

/// Notices are worked out from the worker's own tasks.
class WorkerNotificationsScreen extends StatelessWidget {
  const WorkerNotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tr = Tr.of(context);
    final orders = context.watch<OrdersProvider>();
    final mine = orders.tasksOf(context.watch<AuthProvider>().user?.workerId);

    /// Builds one notice; tapping it opens the task.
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
            title: '${t.order.daysAhead < 0 ? tr('Overdue', 'தாமதம்') : tr('New task', 'புதிய வேலை')}: '
                '${tr.item(t.item.vegetable, t.item.kgText)}',
            line: t.order.storeName,
            note: t.order.daysAhead < 0
                ? tr('Was due ${tr.dowDayMonth(t.order.packDate)}',
                    '${tr.dowDayMonth(t.order.packDate)} அன்றே முடிக்க வேண்டியது')
                : tr.dayTime(t.order.placedAt),
            unread: true),
      for (final t in mine.where((t) => t.order.daysAhead > 0 && !t.item.packed))
        row(t,
            icon: AppIcons.calendar,
            tone: IconTone.blue,
            title: '${tr('Coming later', 'அடுத்து')}: ${tr.item(t.item.vegetable, t.item.kgText)}',
            line: '${t.order.storeName} · ${tr('pack for', 'பேக் செய்ய:')} ${tr.dowDayMonth(t.order.packDate)}',
            note: t.order.daysAhead > 1 ? tr('Not due yet', 'இன்னும் நாள் உள்ளது') : tr('Pack tomorrow', 'நாளை பேக் செய்யவும்')),
      for (final t in mine.where((t) => t.order.daysAhead == 0 && t.item.packed))
        row(t,
            icon: AppIcons.check,
            tone: IconTone.blue,
            title: tr('Task completed', 'வேலை முடிந்தது'),
            line: '${tr.item(t.item.vegetable, t.item.kgText)} · ${t.order.storeName}',
            note: tr('Today', 'இன்று')),
    ];

    return AppScaffold(
      appBar: WhiteAppBar(title: tr('Notifications', 'அறிவிப்புகள்'), showBack: false, large: true),
      onRefresh: orders.refresh,
      children: [
        AsyncSection(
          status: orders.status,
          onRetry: orders.load,
          error: tr.error(orders.load),
          builder: (context) => rows.isEmpty
              ? EmptyState(icon: AppIcons.bell, title: tr('No notifications', 'அறிவிப்புகள் இல்லை'))
              : ListCard(children: rows),
        ),
      ],
    );
  }
}
