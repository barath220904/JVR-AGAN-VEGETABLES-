import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/widgets.dart';
import '../../auth/providers/auth_provider.dart';
import '../../notifications/models/app_notification.dart';
import '../../notifications/providers/notifications_provider.dart';
import '../../notifications/widgets/notification_widgets.dart';

class WorkerNotificationsScreen extends StatelessWidget {
  const WorkerNotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NotificationsProvider>();
    final workerId = context.watch<AuthProvider>().user?.workerId;
    final items = provider.workerInbox(workerId);
    final hasUnread = items.any((n) => !n.read);

    return AppScaffold(
      appBar: WhiteAppBar(
        title: 'Notifications',
        large: true,
        showBack: false,
        actions: [
          if (hasUnread)
            AppButton(
              label: 'Mark all read',
              small: true,
              fill: false,
              kind: ButtonKind.secondary,
              onPressed: () => provider.markAllRead(NotificationAudience.worker, workerId: workerId),
            ),
        ],
      ),
      onRefresh: provider.refresh,
      children: [
        if (provider.isLoading)
          const SkeletonRows(count: 4)
        else if (provider.hasError)
          ErrorState(onRetry: provider.load)
        else if (items.isEmpty)
          const EmptyState(icon: AppIcons.bell, title: 'You are all caught up', message: 'New alerts will appear here.')
        else
          NotificationList(items: items),
      ],
    );
  }
}
