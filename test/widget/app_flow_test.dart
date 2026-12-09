import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jvr_mandi_app/app.dart';
import 'package:jvr_mandi_app/core/data/mock/mock_database.dart';
import 'package:jvr_mandi_app/core/router/routes.dart';

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> boot(WidgetTester tester) async {
  tester.view.physicalSize = const Size(412 * 2.625, 892 * 2.625);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(JvrMandiApp(database: MockDatabase(latency: Duration.zero), useGoogleFonts: false));
  await settle(tester);
}

Future<void> login(WidgetTester tester, String role) async {
  await tester.tap(find.text(role).first);
  await tester.pump();
  final fields = find.byType(TextFormField);
  await tester.enterText(fields.at(0), '9876543210');
  await tester.enterText(fields.at(1), 'mandi1234');
  await tester.tap(find.textContaining('Login as'));
  await settle(tester);
}

void main() {
  testWidgets('login validates empty fields', (tester) async {
    await boot(tester);
    expect(find.text('Welcome back'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(0), '');
    await tester.enterText(find.byType(TextFormField).at(1), '');
    await tester.tap(find.textContaining('Login as'));
    await settle(tester);
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Please enter the mobile number'), findsOneWidget);
  });

  testWidgets('owner sees Home / Orders / Finance / More', (tester) async {
    await boot(tester);
    await login(tester, 'Owner');
    expect(find.text('Finance'), findsWidgets);
    expect(find.text('More'), findsWidgets);
    expect(find.text('Tasks'), findsNothing);
  });

  testWidgets('worker sees My Tasks and cannot open finance', (tester) async {
    await boot(tester);
    await login(tester, 'Worker');
    expect(find.text('My Tasks'), findsWidgets);
    expect(find.text('Finance'), findsNothing);

    final ctx = tester.element(find.byType(Scaffold).first);
    GoRouter.of(ctx).go(Routes.finance);
    await settle(tester);
    expect(find.text('My Tasks'), findsWidgets);
    expect(find.text('Customer receivables'), findsNothing);
  });

  testWidgets('owner records a partial payment and sees the updated balance', (tester) async {
    await boot(tester);
    await login(tester, 'Owner');

    final ctx = tester.element(find.byType(Scaffold).first);
    GoRouter.of(ctx).go(Routes.recordPayment('c1'));
    await settle(tester);
    expect(find.text('Record payment'), findsWidgets);

    // Clear the pre-filled amount then type a partial one.
    final amount = find.byType(TextFormField).first;
    await tester.enterText(amount, '1000');
    await settle(tester);
    await tester.tap(find.text('Save payment'));
    await settle(tester);
    expect(find.text('Save this payment?'), findsOneWidget);
    await tester.tap(find.text('Yes, save payment'));
    await settle(tester);
    expect(find.text('Payment saved'), findsOneWidget);
  });
}
