import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moneva/core/money/currency.dart';
import 'package:moneva/core/money/money.dart';
import 'package:moneva/data/repositories/finance_repository.dart';
import 'package:moneva/domain/entities/entities.dart';
import 'package:moneva/features/shared/finance_controller.dart';

class _InMemoryRepo implements FinanceRepository {
  FinanceSnapshot? _store;

  @override
  Future<FinanceSnapshot> load(String userId) async =>
      _store ?? FinanceSnapshot.initial(userId);

  @override
  Future<void> save(FinanceSnapshot snapshot) async {
    _store = snapshot;
  }

  @override
  Future<void> clear(String userId) async {
    _store = null;
  }
}

void main() {
  Future<ProviderContainer> createContainer() async {
    final container = ProviderContainer(
      overrides: [
        financeRepositoryProvider.overrideWithValue(_InMemoryRepo()),
      ],
    );
    await container.read(financeControllerProvider.future);
    return container;
  }

  test('paying obligation and deleting linked expense restores balance and reopens obligation',
      () async {
    final container = await createContainer();
    addTearDown(container.dispose);

    final notifier = container.read(financeControllerProvider.notifier);
    await notifier.completeOnboarding(
      displayName: 'Kevin',
      currency: CurrencyCode.crc,
      initialBalanceMinor: 10000000, // ₡100.000
    );
    await notifier.addObligation(
      name: 'Internet',
      amountMinor: 2500000, // ₡25.000
      frequency: RecurrenceFrequency.monthly,
      dueDate: DateTime.now().add(const Duration(days: 5)),
      categoryId: 'cat_services',
    );

    final obId = container.read(financeControllerProvider).value!.obligations.first.id;
    await notifier.payObligation(
      obligationId: obId,
      amountMinor: 2500000,
      method: 'SINPE Móvil',
    );

    var snap = container.read(financeControllerProvider).value!;
    expect(snap.accounts.first.balanceMinor, 7500000);
    expect(snap.obligations.first.status, ObligationStatus.paid);
    expect(snap.expenses.length, 1);
    expect(snap.payments.length, 1);

    // Deleting the linked expense restores balance and reopens obligation
    await notifier.deleteExpense(snap.expenses.first.id);
    snap = container.read(financeControllerProvider).value!;
    expect(snap.accounts.first.balanceMinor, 10000000);
    expect(snap.obligations.first.status, isNot(ObligationStatus.paid));
    expect(snap.payments, isEmpty);
  });

  test('markIncomeReceived updates balance only once', () async {
    final container = await createContainer();
    addTearDown(container.dispose);

    final notifier = container.read(financeControllerProvider.notifier);
    await notifier.addIncome(
      sourceName: 'Salario',
      amountMinor: 25000000,
      frequency: RecurrenceFrequency.biweekly,
      dueDate: DateTime.now(),
      markReceived: false,
    );

    var snap = container.read(financeControllerProvider).value!;
    expect(snap.accounts.first.balanceMinor, 0);
    final incId = snap.incomes.first.id;

    await notifier.markIncomeReceived(incId);
    await notifier.markIncomeReceived(incId); // idempotent guard
    snap = container.read(financeControllerProvider).value!;
    expect(snap.accounts.first.balanceMinor, 25000000);
    expect(snap.incomes.first.status, IncomeStatus.received);
  });

  test('custom category cannot be deleted while referenced by an expense', () async {
    final container = await createContainer();
    addTearDown(container.dispose);

    final notifier = container.read(financeControllerProvider.notifier);
    await notifier.addCustomCategory(name: 'Mascotas');
    final catId = container
        .read(financeControllerProvider)
        .value!
        .categories
        .firstWhere((c) => c.name == 'Mascotas')
        .id;

    await notifier.addExpense(
      title: 'Comida perro',
      amountMinor: 1500000,
      categoryId: catId,
      expenseType: ExpenseType.planned,
      date: DateTime.now(),
    );

    expect(await notifier.deleteCustomCategory(catId), isFalse);
    final expId = container.read(financeControllerProvider).value!.expenses.first.id;
    await notifier.deleteExpense(expId);
    expect(await notifier.deleteCustomCategory(catId), isTrue);
  });

  test('accounts excluded from available money do not affect availableToSpend', () async {
    final container = await createContainer();
    addTearDown(container.dispose);

    final notifier = container.read(financeControllerProvider.notifier);
    await notifier.addAccount(
      name: 'Cuenta ahorro bloqueada',
      type: AccountType.bank,
      balanceMinor: 50000000,
      includeInAvailable: false,
    );

    final breakdown = container.read(availableMoneyProvider)!;
    expect(breakdown.availableToSpend, const Money.zero());
  });
}
