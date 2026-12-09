import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../features/auth/models/app_user.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/services/access_policy.dart';
import '../../features/dashboard/screens/admin_dashboard_screen.dart';
import '../../features/dashboard/screens/manager_dashboard_screen.dart';
import '../../features/finance/screens/add_expense_screen.dart';
import '../../features/finance/screens/customer_ledger_screen.dart';
import '../../features/finance/screens/expenses_screen.dart';
import '../../features/finance/screens/finance_hub_screen.dart';
import '../../features/finance/screens/pay_supplier_screen.dart';
import '../../features/finance/screens/payables_screen.dart';
import '../../features/finance/screens/receivables_screen.dart';
import '../../features/finance/screens/record_payment_screen.dart';
import '../../features/finance/screens/supplier_ledger_screen.dart';
import '../../features/finance/screens/transactions_screen.dart';
import '../../features/notifications/screens/notifications_screen.dart';
import '../../features/orders/screens/create_order_screen.dart';
import '../../features/orders/screens/order_details_screen.dart';
import '../../features/orders/screens/order_list_screen.dart';
import '../../features/orders/screens/upcoming_orders_screen.dart';
import '../../features/settings/providers/settings_provider.dart';
import '../../features/settings/screens/backup_status_screen.dart';
import '../../features/settings/screens/business_profile_screen.dart';
import '../../features/settings/screens/more_screen.dart';
import '../../features/settings/screens/notification_prefs_screen.dart';
import '../../features/settings/screens/role_permissions_screen.dart';
import '../../features/settings/screens/user_management_screen.dart';
import '../../features/tasks/screens/assign_task_screen.dart';
import '../../features/tasks/screens/assigned_tasks_screen.dart';
import '../../features/tasks/screens/task_details_screen.dart';
import '../../features/workers/screens/worker_form_screen.dart';
import '../../features/workers/screens/worker_list_screen.dart';
import '../../features/worker_portal/screens/my_tasks_screen.dart';
import '../../features/worker_portal/screens/worker_dashboard_screen.dart';
import '../../features/worker_portal/screens/worker_notifications_screen.dart';
import '../../features/worker_portal/screens/worker_profile_screen.dart';
import 'role_shell.dart';
import 'routes.dart';

/// Builds the app's [GoRouter].
///
/// * Screens with the bottom navigation live inside one [ShellRoute].
/// * Forms and confirmation flows use the root navigator, so they cover the nav bar.
/// * [redirect] sends signed-out users to login and keeps each role inside its own screens.
GoRouter buildRouter({required AuthProvider auth, required SettingsProvider settings, String? initialLocation}) {
  final rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');
  final shellKey = GlobalKey<NavigatorState>(debugLabel: 'shell');

  GoRoute root(String path, Widget Function(GoRouterState s) build) => GoRoute(
        path: path,
        parentNavigatorKey: rootKey,
        builder: (context, state) => build(state),
      );

  GoRoute tab(String path, Widget Function(GoRouterState s) build) => GoRoute(
        path: path,
        pageBuilder: (context, state) => NoTransitionPage<void>(key: state.pageKey, child: build(state)),
      );

  GoRoute page(String path, Widget Function(GoRouterState s) build) => GoRoute(
        path: path,
        builder: (context, state) => build(state),
      );

  return GoRouter(
    navigatorKey: rootKey,
    initialLocation: initialLocation ?? Routes.login,
    refreshListenable: Listenable.merge([auth, settings]),
    redirect: (context, state) {
      final path = state.uri.path;
      if (!auth.isLoggedIn) return path == Routes.login ? null : Routes.login;
      if (path == Routes.login || path == '/') return Routes.home;
      if (!AccessPolicy.canOpen(auth.role!, settings.permissions, path)) return Routes.home;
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

      // Full-screen forms (no bottom nav). Declared before the shell so that
      // '/orders/new' is not captured by '/orders/:id'.
      root(Routes.newOrder, (_) => const CreateOrderScreen()),
      root('/finance/receivables/:id/pay', (s) => RecordPaymentScreen(customerId: s.pathParameters['id']!)),
      root(Routes.paySupplierAny, (_) => const PaySupplierScreen()),
      root('/finance/payables/:id/pay', (s) => PaySupplierScreen(supplierId: s.pathParameters['id'])),
      root(Routes.addExpense, (_) => const AddExpenseScreen()),
      root(Routes.assignTask, (s) => AssignTaskScreen(orderId: s.uri.queryParameters['orderId'])),
      root(Routes.newWorker, (_) => const WorkerFormScreen()),
      root('/more/workers/:id', (s) => WorkerFormScreen(workerId: s.pathParameters['id'])),
      root(Routes.newUser, (_) => const UserFormScreen()),
      root('/settings/users/:id', (s) => UserFormScreen(userId: s.pathParameters['id'])),

      ShellRoute(
        navigatorKey: shellKey,
        builder: (context, state, child) => RoleShell(location: state.uri.path, child: child),
        routes: [
          tab(Routes.home, (_) => const _HomeScreen()),
          tab(Routes.orders, (_) => const OrderListScreen()),
          tab(Routes.finance, (_) => const FinanceHubScreen()),
          tab(Routes.more, (_) => const MoreScreen()),
          tab(Routes.tasks, (_) => const AssignedTasksScreen()),
          tab(Routes.myTasks, (_) => const MyTasksScreen()),
          tab(Routes.workerNotifications, (_) => const WorkerNotificationsScreen()),
          tab(Routes.profile, (_) => const WorkerProfileScreen()),

          page(Routes.upcoming, (_) => const UpcomingOrdersScreen()),
          page('/orders/:id', (s) => OrderDetailsScreen(orderId: s.pathParameters['id']!)),

          page(Routes.receivables, (_) => const ReceivablesScreen()),
          page('/finance/receivables/:id', (s) => CustomerLedgerScreen(customerId: s.pathParameters['id']!)),
          page(Routes.payables, (_) => const PayablesScreen()),
          page('/finance/payables/:id', (s) => SupplierLedgerScreen(supplierId: s.pathParameters['id']!)),
          page(Routes.expenses, (_) => const ExpensesScreen()),
          page(Routes.transactions, (_) => const TransactionsScreen()),

          page('/tasks/:id', (s) => TaskDetailsScreen(taskId: s.pathParameters['id']!)),
          page('/my-tasks/:id', (s) => TaskDetailsScreen(taskId: s.pathParameters['id']!)),
          page(Routes.notifications, (_) => const NotificationsScreen()),

          page(Routes.workers, (_) => const WorkerListScreen()),
          page(Routes.business, (_) => const BusinessProfileScreen()),
          page(Routes.users, (_) => const UserManagementScreen()),
          page(Routes.permissions, (_) => const RolePermissionsScreen()),
          page(Routes.notificationPrefs, (_) => const NotificationPrefsScreen()),
          page(Routes.backup, (_) => const BackupStatusScreen()),
        ],
      ),
    ],
  );
}

/// Picks the right dashboard for the signed-in role.
class _HomeScreen extends StatelessWidget {
  const _HomeScreen();

  @override
  Widget build(BuildContext context) {
    return switch (context.watch<AuthProvider>().role) {
      UserRole.owner => const AdminDashboardScreen(),
      UserRole.manager => const ManagerDashboardScreen(),
      UserRole.worker => const WorkerDashboardScreen(),
      null => const SizedBox.shrink(),
    };
  }
}
