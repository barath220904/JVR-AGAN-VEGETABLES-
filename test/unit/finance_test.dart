import 'package:flutter_test/flutter_test.dart';
import 'package:jvr_mandi_app/core/data/mock/mock_database.dart';
import 'package:jvr_mandi_app/core/data/mock/mock_repositories.dart';
import 'package:jvr_mandi_app/features/finance/models/ledger_entry.dart';
import 'package:jvr_mandi_app/features/finance/providers/finance_provider.dart';
import 'package:jvr_mandi_app/features/finance/services/finance_calculator.dart';

void main() {
  const calc = FinanceCalculator();

  group('FinanceCalculator', () {
    test('validatePayment', () {
      expect(calc.validatePayment(1000, 0), isNotNull);
      expect(calc.validatePayment(1000, 1001), isNotNull);
      expect(calc.validatePayment(1000, 400), isNull);
      expect(calc.validatePayment(1000, 1000), isNull);
    });

    test('balanceAfter never goes below zero', () {
      expect(calc.balanceAfter(1000, 400), 600);
      expect(calc.balanceAfter(1000, 5000), 0);
    });

    test('net cash only counts money that moved', () {
      expect(calc.netCash(collected: 312000, supplierPaid: 106000, expenses: 28650), 177350);
    });
  });

  group('FinanceProvider with mock data', () {
    late FinanceProvider finance;

    setUp(() async {
      final db = MockDatabase(latency: Duration.zero);
      finance = FinanceProvider(MockFinanceRepository(db));
      await finance.load();
    });

    test('receivables and payables are separate totals', () {
      expect(finance.totalReceivable, greaterThan(0));
      expect(finance.totalPayable, greaterThan(0));
      expect(finance.totalPayable, isNot(finance.totalReceivable));
      expect(finance.customersOwing, greaterThan(0));
      expect(finance.suppliersToPay, greaterThan(0));
    });

    test('a partial customer payment lowers the balance, and the total', () async {
      final account = finance.customerAccounts.firstWhere((a) => a.balance >= 20000);
      final beforeTotal = finance.totalReceivable;
      final collectedBefore = finance.collectedToday;

      await finance.recordCustomerPayment(
        customerId: account.customer.id,
        amount: 10000,
        method: PayMethod.upi,
        date: DateTime.now(),
      );

      expect(finance.customerAccount(account.customer.id)!.balance, account.balance - 10000);
      expect(finance.totalReceivable, beforeTotal - 10000);
      expect(finance.customerLedger(account.customer.id).first.entry.isPayment, isTrue);
      expect(finance.collectedToday, isNot(collectedBefore - 1));
    });

    test('a supplier payment lowers payables but not receivables', () async {
      final supplier = finance.supplierAccounts.firstWhere((a) => a.balance >= 20000);
      final receivableBefore = finance.totalReceivable;
      final payableBefore = finance.totalPayable;

      await finance.paySupplier(
        supplierId: supplier.supplier.id,
        amount: 5000,
        method: PayMethod.cash,
        date: DateTime.now(),
      );

      expect(finance.supplierAccount(supplier.supplier.id)!.balance, supplier.balance - 5000);
      expect(finance.totalPayable, payableBefore - 5000);
      expect(finance.totalReceivable, receivableBefore);
    });

    test('a recorded payment is rejected when it exceeds the balance', () async {
      final account = finance.customerAccounts.firstWhere((a) => a.hasBalance);
      expect(
        () => finance.recordCustomerPayment(
          customerId: account.customer.id,
          amount: account.balance + 1,
          method: PayMethod.cash,
          date: DateTime.now(),
        ),
        throwsA(anything),
      );
    });
  });
}
