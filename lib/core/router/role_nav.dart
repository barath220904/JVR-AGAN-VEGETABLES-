import 'package:material_ui/material_ui.dart';

import '../../features/auth/models/app_user.dart';
import '../l10n/tr.dart';
import '../theme/app_colors.dart';
import '../widgets/app_icons.dart';
import 'routes.dart';

/// One button of the bottom bar. [tamil] is shown when Tamil is on.
class NavItem {
  const NavItem(this.label, this.icon, this.route, {this.tamil});
  final String label;
  final String? tamil;
  final String icon;
  final String route;
}

/// Bottom navigation per role (see "Role-based navigation" on the design board).
abstract final class RoleNav {
  static const _home = NavItem('Home', AppIcons.home, Routes.home);
  static const _orders = NavItem('Orders', AppIcons.orders, Routes.orders);
  static const _reports = NavItem('Reports', AppIcons.activity, Routes.reports);
  static const _more = NavItem('More', AppIcons.grid, Routes.more);

  /// The buttons for a role, left to right.
  static List<NavItem> items(UserRole role) => switch (role) {
        UserRole.owner => const [_home, _orders, _reports, NavItem('Finance', AppIcons.wallet, Routes.finance), _more],
        UserRole.manager => const [_home, _orders, _reports, _more],
        UserRole.worker => const [
            NavItem('Home', AppIcons.home, Routes.home, tamil: 'முகப்பு'),
            NavItem('My Tasks', AppIcons.tasks, Routes.myTasks, tamil: 'வேலைகள்'),
            NavItem('Notifications', AppIcons.bell, Routes.workerNotifications, tamil: 'அறிவிப்பு'),
            NavItem('Profile', AppIcons.user, Routes.profile, tamil: 'சுயவிவரம்'),
          ],
      };

  /// Which tab is highlighted for [location]. Screens under More keep More lit.
  static int activeIndex(UserRole role, String location) {
    final list = items(role);
    final at = list.indexWhere((i) => location == i.route || location.startsWith('${i.route}/'));
    return at < 0 ? list.length - 1 : at;
  }
}

/// Bottom navigation bar (`.nav`): 56 px items, emerald tint on the active one.
class RoleNavBar extends StatelessWidget {
  const RoleNavBar({super.key, required this.role, required this.location, required this.onSelect});

  final UserRole role;
  final String location;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final items = RoleNav.items(role);
    final active = RoleNav.activeIndex(role, location);
    return Container(
      decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: AppColors.border))),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const SizedBox(width: 4),
                Expanded(child: _Tab(item: items[i], on: i == active, onTap: () => onSelect(items[i].route))),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// One button: icon over label, highlighted when its screen is showing.
class _Tab extends StatelessWidget {
  const _Tab({required this.item, required this.on, required this.onTap});
  final NavItem item;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = on ? AppColors.forest : AppColors.muted;
    final label = Tr.of(context)(item.label, item.tamil ?? item.label);
    return Semantics(
      button: true,
      selected: on,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          decoration: BoxDecoration(color: on ? AppColors.emerald50 : Colors.transparent, borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppIcon(item.icon, size: 22, color: color),
              const SizedBox(height: 3),
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
            ],
          ),
        ),
      ),
    );
  }
}
