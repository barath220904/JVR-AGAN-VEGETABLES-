import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jvr_mandi_app/app.dart';
import 'package:jvr_mandi_app/core/data/mock/mock_database.dart';
import 'package:jvr_mandi_app/core/router/routes.dart';
import 'package:jvr_mandi_app/features/orders/models/order.dart';
import 'package:jvr_mandi_app/core/widgets/widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const phones = {'Owner': '9876543210', 'Manager': '9840233445', 'Worker': '9944455210'};

/// Names of the files handed to the share sheet.
final shared = <String>[];

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> boot(WidgetTester tester, {Size size = const Size(412, 892), MockDatabase? database}) async {
  tester.view.physicalSize = size * 2.625;
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  shared.clear();
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(JvrMandiApp(
    database: database ?? MockDatabase(latency: Duration.zero),
    useGoogleFonts: false,
    shareFile: (String name, Uint8List bytes) async => shared.add(name),
  ));
  await settle(tester);
}

Future<void> login(WidgetTester tester, String role) async {
  final fields = find.byType(TextFormField);
  await tester.enterText(fields.at(0), phones[role]!);
  await press(tester, find.widgetWithText(AppButton, 'Continue'));
  // The owner types the password; managers and workers type their PIN.
  await tester.enterText(find.byType(TextFormField).at(1), role == 'Owner' ? 'mandi1234' : '1234');
  await press(tester, find.widgetWithText(AppButton, 'Login'));
}

Future<void> press(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
  await settle(tester);
}

Future<void> go(WidgetTester tester, String route) async {
  GoRouter.of(tester.element(find.byType(Scaffold).first)).go(route);
  await settle(tester);
}

/// Scrolls the visible list until [target] is built.
Future<void> scrollTo(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(target, 200, scrollable: find.byType(Scrollable).first);
  await settle(tester);
}

/// Sample data with one unpacked item, given to the signed-in worker, from yesterday.
MockDatabase withOverdueCarrot() {
  final db = MockDatabase(latency: Duration.zero);
  final late = db.orders.firstWhere((o) => o.id == '2476');
  db.orders[db.orders.indexOf(late)] = late.withItems([
    const OrderItem(id: '2476-0', vegetable: 'Carrot', kg: 50, workerId: 'w2', packed: false),
  ]);
  return db;
}

