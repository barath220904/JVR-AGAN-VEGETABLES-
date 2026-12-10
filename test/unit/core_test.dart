import 'package:flutter_test/flutter_test.dart';
import 'package:jvr_mandi_app/core/router/routes.dart';
import 'package:jvr_mandi_app/core/utils/money.dart';
import 'package:jvr_mandi_app/core/utils/validators.dart';
import 'package:jvr_mandi_app/features/auth/models/app_user.dart';
import 'package:jvr_mandi_app/features/auth/services/access_policy.dart';

void main() {
  test('money uses Indian digit grouping', () {
    expect(Money.format(1000), '1,000');
    expect(Money.format(368400), '3,68,400');
    expect(Money.rupees(120000), '₹1,20,000');
    expect(Money.parse('₹ 1,20,000'), 120000);
  });

  test('validators', () {
    expect(Validators.phone('12345'), isNotNull);
    expect(Validators.phone('98765 43210'), isNull);
    expect(Validators.password('abc'), isNotNull);
  });

  group('AccessPolicy', () {
    test('owner opens money screens but not worker screens', () {
      expect(AccessPolicy.canOpen(UserRole.owner, Routes.finance), isTrue);
      expect(AccessPolicy.canOpen(UserRole.owner, Routes.myTasks), isFalse);
    });

    test('manager has orders and reports, never money or settings', () {
      for (final r in [Routes.orders, Routes.newOrder, Routes.order('1'), Routes.reports, Routes.reminders]) {
        expect(AccessPolicy.canOpen(UserRole.manager, r), isTrue, reason: r);
      }
      for (final r in [Routes.finance, Routes.store('s1'), Routes.addExpense, Routes.workers, Routes.business]) {
        expect(AccessPolicy.canOpen(UserRole.manager, r), isFalse, reason: r);
      }
      expect(AccessPolicy.canCancelOrders(UserRole.manager), isFalse);
    });

    test('worker sees only their own screens', () {
      expect(AccessPolicy.canOpen(UserRole.worker, Routes.myTask('2481-1')), isTrue);
      for (final r in [Routes.orders, Routes.reports, Routes.finance, Routes.more]) {
        expect(AccessPolicy.canOpen(UserRole.worker, r), isFalse, reason: r);
      }
    });
  });
}
