import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/services/access_policy.dart';
import '../../notifications/providers/notifications_provider.dart';
import '../models/settings_models.dart';
import '../providers/settings_provider.dart';

class _Entry {
  const _Entry(this.title, this.icon, this.tone, this.route, {this.badge});
  final String title;
  final String icon;
  final IconTone tone;
  final String route;
  final Widget? badge;
}

/// "More" tab for owner and manager. Entries are filtered by the role's access.
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final yes = await showConfirmSheet(
      context,
      icon: AppIcons.logout,
      title: 'Logout of Mandi Manager?',
      message: 'You will need your mobile number and password to sign in again.',
      confirmLabel: 'Yes, logout',
      cancelLabel: 'Stay signed in',
      destructive: true,
    );
    if (yes) auth.logout();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user!;
    final settings = context.watch<SettingsProvider>();
    final notes = context.watch<NotificationsProvider>();
    final perms = settings.permissions;
    final unread = notes.unreadStaff(user.role, perms);
    bool can(String route) => AccessPolicy.canOpen(user.role, perms, route);

    final people = [
      _Entry('Workers', AppIcons.users, IconTone.green, Routes.workers),
      _Entry('Assigned tasks', AppIcons.tasks, IconTone.amber, Routes.tasks),
      _Entry('Upcoming orders', AppIcons.calendar, IconTone.blue, Routes.upcoming),
      _Entry('Notifications', AppIcons.bell, IconTone.purple, Routes.notifications,
          badge: unread > 0 ? StatusBadge('$unread new', BadgeTone.pending) : null),
    ].where((e) => can(e.route)).toList();

    final backedUp = settings.backups.isNotEmpty && settings.backups.first.outcome == BackupOutcome.success;
    final config = [
      _Entry('Business profile', AppIcons.store, IconTone.grey, Routes.business),
      _Entry('User management', AppIcons.user, IconTone.grey, Routes.users),
      _Entry('Role permissions', AppIcons.shield, IconTone.grey, Routes.permissions),
      _Entry('Notification preferences', AppIcons.sliders, IconTone.grey, Routes.notificationPrefs),
      _Entry('Backup status', AppIcons.cloud, IconTone.grey, Routes.backup,
          badge: backedUp ? const StatusBadge('Backed up', BadgeTone.done) : null),
    ].where((e) => can(e.route)).toList();

    Widget group(List<_Entry> items) => ListCard(children: [
          for (final e in items)
            ListRow(
              onTap: () => context.push(e.route),
              leading: IconBox(e.icon, tone: e.tone),
              title: '',
              titleWidget: Text(e.title, style: AppText.bodyBold),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                if (e.badge != null) ...[e.badge!, const SizedBox(width: 8)],
                const AppIcon(AppIcons.right, size: 18, color: AppColors.muted),
              ]),
            ),
        ]);

    return AppScaffold(
      appBar: const WhiteAppBar(title: 'More', large: true, showBack: false),
      children: [
        AppCard(
          child: Row(
            children: [
              Avatar(Avatar.initialsOf(user.name), size: 60),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.name, style: AppText.heading),
                    Text(settings.profile.name, style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
                    const SizedBox(height: 4),
                    StatusBadge(user.role.badge, BadgeTone.done),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (people.isNotEmpty) ...[const _Caps('People and work'), group(people)],
        if (config.isNotEmpty) ...[const _Caps('Settings'), group(config)],
        AppButton(label: 'Logout', icon: AppIcons.logout, kind: ButtonKind.dangerOutline, onPressed: () => _logout(context)),
      ],
    );
  }
}

class _Caps extends StatelessWidget {
  const _Caps(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.symmetric(horizontal: 2), child: CapsLabel(text));
}
