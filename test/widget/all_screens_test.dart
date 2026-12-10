import 'package:flutter_test/flutter_test.dart';
import 'package:jvr_mandi_app/core/router/routes.dart';
import 'package:material_ui/material_ui.dart';

import 'app_flow_test.dart' as flow;

/// Opens every screen for each role, on a normal and a small phone, and fails on
/// any build or layout exception (overflow, missing provider, bad route parameter).
void main() {
  final owner = <String>[
    Routes.home, Routes.orders, Routes.newOrder, Routes.order('2481'), Routes.order('2484'), Routes.reports,
    Routes.finance, Routes.store('s1'), Routes.store('s6'), Routes.moneyEntry(storeId: 's1', gave: true),
    Routes.addExpense, Routes.more, Routes.workers, Routes.newWorker, Routes.worker('w1'), Routes.reminders,
    Routes.business, Routes.backup, //
  ];
  final manager = <String>[Routes.home, Routes.orders, Routes.order('2483'), Routes.reports, Routes.more, Routes.reminders];
  final worker = <String>[
    Routes.home, Routes.myTasks, Routes.myTask('2481-1'), Routes.workerNotifications, Routes.profile //
  ];

  Future<void> visit(WidgetTester tester, String role, List<String> routes, Size size) async {
    await flow.boot(tester, size: size);
    await flow.login(tester, role);
    for (final r in routes) {
      await flow.go(tester, r);
      // Build the rows below the fold as well.
      if (find.byType(Scrollable).evaluate().isNotEmpty) {
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -1500), warnIfMissed: false);
        await flow.settle(tester);
      }
      final err = tester.takeException();
      if (err != null) fail('$role -> $r at $size threw $err');
    }
  }

  for (final size in const [Size(412, 892), Size(320, 640)]) {
    testWidgets('owner screens build at $size', (t) => visit(t, 'Owner', owner, size));
    testWidgets('manager screens build at $size', (t) => visit(t, 'Manager', manager, size));
    testWidgets('worker screens build at $size', (t) => visit(t, 'Worker', worker, size));
  }
}
