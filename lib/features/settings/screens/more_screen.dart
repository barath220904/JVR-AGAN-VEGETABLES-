import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/models/app_user.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/settings_provider.dart';

Future<void> confirmLogout(BuildContext context) async {
  final auth = context.read<AuthProvider>();
  final ok = await showConfirmSheet(
    context,
    title: 'Logout?',
    message: 'You will need your mobile number and password to sign in again.',
    confirmLabel: 'Yes, logout',
    cancelLabel: 'Stay signed in',
    destructive: true,
  );
  // The router redirects to the login screen.
  if (ok) await auth.logout();
}

/// Name, business and role of the signed-in user.
class UserCard extends StatelessWidget {
  const UserCard({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final business = context.watch<SettingsProvider>().profile.name;
    if (user == null) return const SizedBox.shrink();
    return AppCard(
      child: Row(
        children: [
          Avatar(Avatar.initialsOf(user.name), size: 60),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user.name, style: AppText.heading),
                Text('$business · ${user.role.label}', style: AppText.caption),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final owner = context.watch<AuthProvider>().role == UserRole.owner;

    Widget link(String title, String icon, String route) => ListRow(
          leading: IconBox(icon),
          title: title,
          trailing: const AppIcon(AppIcons.right, size: 18),
          onTap: () => context.push(route),
        );

    return AppScaffold(
      appBar: const WhiteAppBar(title: 'More', showBack: false, large: true),
      children: [
        const UserCard(),
        ListCard(children: [
          if (owner) ...[
            link('Workers', AppIcons.users, Routes.workers),
            link('Business profile', AppIcons.store, Routes.business),
            link('Backup status', AppIcons.cloud, Routes.backup),
          ] else
            link('Reminders', AppIcons.bell, Routes.reminders),
        ]),
        AppButton(
          label: 'Logout',
          icon: AppIcons.logout,
          kind: ButtonKind.dangerOutline,
          onPressed: () => confirmLogout(context),
        ),
      ],
    );
  }
}
