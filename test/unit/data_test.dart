import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jvr_mandi_app/core/data/app_exception.dart';
import 'package:jvr_mandi_app/core/data/mock/mock_database.dart';
import 'package:jvr_mandi_app/core/data/mock/mock_repositories.dart';
import 'package:jvr_mandi_app/features/auth/data/auth_repository.dart';
import 'package:jvr_mandi_app/features/auth/models/app_user.dart';
import 'package:jvr_mandi_app/features/finance/providers/finance_provider.dart';
import 'package:jvr_mandi_app/features/orders/providers/orders_provider.dart';
import 'package:jvr_mandi_app/features/reports/services/report_export.dart';
import 'package:jvr_mandi_app/features/reports/services/report_service.dart';
import 'package:jvr_mandi_app/features/reports/services/xlsx_writer.dart';
import 'package:jvr_mandi_app/features/workers/providers/workforce_provider.dart';

void main() {
  late MockDatabase db;
  late OrdersProvider orders;
  late WorkforceProvider workforce;
  late FinanceProvider finance;

  setUp(() async {
    db = MockDatabase(latency: Duration.zero);
    orders = OrdersProvider(MockOrderRepository(db));
    workforce = WorkforceProvider(MockWorkforceRepository(db));
    finance = FinanceProvider(MockFinanceRepository(db));
    await Future.wait([orders.load(), workforce.load(), finance.load()]);
  });

  test('today matches the design: 4 orders, 5 of 8 tasks done', () {
    expect(orders.today.length, 4);
    expect(orders.todayTasks.length, 8);
    expect(orders.todayTasks.where((t) => t.item.packed).length, 5);
    expect(percent(5, 8), 63);
  });

  test('month totals match the design', () {
    final month = ReportService.month(workforce.onDuty, orders.workerTotals, orders.todayTasks);
    final selvi = month.firstWhere((s) => s.worker.name == 'Selvi');
    expect([selvi.done, selvi.given, selvi.pct, selvi.kg], [41, 45, 91, 1980]);
    final days = ReportService.days(orders.dayTotals, orders.today);
    expect(days.length, 8);
    expect(days.fold(0, (s, d) => s + d.orders), 74);
    expect(days.last.kg, 300);
  });

  test('store balances follow I gave and I got', () {
    expect(finance.willGet, 70650);
    expect(finance.willGive, 6500);
    expect(finance.balanceOf('s1'), 22600);
    expect(finance.statement('s1').map((e) => e.balance), [22600, 28600, 10000, 30000]);
  });

  test('sign in takes the role from the account: password for the owner, PIN for the rest', () async {
    final auth = MockAuthRepository(db);
    expect(await auth.checkPhone('9876543210'), PhoneStatus.ownerLogin);
    expect(await auth.checkPhone('98402 33445'), PhoneStatus.member);
    expect(await auth.checkPhone('90000 00000'), PhoneStatus.unknown);
    expect((await auth.login(phone: '9876543210', password: 'mandi1234')).role, UserRole.owner);
    expect((await auth.login(phone: '98402 33445', password: '1234')).role, UserRole.manager);
    expect((await auth.login(phone: '99444 55210', password: '1234')).role, UserRole.worker);
    expect(() => auth.login(phone: '9876543210', password: 'wrong'), throwsA(isA<AuthException>()));
    expect(() => auth.login(phone: '99444 55210', password: '9999'), throwsA(isA<AuthException>()));
    expect(() => auth.login(phone: '90000 00000', password: '1234'), throwsA(isA<AuthException>()));
  });

  test('a new number joins as a worker with a PIN and cannot join twice', () async {
    final auth = MockAuthRepository(db);
    final user = await auth.join(name: 'Ravi', phone: '9944412345', pin: '4321');
    expect(user.role, UserRole.worker);
    expect((await auth.login(phone: '99444 12345', password: '4321')).name, 'Ravi');
    expect(() => auth.login(phone: '99444 12345', password: '1111'), throwsA(isA<AuthException>()));
    expect(() => auth.join(name: 'Ravi', phone: '99444 12345', pin: '4321'), throwsA(isA<AuthException>()));
    expect(() => auth.join(name: 'Fake', phone: '9876543210', pin: '4321'), throwsA(isA<AuthException>()));
  });

  test('a cleared PIN is chosen again at the next sign-in', () async {
    final auth = MockAuthRepository(db);
    final workforce = MockWorkforceRepository(db);
    await workforce.resetPin('w2');
    expect(await auth.checkPhone('99444 55210'), PhoneStatus.setPin);
    expect(() => auth.login(phone: '99444 55210', password: '1234'), throwsA(isA<AuthException>()));
    await auth.setPin(phone: '99444 55210', pin: '8080');
    expect(await auth.checkPhone('99444 55210'), PhoneStatus.member);
    expect((await auth.login(phone: '99444 55210', password: '8080')).role, UserRole.worker);
    expect(() => auth.setPin(phone: '99444 55210', pin: '1111'), throwsA(isA<AuthException>()));
  });

  test('a worker with unpacked items cannot be removed', () async {
    await expectLater(workforce.remove('w4'), throwsA(isA<AppException>()));
    await workforce.remove('w6');
    expect(workforce.byId('w6'), isNull);
  });

  test('Excel files are written', () {
    final day = ReportExport.day(workforce.onDuty, orders.todayTasks, workforce.nameOf);
    expect(day.name, 'JVR-day-report-2026-12-08.xlsx');
    expect(day.sheets.first.rows.length, 9);
    final month = ReportExport.month(
      ReportService.month(workforce.onDuty, orders.workerTotals, orders.todayTasks),
      ReportService.days(orders.dayTotals, orders.today),
    );
    expect(month.name, 'JVR-month-report-2026-12.xlsx');
    Directory('build').createSync();
    File('build/test-day.xlsx').writeAsBytesSync(XlsxWriter.build(day.sheets));
    File('build/test-month.xlsx').writeAsBytesSync(XlsxWriter.build(month.sheets));
  });
}
