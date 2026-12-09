import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/widgets.dart';
import '../models/app_notification.dart';

/// List of notifications in one card. Unread rows are tinted and carry a dot.
class NotificationList extends StatelessWidget {
  const NotificationList({super.key, required this.items});
  final List<AppNotification> items;

  @override
  Widget build(BuildContext context) {
    return ListCard(children: [for (final n in items) _NotificationRow(n)]);
  }
}

class _NotificationRow extends StatelessWidget {
  const _NotificationRow(this.n);
  final AppNotification n;

  @override
  Widget build(BuildContext context) {
    return ListRow(
      crossAxisAlignment: CrossAxisAlignment.start,
      tint: n.read ? null : AppColors.unreadTint,
      onTap: n.route == null ? null : () => context.push(n.route!),
      leading: Padding(padding: const EdgeInsets.only(top: 2), child: IconBox(n.kind.icon, tone: n.kind.tone)),
      title: n.title,
      titleWidget: Text(n.title, style: AppText.bodyBold),
      subtitleWidget: Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Text(n.body, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
      ),
      subtitle: null,
      trailing: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: n.read ? Colors.transparent : AppColors.emerald, shape: BoxShape.circle),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: 74,
            child: Text(AppDates.ago(n.at), textAlign: TextAlign.end, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
          ),
        ],
      ),
    );
  }
}
