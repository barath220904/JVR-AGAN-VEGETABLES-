import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../features/auth/providers/auth_provider.dart';
import 'role_nav.dart';

/// Hosts every screen that shows the bottom navigation for the signed-in role.
class RoleShell extends StatelessWidget {
  const RoleShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  /// Puts the role's bottom bar under the current screen.
  Widget build(BuildContext context) {
    final role = context.watch<AuthProvider>().role;
    if (role == null) return child;
    return Scaffold(
      body: child,
      bottomNavigationBar: RoleNavBar(
        role: role,
        location: location,
        onSelect: (route) => context.go(route),
      ),
    );
  }
}
