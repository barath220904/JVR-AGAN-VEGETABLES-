import 'package:flutter_test/flutter_test.dart';
import 'package:jvr_mandi_app/core/router/routes.dart';
import 'package:jvr_mandi_app/core/utils/money.dart';
import 'package:jvr_mandi_app/core/utils/validators.dart';
import 'package:jvr_mandi_app/features/auth/models/app_user.dart';
import 'package:jvr_mandi_app/features/auth/models/role_permissions.dart';
import 'package:jvr_mandi_app/features/auth/services/access_policy.dart';

void main() {
  group('Money', () {
    test('uses Indian digit grouping', () {
      expect(Money.format(0), '0');
      expect(Money.format(999), '999');
      expect(Money.format(1000), '1,000');
      expect(Money.format(368400), '3,68,400');
      expect(Money.format(12345678), '1,23,45,678');
      expect(Money.rupees(120000), '₹1,20,000');
    });

    test('parses typed amounts', () {
      expect(Money.parse('₹ 1,20,000'), 120000);
      expect(Money.parse(''), 0);
    });
  });

  group('Validators', () {
    test('phone', () {
      expect(Validators.phone(''), isNotNull);
      expect(Validators.phone('12345'), isNotNull);
      expect(Validators.phone('98765 43210'), isNull);
    });

    test('password', () {
      expect(Validators.password(''), isNotNull);
      expect(Validators.password('abc'), isNotNull);
      expect(Validators.password('mandi1234'), isNull);
    });

    test('amount respects the maximum', () {
      final v = Validators.amount(max: 1000);
      expect(v('0'), isNotNull);
      expect(v('1001'), isNotNull);
      expect(v('1000'), isNull);
      expect(v('250'), isNull);
    });
  });

  group('AccessPolicy', () {
    final perms = RolePermissions.defaults();

    test('owner can open everything except worker-only screens', () {
      expect(AccessPolicy.canOpen(UserRole.owner, perms, Routes.finance), isTrue);
      expect(AccessPolicy.canOpen(UserRole.owner, perms, Routes.users), isTrue);
      expect(AccessPolicy.canOpen(UserRole.owner, perms, Routes.myTasks), isFalse);
    });

    test('worker is limited to own tasks, notifications and profile', () {
      expect(AccessPolicy.canOpen(UserRole.worker, perms, Routes.myTasks), isTrue);
      expect(AccessPolicy.canOpen(UserRole.worker, perms, Routes.myTask('t1')), isTrue);
      expect(AccessPolicy.canOpen(UserRole.worker, perms, Routes.profile), isTrue);
      expect(AccessPolicy.canOpen(UserRole.worker, perms, Routes.finance), isFalse);
      expect(AccessPolicy.canOpen(UserRole.worker, perms, Routes.orders), isFalse);
    });

    test('manager cannot open finance hub, users or record payments', () {
      expect(AccessPolicy.canOpen(UserRole.manager, perms, Routes.finance), isFalse);
      expect(AccessPolicy.canOpen(UserRole.manager, perms, Routes.users), isFalse);
      expect(AccessPolicy.canOpen(UserRole.manager, perms, Routes.recordPayment('c1')), isFalse);
      expect(AccessPolicy.canRecordPayments(UserRole.manager), isFalse);
      expect(AccessPolicy.canRecordPayments(UserRole.owner), isTrue);
    });
  });
}
