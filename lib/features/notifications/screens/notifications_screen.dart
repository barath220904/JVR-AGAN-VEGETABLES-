import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/app_exception.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/providers/auth_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../models/app_notification.dart';
import '../providers/notifications_provider.dart';
import '../widgets/notification_widgets.dart';

/// Owner and manager notifications (with category filter). Workers use [WorkerNotificationsScreen].
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  NotificationCategory? _filter;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NotificationsProvider>();
    final role = context.watch<AuthProvider>().role!;
    final perms = context.watch<SettingsProvider>().permissions;
    final inbox = provider.staffInbox(role, perms);
    final list = inbox.where((n) => _filter == null || n.category == _filter).toList();
    final hasUnread = inbox.any((n) => !n.read);

    return AppScaffold(
      appBar: WhiteAppBar(
        title: 'Notifications',
        actions: [
          AppButton(
            label: 'Mark all read',
            small: true,
            fill: false,
            kind: ButtonKind.secondary,
            onPressed: hasUnread
                ? () async {
                    try {
                      await provider.markAllRead(NotificationAudience.staff);
                    } on AppException catch (e) {
                      if (context.mounted) AppToast.error(context, e.message);
                    }
                  }
                : null,
          ),
        ],
      ),
      onRefresh: provider.refresh,
      children: [
        FilterChips<NotificationCategory?>(
          values: [null, ...NotificationCategory.values],
          labelOf: (c) => c?.label ?? 'All',
          selected: _filter,
          onChanged: (c) => setState(() => _filter = c),
        ),
        if (provider.isLoading)
          const SkeletonRows(count: 5)
        else if (provider.hasError)
          ErrorState(onRetry: provider.load)
        else if (list.isEmpty)
          const EmptyState(icon: AppIcons.bell, title: 'You are all caught up', message: 'New alerts will appear here.')
        else
          NotificationList(items: list),
      ],
    );
  }
}
