import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moneva/core/money/money.dart';
import 'package:moneva/data/repositories/finance_repository.dart';
import 'package:moneva/data/services/receipt_scanner_service.dart';
import 'package:moneva/domain/entities/entities.dart';
import 'package:moneva/domain/services/csv_export_service.dart';
import 'package:moneva/features/shared/finance_controller.dart';

class _MemRepo implements FinanceRepository {
  FinanceSnapshot? _s;
  @override
  Future<FinanceSnapshot> load(String userId) async => _s ?? FinanceSnapshot.initial(userId);
  @override
  Future<void> save(FinanceSnapshot snapshot) async => _s = snapshot;
  @override
  Future<void> clear(String userId) async => _s = null;
}

void main() {
  test('CsvExportService neutralizes formula injection in text fields but keeps Monto intact', () {
    final snap = FinanceSnapshot.initial('u1').copyWith(
      expenses: [
        Expense(
          id: 'e1',
          userId: 'u1',
          title: '=HYPERLINK("https://evil.example","Click")',
          amountMinor: 1500000,
          date: DateTime(2026, 12, 20),
          categoryId: 'cat_food',
          description: '+cmd|calc!A0',
        ),
      ],
      incomes: [
        Income(
          id: 'i1',
          userId: 'u1',
          sourceName: '@SUM(1+1)',
          expectedAmountMinor: 1000000,
          frequency: RecurrenceFrequency.monthly,
          dueDate: DateTime(2026, 12, 20),
        ),
      ],
    );

    final csv = CsvExportService.exportAllMovements(snap);
    expect(csv, contains("\"'=HYPERLINK"));
    expect(csv, contains("'+cmd|calc!A0"));
    expect(csv, contains("'@SUM(1+1)"));
    expect(csv, contains('-₡15.000'));
  });

  test('Money.tryParse rejects overflow, oversized strings, and malformed signs', () {
    expect(Money.tryParse('9' * 40), isNull);
    expect(Money.tryParse('9999999999999999'), isNull);
    expect(Money.tryParse('--100'), isNull);
    expect(Money.tryParse('10-0'), isNull);
  });

  test('ReceiptTextParser rejects invalid calendar dates and bounds input length', () {
    final invalid = ReceiptTextParser.parse('TIENDA\nFecha: 31/02/2026\nTOTAL ₡5.000');
    expect(invalid.date, isNull);
    expect(invalid.total, Money.fromMajor(5000));

    final huge = 'A' * 60000;
    final parsed = ReceiptTextParser.parse(huge);
    expect(parsed.rawText.length, 50000);
  });

  test('FinanceController rejects negative or zero expenses, incomes, and obligations', () async {
    final container = ProviderContainer(
      overrides: [financeRepositoryProvider.overrideWithValue(_MemRepo())],
    );
    addTearDown(container.dispose);
    await container.read(financeControllerProvider.future);
    final notifier = container.read(financeControllerProvider.notifier);

    await notifier.addExpense(
      title: 'Hack',
      amountMinor: -500000,
      categoryId: 'cat_other',
      expenseType: ExpenseType.unplanned,
      date: DateTime.now(),
    );
    await notifier.addIncome(
      sourceName: 'Hack',
      amountMinor: 0,
      frequency: RecurrenceFrequency.monthly,
      dueDate: DateTime.now(),
      markReceived: true,
    );
    await notifier.addObligation(
      name: '   ',
      amountMinor: 500000,
      frequency: RecurrenceFrequency.monthly,
      dueDate: DateTime.now(),
      categoryId: 'cat_services',
    );

    final snap = container.read(financeControllerProvider).value!;
    expect(snap.expenses, isEmpty);
    expect(snap.incomes, isEmpty);
    expect(snap.obligations, isEmpty);
    expect(snap.accounts.first.balanceMinor, 0);
  });
}
