import 'package:go_router/go_router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jvr_mandi_app/core/router/routes.dart';
import 'package:material_ui/material_ui.dart';

import 'app_flow_test.dart' as flow;

/// Opens every screen for each role and fails on any build/layout exception
/// (overflow, missing provider, bad route parameter).
void main() {
  final owner = <String>[
    Routes.home, Routes.orders, Routes.upcoming, Routes.newOrder, Routes.order('2481'),
    Routes.finance, Routes.receivables, Routes.customerLedger('c1'), Routes.recordPayment('c1'),
    Routes.payables, Routes.paySupplierAny, Routes.supplierLedger('s1'), Routes.paySupplier('s1'),
    Routes.expenses, Routes.addExpense, Routes.transactions, Routes.more, Routes.workers,
    Routes.newWorker, Routes.tasks, Routes.assignTask, Routes.notifications, Routes.business,
    Routes.users, Routes.newUser, Routes.permissions, Routes.notificationPrefs, Routes.backup,
  ];
  final manager = <String>[Routes.home, Routes.orders, Routes.tasks, Routes.more, Routes.workers, Routes.notifications];
  final worker = <String>[Routes.home, Routes.myTasks, Routes.workerNotifications, Routes.profile];

  Future<void> visit(WidgetTester tester, String role, List<String> routes) async {
    await flow.boot(tester);
    await flow.login(tester, role);
    for (final r in routes) {
      final ctx = tester.element(find.byType(Scaffold).first);
      GoRouter.of(ctx).go(r);
      await flow.settle(tester);
      final err = tester.takeException();
      if (err != null) fail('$role -> $r threw $err');
    }
  }

  testWidgets('owner screens build without errors', (t) => visit(t, 'Owner', owner));
  testWidgets('manager screens build without errors', (t) => visit(t, 'Manager', manager));
  testWidgets('worker screens build without errors', (t) => visit(t, 'Worker', worker));
}
