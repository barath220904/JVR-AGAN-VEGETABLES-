import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../features/auth/models/app_user.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/services/access_policy.dart';
import '../../features/finance/screens/add_expense_screen.dart';
import '../../features/finance/screens/add_money_entry_screen.dart';
import '../../features/finance/screens/finance_screen.dart';
import '../../features/finance/screens/store_account_screen.dart';
import '../../features/home/screens/manager_home_screen.dart';
import '../../features/home/screens/owner_home_screen.dart';
import '../../features/notifications/screens/reminders_screen.dart';
import '../../features/orders/screens/create_order_screen.dart';
import '../../features/orders/screens/order_details_screen.dart';
import '../../features/orders/screens/order_list_screen.dart';
import '../../features/reports/screens/reports_screen.dart';
import '../../features/settings/screens/backup_status_screen.dart';
import '../../features/settings/screens/business_profile_screen.dart';
import '../../features/settings/screens/more_screen.dart';
import '../../features/worker_portal/screens/my_tasks_screen.dart';
import '../../features/worker_portal/screens/task_details_screen.dart';
import '../../features/worker_portal/screens/worker_home_screen.dart';
import '../../features/worker_portal/screens/worker_notifications_screen.dart';
import '../../features/worker_portal/screens/worker_profile_screen.dart';
import '../../features/workers/screens/worker_form_screen.dart';
import '../../features/workers/screens/worker_list_screen.dart';
import 'role_shell.dart';
import 'routes.dart';

/// Builds the app's [GoRouter].
///
/// * Screens with the bottom navigation live inside one [ShellRoute].
/// * Everything else uses the root navigator, so it covers the nav bar.
/// * [redirect] sends signed-out users to login and keeps each role inside its own screens.
GoRouter buildRouter({required AuthProvider auth, String? initialLocation}) {
  final rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');
  final shellKey = GlobalKey<NavigatorState>(debugLabel: 'shell');

  /// A full screen page that covers the bottom navigation.
  GoRoute root(String path, Widget Function(GoRouterState s) build) => GoRoute(
        path: path,
        parentNavigatorKey: rootKey,
        builder: (context, state) => build(state),
      );

  /// A page inside the bottom navigation, switched without an animation.
  GoRoute tab(String path, Widget Function(GoRouterState s) build) => GoRoute(
        path: path,
        pageBuilder: (context, state) => NoTransitionPage<void>(key: state.pageKey, child: build(state)),
      );

  return GoRouter(
    navigatorKey: rootKey,
    initialLocation: initialLocation ?? Routes.login,
    refreshListenable: auth,
    /// Runs on every navigation and whenever the sign-in state changes.
    redirect: (context, state) {
      final path = state.uri.path;
      final signedOutPage = path == Routes.login;
      if (!auth.isLoggedIn) return signedOutPage ? null : Routes.login;
      if (signedOutPage || path == '/') return Routes.home;
      if (!AccessPolicy.canOpen(auth.role!, path)) return Routes.home;
      return null;
    },
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Page not found', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              FilledButton(onPressed: () => context.go(Routes.home), child: const Text('Go home')),
            ],
          ),
        ),
      ),
    ),
    routes: [
      GoRoute(path: '/', redirect: (_, _) => Routes.home),
      GoRoute(path: Routes.login, builder: (context, state) => const LoginScreen()),

      // Screens without the bottom navigation. Declared before the shell so that
      // '/orders/new' is not captured by '/orders/:id'.
      root(Routes.newOrder, (_) => const CreateOrderScreen()),
      root('/orders/:id', (s) => OrderDetailsScreen(orderId: s.pathParameters['id']!)),
      root(
        '/finance/entry',
        (s) => AddMoneyEntryScreen(
          storeId: s.uri.queryParameters['store'],
          gave: s.uri.queryParameters['gave'] == 'true',
        ),
      ),
      root('/finance/stores/:id', (s) => StoreAccountScreen(storeId: s.pathParameters['id']!)),
      root(Routes.addExpense, (_) => const AddExpenseScreen()),
      root(Routes.newWorker, (_) => const WorkerFormScreen()),
      root('/more/workers/:id', (s) => WorkerFormScreen(workerId: s.pathParameters['id'])),
      root(Routes.reminders, (_) => const RemindersScreen()),
      root(Routes.business, (_) => const BusinessProfileScreen()),
      root(Routes.backup, (_) => const BackupStatusScreen()),
      root('/my-tasks/:id', (s) => TaskDetailsScreen(itemId: s.pathParameters['id']!)),

      ShellRoute(
        navigatorKey: shellKey,
        builder: (context, state, child) => RoleShell(location: state.uri.path, child: child),
        routes: [
          tab(Routes.home, (_) => const _HomeScreen()),
          tab(Routes.orders, (_) => const OrderListScreen()),
          tab(Routes.reports, (_) => const ReportsScreen()),
          tab(Routes.finance, (_) => const FinanceScreen()),
          tab(Routes.more, (_) => const MoreScreen()),
          tab(Routes.workers, (_) => const WorkerListScreen()),
          tab(Routes.myTasks, (_) => const MyTasksScreen()),
          tab(Routes.workerNotifications, (_) => const WorkerNotificationsScreen()),
          tab(Routes.profile, (_) => const WorkerProfileScreen()),
        ],
      ),
    ],
  );
}

/// Picks the right home screen for the signed-in role.
class _HomeScreen extends StatelessWidget {
  const _HomeScreen();

  @override
  Widget build(BuildContext context) {
    return switch (context.watch<AuthProvider>().role) {
      UserRole.owner => const OwnerHomeScreen(),
      UserRole.manager => const ManagerHomeScreen(),
      UserRole.worker => const WorkerHomeScreen(),
      null => const SizedBox.shrink(),
    };
  }
}
