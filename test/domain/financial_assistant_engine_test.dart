import 'package:flutter_test/flutter_test.dart';
import 'package:moneva/core/money/money.dart';
import 'package:moneva/data/repositories/finance_repository.dart';
import 'package:moneva/domain/entities/entities.dart';
import 'package:moneva/domain/services/available_money_calculator.dart';
import 'package:moneva/domain/services/financial_assistant_engine.dart';

void main() {
  final today = DateTime(2026, 12, 20);
  final snapshot = FinanceSnapshot.initial('u1').copyWith(
    accounts: const [
      Account(
        id: 'acc_1',
        userId: 'u1',
        name: 'Principal',
        type: AccountType.bank,
        balanceMinor: 20000000, // ₡200.000
      ),
    ],
    expenses: [
      Expense(
        id: 'e1',
        userId: 'u1',
        title: 'Super',
        amountMinor: 4000000, // ₡40.000
        date: DateTime(2026, 12, 10),
        categoryId: 'cat_food',
      ),
    ],
    obligations: [
      Obligation(
        id: 'ob1',
        userId: 'u1',
        name: 'Internet',
        estimatedAmountMinor: 3000000, // ₡30.000
        frequency: RecurrenceFrequency.monthly,
        dueDate: DateTime(2026, 12, 25),
        categoryId: 'cat_services',
      ),
    ],
    savingsGoals: const [
      SavingsGoal(
        id: 'g1',
        userId: 'u1',
        name: 'Viaje',
        targetMinor: 10000000,
        currentMinor: 2000000, // ₡20.000
      ),
    ],
  );

  final available = AvailableMoneyCalculator.calculate(
    accounts: snapshot.accounts,
    obligations: snapshot.obligations,
    payments: snapshot.payments,
    expenses: snapshot.expenses,
    savingsGoals: snapshot.savingsGoals,
  );

  test('answers available money, pending payments, monthly spend, top category, and purchase check', () {
    final availAns = FinancialAssistantEngine.answer(
      question: '¿Cuánto dinero tengo disponible?',
      snapshot: snapshot,
      available: available,
      today: today,
    );
    expect(availAns, contains('₡150.000'));

    final spendAns = FinancialAssistantEngine.answer(
      question: '¿Cuánto gasté este mes?',
      snapshot: snapshot,
      available: available,
      today: today,
    );
    expect(spendAns, contains('₡40.000'));
    expect(spendAns, contains('Diciembre 2026'));

    final obAns = FinancialAssistantEngine.answer(
      question: '¿Qué pagos tengo pendientes?',
      snapshot: snapshot,
      available: available,
      today: today,
    );
    expect(obAns, contains('Internet'));
    expect(obAns, contains('₡30.000'));

    final topCatAns = FinancialAssistantEngine.answer(
      question: '¿En qué estoy gastando más?',
      snapshot: snapshot,
      available: available,
      today: today,
    );
    expect(topCatAns, contains('Alimentación'));

    final buyAns = FinancialAssistantEngine.answer(
      question: '¿Puedo comprar algo de ₡35.000?',
      snapshot: snapshot,
      available: available,
      today: today,
    );
    expect(buyAns, contains('Puedes realizarla'));
    expect(buyAns, contains(Money.fromMajor(115000).format()));
  });
}
