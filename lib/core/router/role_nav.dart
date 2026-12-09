import 'package:material_ui/material_ui.dart';

import '../../features/auth/models/app_user.dart';
import '../theme/app_colors.dart';
import '../widgets/app_icons.dart';
import 'routes.dart';

class NavItem {
  const NavItem(this.label, this.icon, this.route);
  final String label;
  final String icon;
  final String route;
}

/// Bottom navigation per role (see "Role-based navigation" on the design board).
abstract final class RoleNav {
  static List<NavItem> items(UserRole role) {
    switch (role) {
      case UserRole.owner:
        return const [
          NavItem('Home', AppIcons.home, Routes.home),
          NavItem('Orders', AppIcons.orders, Routes.orders),
          NavItem('Finance', AppIcons.wallet, Routes.finance),
          NavItem('More', AppIcons.grid, Routes.more),
        ];
      case UserRole.manager:
        return const [
          NavItem('Home', AppIcons.home, Routes.home),
          NavItem('Orders', AppIcons.orders, Routes.orders),
          NavItem('Tasks', AppIcons.tasks, Routes.tasks),
          NavItem('More', AppIcons.grid, Routes.more),
        ];
      case UserRole.worker:
        return const [
          NavItem('Home', AppIcons.home, Routes.home),
          NavItem('My Tasks', AppIcons.tasks, Routes.myTasks),
          NavItem('Notifications', AppIcons.bell, Routes.workerNotifications),
          NavItem('Profile', AppIcons.user, Routes.profile),
        ];
    }
  }

  /// Which tab is highlighted for [location].
  static int activeIndex(UserRole role, String location) {
    bool under(String base) => location == base || location.startsWith('$base/');
    switch (role) {
      case UserRole.owner:
        if (location == Routes.home) return 0;
        if (under(Routes.orders)) return 1;
        if (under(Routes.finance)) return 2;
        return 3;
      case UserRole.manager:
        if (location == Routes.home) return 0;
        if (under(Routes.orders)) return 1;
        if (under(Routes.tasks)) return 2;
        return 3;
      case UserRole.worker:
        if (location == Routes.home) return 0;
        if (under(Routes.myTasks)) return 1;
        if (location == Routes.workerNotifications) return 2;
        return 3;
    }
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

class _Tab extends StatelessWidget {
  const _Tab({required this.item, required this.on, required this.onTap});
  final NavItem item;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = on ? AppColors.forest : AppColors.muted;
    return Semantics(
      button: true,
      selected: on,
      label: item.label,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          decoration: BoxDecoration(color: on ? AppColors.emerald50 : Colors.transparent, borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppIcon(item.icon, size: 22, color: color),
              const SizedBox(height: 3),
              Text(item.label,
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