void main() {
  testWidgets('login checks the number, and the owner needs the right password', (tester) async {
    await boot(tester);
    await tester.enterText(find.byType(TextFormField).at(0), '');
    await press(tester, find.widgetWithText(AppButton, 'Continue'));
    expect(find.text('Please enter the mobile number'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(0), phones['Owner']!);
    await press(tester, find.widgetWithText(AppButton, 'Continue'));
    await tester.enterText(find.byType(TextFormField).at(1), 'wrong-pass');
    await press(tester, find.widgetWithText(AppButton, 'Login'));
    expect(find.textContaining('Wrong mobile number or password'), findsOneWidget);
  });

  testWidgets('each role gets its own tabs', (tester) async {
    await boot(tester);
    await login(tester, 'Owner');
    expect(find.text('Finance'), findsOneWidget);
    expect(find.text('Reports'), findsOneWidget);
    expect(find.text('5/8'), findsOneWidget);

    await go(tester, Routes.more);
    await press(tester, find.widgetWithText(AppButton, 'Logout'));
    await press(tester, find.text('Yes, logout'));
    await login(tester, 'Manager');
    expect(find.text('Reports'), findsOneWidget);
    expect(find.text('Finance'), findsNothing);
    await go(tester, Routes.finance);
    expect(find.text('Needs a worker'), findsOneWidget);
  });

  testWidgets('a new number joins as a worker with a PIN', (tester) async {
    await boot(tester);
    await tester.enterText(find.byType(TextFormField).at(0), '9944412345');
    await press(tester, find.widgetWithText(AppButton, 'Continue'));
    expect(find.text('Join the team'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(1), 'Ravi');
    await tester.enterText(find.byType(TextFormField).at(2), '4321');
    await tester.enterText(find.byType(TextFormField).at(3), '4321');
    await press(tester, find.widgetWithText(AppButton, 'Join'));
    expect(find.text('Vanakkam, Ravi'), findsOneWidget);
    expect(find.text('My Tasks'), findsOneWidget);
  });

  testWidgets('an overdue task stays in the worker notifications', (tester) async {
    await boot(tester, database: withOverdueCarrot());
    await login(tester, 'Worker');
    await go(tester, Routes.workerNotifications);
    expect(find.textContaining('Overdue: Carrot'), findsOneWidget);
    expect(find.textContaining('Was due'), findsOneWidget);
  });

  for (final role in phones.keys) {
    testWidgets('$role sees overdue work on Home', (tester) async {
      await boot(tester, database: withOverdueCarrot());
      await login(tester, role);
      expect(find.text('Overdue'), findsOneWidget);
      expect(find.textContaining(RegExp('was due', caseSensitive: false)), findsOneWidget);
      if (role != 'Worker') {
        await go(tester, Routes.reminders);
        expect(find.text('Overdue'), findsOneWidget);
        expect(find.textContaining('Carrot 50 kg'), findsOneWidget);
      }
    });
  }

  testWidgets('owner saves a new order', (tester) async {
    await boot(tester);
    await login(tester, 'Owner');
    await press(tester, find.text('New order'));
    await press(tester, find.widgetWithText(AppChip, 'Anbu Mess'));
    await tester.enterText(find.byType(TextFormField).at(1), 'Beans');
    await tester.enterText(find.byType(TextFormField).last, '45');
    await settle(tester);
    expect(find.textContaining('1 vegetable has no worker yet'), findsOneWidget);
    await press(tester, find.widgetWithText(AppButton, 'Save order'));
    expect(find.text('Order saved for Anbu Mess'), findsOneWidget);
    await press(tester, find.text('Done'));
    expect(find.text('5/9'), findsOneWidget);
  });

  testWidgets('a worker can switch to Tamil, and English is the default', (tester) async {
    await boot(tester);
    await login(tester, 'Worker');
    expect(find.text('My Tasks'), findsOneWidget);
    await go(tester, Routes.profile);
    await press(tester, find.byType(AppSwitch));
    expect(find.text('வேலைகள்'), findsWidgets);
    expect(find.text('My Tasks'), findsNothing);
    for (final route in [Routes.home, Routes.myTasks, Routes.workerNotifications, Routes.myTask('2481-1')]) {
      await go(tester, route);
      expect(tester.takeException(), isNull, reason: route);
    }
  });

  testWidgets('worker marks a task completed', (tester) async {
    await boot(tester);
    await login(tester, 'Worker');
    expect(find.text('50%'), findsOneWidget);
    await press(tester, find.text('Mark completed'));
    await press(tester, find.text('Yes, it is done'));
    expect(find.text('All your tasks for today are completed.'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
  });

  testWidgets('owner adds a money entry and the balance changes', (tester) async {
    await boot(tester);
    await login(tester, 'Owner');
    await go(tester, Routes.finance);
    expect(find.text('₹70,650'), findsOneWidget);
    await press(tester, find.text('Sri Murugan Stores'));
    await press(tester, find.text('I got money'));
    await tester.enterText(find.byType(TextFormField).first, '5000');
    await settle(tester);
    expect(find.textContaining('has to give you ₹17,600'), findsOneWidget);
    await press(tester, find.text('Save entry'));
    expect(find.text('₹17,600'), findsWidgets);
  });

  testWidgets('reports create both Excel files', (tester) async {
    await boot(tester);
    await login(tester, 'Owner');
    await go(tester, Routes.reports);
    await press(tester, find.text('Day Excel'));
    await press(tester, find.text('Month Excel'));
    expect(shared, ['JVR-day-report-2026-12-08.xlsx', 'JVR-month-report-2026-12.xlsx']);
  });
}
