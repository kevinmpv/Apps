import 'package:flutter_test/flutter_test.dart';
import 'package:moneva/core/money/money.dart';
import 'package:moneva/core/utils/date_periods.dart';
import 'package:moneva/domain/entities/entities.dart';
import 'package:moneva/domain/services/financial_insights_engine.dart';

void main() {
  test('comparePeriods and generateInsights produce accurate period-labeled messages', () {
    final current = DatePeriods.monthFor(DateTime(2026, 12, 1));
    final previous = DatePeriods.monthFor(DateTime(2026, 11, 1));
    final categories = FinanceCategory.defaultExpenseCategories('u1');

    final expenses = [
      Expense(
        id: 'e1',
        userId: 'u1',
        title: 'Super',
        amountMinor: 6000000, // ₡60.000
        date: DateTime(2026, 12, 5),
        categoryId: 'cat_food',
      ),
      Expense(
        id: 'e2',
        userId: 'u1',
        title: 'Reparación',
        amountMinor: 2000000, // ₡20.000 (25%)
        date: DateTime(2026, 12, 10),
        categoryId: 'cat_other',
        expenseType: ExpenseType.extraordinary,
      ),
      Expense(
        id: 'e_prev',
        userId: 'u1',
        title: 'Super nov',
        amountMinor: 10000000, // ₡100.000
        date: DateTime(2026, 11, 8),
        categoryId: 'cat_food',
      ),
    ];

    final incomes = [
      Income(
        id: 'i1',
        userId: 'u1',
        sourceName: 'Salario',
        expectedAmountMinor: 25000000,
        actualAmountMinor: 25000000,
        frequency: RecurrenceFrequency.monthly,
        dueDate: DateTime(2026, 12, 1),
        receivedAt: DateTime(2026, 12, 1),
        status: IncomeStatus.received,
      ),
    ];

    final savingsTx = [
      SavingsTransaction(
        id: 'st1',
        userId: 'u1',
        goalId: 'g1',
        type: SavingsTransactionType.deposit,
        amountMinor: 5000000, // 20%
        date: DateTime(2026, 12, 2),
      ),
    ];

    final comparison = FinancialInsightsEngine.comparePeriods(
      currentPeriod: current,
      previousPeriod: previous,
      incomes: incomes,
      expenses: expenses,
      savingsTransactions: savingsTx,
    );

    expect(comparison.currentExpenses, Money.fromMajor(80000));
    expect(comparison.previousExpenses, Money.fromMajor(100000));
    expect(comparison.expenseDelta, Money.fromMajor(-20000));
    expect(comparison.extraordinarySharePercent, 25);
    expect(comparison.savingsRatePercent, 20);

    final insights = FinancialInsightsEngine.generateInsights(
      comparison: comparison,
      expenses: expenses,
      categories: categories,
    );

    expect(insights.any((i) => i.message.contains('₡20.000 menos')), isTrue);
    expect(insights.any((i) => i.message.contains('Alimentación')), isTrue);
    expect(insights.any((i) => i.message.contains('25%')), isTrue);
    expect(insights.any((i) => i.message.contains('20%')), isTrue);
  });

  test('recommendedMonthlySaving divides remaining target across months left', () {
    final rec = FinancialInsightsEngine.recommendedMonthlySaving(
      goal: SavingsGoal(
        id: 'g1',
        userId: 'u1',
        name: 'Viaje',
        targetMinor: 12000000, // ₡120.000
        currentMinor: 0,
        targetDate: DateTime(2027, 6, 1),
      ),
      today: DateTime(2026, 12, 1),
    );
    expect(rec, Money.fromMajor(20000));
  });
}
