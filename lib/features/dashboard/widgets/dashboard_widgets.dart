import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../auth/providers/auth_provider.dart';
import '../../notifications/providers/notifications_provider.dart';
import '../../../core/router/routes.dart';
import '../../../core/widgets/widgets.dart';
import '../../settings/providers/settings_provider.dart';

/// One tile of the "Quick actions" grid (`.qa`).
class QuickAction {
  const QuickAction(this.label, this.icon, this.tone, this.route);
  final String label;
  final String icon;
  final IconTone tone;
  final String route;
}

class QuickActionsCard extends StatelessWidget {
  const QuickActionsCard({super.key, required this.actions});
  final List<QuickAction> actions;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      child: Row(
        children: [
          for (final a in actions)
            Expanded(
              child: Semantics(
                button: true,
                label: a.label,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => context.push(a.route),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconBox(a.icon, tone: a.tone, size: 52, iconSize: 24),
                        const SizedBox(height: 6),
                        Text(a.label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Bell button with an unread dot, used in the green dashboard bars.
class BellButton extends StatelessWidget {
  const BellButton({super.key, this.worker = false});

  /// Worker dashboards use the worker inbox and route.
  final bool worker;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final notes = context.watch<NotificationsProvider>();
    final perms = context.watch<SettingsProvider>().permissions;
    final unread = worker ? notes.unreadWorker(auth.user?.workerId) : notes.unreadStaff(auth.role!, perms);
    return IconBtn(
      icon: AppIcons.bell,
      semanticLabel: 'Notifications',
      onGreen: true,
      showDot: unread > 0,
      onPressed: () => worker ? context.go(Routes.workerNotifications) : context.push(Routes.notifications),
    );
  }
}

/// Small coloured count tile (Pending / Completed / Upcoming).
class CountTile extends StatelessWidget {
  const CountTile({super.key, required this.label, required this.value, required this.color, this.onTap});
  final String label;
  final int value;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return KpiCard(label: label, value: '$value', valueColor: color, centered: true, onTap: onTap);
  }
}

/// Splits [tiles] evenly in a row with the design's 10 px gap.
class TileRow extends StatelessWidget {
  const TileRow({super.key, required this.tiles, this.gap = 10});
  final List<Widget> tiles;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < tiles.length; i++) ...[
            if (i > 0) SizedBox(width: gap),
            Expanded(child: tiles[i]),
          ],
        ],
      ),
    );
  }
}

/// Muted centered footnote.
class Footnote extends StatelessWidget {
  const Footnote(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: AppColors.muted));
}
