import 'package:flutter_test/flutter_test.dart';
import 'package:moneva/core/money/currency.dart';
import 'package:moneva/core/money/money.dart';
import 'package:moneva/core/utils/date_periods.dart';
import 'package:moneva/domain/entities/entities.dart';
import 'package:moneva/domain/services/available_money_calculator.dart';
import 'package:moneva/domain/services/budget_recovery_engine.dart';
import 'package:moneva/domain/services/income_distribution_engine.dart';
import 'package:moneva/domain/services/obligation_status_engine.dart';

void main() {
  group('Money', () {
    test('formats CRC amounts with dot thousands separator and no unneeded decimals', () {
      expect(Money.fromMajor(250000).format(), '₡250.000');
      expect(const Money(25000050).format(), '₡250.000,50');
      expect(Money.fromMajor(-15000).format(), '-₡15.000');
      expect(Money.fromMajor(15000).format(showSign: true), '+₡15.000');
    });

    test('parses common Costa Rica and international inputs safely', () {
      expect(Money.tryParse('250000'), Money.fromMajor(250000));
      expect(Money.tryParse('250.000'), Money.fromMajor(250000));
      expect(Money.tryParse('₡250.000,50'), const Money(25000050));
      expect(Money.tryParse('1,250.75', CurrencyCode.usd), const Money(125075, CurrencyCode.usd));
      expect(Money.tryParse(''), isNull);
    });

    test('splits equally preserving exact sum without rounding loss', () {
      final parts = const Money(1000).splitEqually(3);
      expect(parts.map((p) => p.minorUnits).toList(), [334, 333, 333]);
      final total = parts.fold<Money>(const Money.zero(), (sum, p) => sum + p);
      expect(total, const Money(1000));
    });
  });

  group('DatePeriods', () {
    test('handles leap year February and 31-day months for second quincena', () {
      final febLeap = DatePeriods.biweeklyFor(DateTime(2024, 2, 20));
      expect(febLeap.start, DateTime(2024, 2, 16));
      expect(febLeap.end, DateTime(2024, 2, 29));
      expect(febLeap.totalDays, 14);

      final febNormal = DatePeriods.biweeklyFor(DateTime(2025, 2, 18));
      expect(febNormal.end, DateTime(2025, 2, 28));

      final janFirst = DatePeriods.biweeklyFor(DateTime(2026, 1, 10));
      expect(janFirst.start, DateTime(2026, 1, 1));
      expect(janFirst.end, DateTime(2026, 1, 15));
    });

    test('computes nextPayDate clamping day 30 in February', () {
      final next = DatePeriods.nextPayDate(
        from: DateTime(2025, 2, 15),
        payDays: const [15, 30],
      );
      expect(next, DateTime(2025, 2, 28));
    });
  });

  group('AvailableMoneyCalculator', () {
    test('matches Master Report Section 5.5 example exactly', () {
      final breakdown = AvailableMoneyCalculator.calculate(
        accounts: const [
          Account(
            id: 'acc_1',
            userId: 'u1',
            name: 'Cuenta principal',
            type: AccountType.bank,
            balanceMinor: 30000000, // ₡300.000
          ),
        ],
        obligations: [
          Obligation(
            id: 'ob_1',
            userId: 'u1',
            name: 'Alquiler',
            estimatedAmountMinor: 12000000, // ₡120.000
            frequency: RecurrenceFrequency.monthly,
            dueDate: DateTime(2026, 12, 30),
            categoryId: 'cat_housing',
          ),
        ],
        payments: const [],
        expenses: const [],
        savingsGoals: const [
          SavingsGoal(
            id: 'g_1',
            userId: 'u1',
            name: 'Viaje',
            targetMinor: 20000000,
            currentMinor: 5000000, // ₡50.000
          ),
        ],
      );

      expect(breakdown.totalAccountsBalance, Money.fromMajor(300000));
      expect(breakdown.reservedObligations, Money.fromMajor(120000));
      expect(breakdown.savingsGoalsTotal, Money.fromMajor(50000));
      expect(breakdown.availableToSpend, Money.fromMajor(130000));
      expect(breakdown.hasDeficit, isFalse);
    });

    test('never double-counts an obligation already paid via Payment or linked Expense', () {
      final breakdown = AvailableMoneyCalculator.calculate(
        accounts: const [
          Account(
            id: 'acc_1',
            userId: 'u1',
            name: 'Banco',
            type: AccountType.bank,
            balanceMinor: 20000000, // ₡200.000 (ya reducido tras pagar luz)
          ),
        ],
        obligations: [
          Obligation(
            id: 'ob_paid_by_payment',
            userId: 'u1',
            name: 'Electricidad',
            estimatedAmountMinor: 2500000,
            frequency: RecurrenceFrequency.monthly,
            dueDate: DateTime(2026, 12, 20),
            categoryId: 'cat_services',
            status: ObligationStatus.pending, // aunque el estado no haya cambiado aún
          ),
          Obligation(
            id: 'ob_paid_by_expense',
            userId: 'u1',
            name: 'Internet',
            estimatedAmountMinor: 3000000,
            frequency: RecurrenceFrequency.monthly,
            dueDate: DateTime(2026, 12, 22),
            categoryId: 'cat_services',
            status: ObligationStatus.pending,
          ),
          Obligation(
            id: 'ob_still_unpaid',
            userId: 'u1',
            name: 'Agua',
            estimatedAmountMinor: 1000000,
            frequency: RecurrenceFrequency.monthly,
            dueDate: DateTime(2026, 12, 28),
            categoryId: 'cat_services',
          ),
        ],
        payments: [
          Payment(
            id: 'pay_1',
            userId: 'u1',
            obligationId: 'ob_paid_by_payment',
            amountMinor: 2500000,
            paidAt: DateTime(2026, 12, 19),
            method: 'SINPE',
            linkedExpenseId: 'exp_1',
          ),
        ],
        expenses: [
          Expense(
            id: 'exp_2',
            userId: 'u1',
            title: 'Pago Internet',
            amountMinor: 3000000,
            date: DateTime(2026, 12, 21),
            categoryId: 'cat_services',
            linkedObligationId: 'ob_paid_by_expense',
          ),
        ],
        savingsGoals: const [],
      );

      expect(breakdown.reservedObligations, Money.fromMajor(10000));
      expect(breakdown.availableToSpend, Money.fromMajor(190000));
      expect(breakdown.unpaidObligationIds, ['ob_still_unpaid']);
    });
  });

  group('IncomeDistributionEngine', () {
    test('matches Master Report Section 5.2 distribution example', () {
      final plan = IncomeDistributionEngine.distribute(
        incomeAmount: Money.fromMajor(250000),
        incomeDate: DateTime(2026, 12, 15),
        nextIncomeDate: DateTime(2026, 12, 30),
        obligations: [
          Obligation(
            id: 'ob_1',
            userId: 'u1',
            name: 'Alquiler y recibos',
            estimatedAmountMinor: 9000000,
            frequency: RecurrenceFrequency.monthly,
            dueDate: DateTime(2026, 12, 20),
            categoryId: 'cat_housing',
          ),
          Obligation(
            id: 'ob_future',
            userId: 'u1',
            name: 'Seguro próximo mes',
            estimatedAmountMinor: 5000000,
            frequency: RecurrenceFrequency.monthly,
            dueDate: DateTime(2027, 1, 5), // después del próximo ingreso
            categoryId: 'cat_services',
          ),
        ],
        payments: const [],
        expenses: const [],
        variableBudgets: {
          'Alimentación': Money.fromMajor(40000),
          'Transporte': Money.fromMajor(20000),
        },
        scheduledSavings: Money.fromMajor(25000),
      );

      expect(plan.obligationsToCover, Money.fromMajor(90000));
      expect(plan.variableBudgetsTotal, Money.fromMajor(60000));
      expect(plan.scheduledSavingsTotal, Money.fromMajor(25000));
      expect(plan.remainingForPersonal, Money.fromMajor(75000));
      expect(plan.isSufficient, isTrue);
      expect(plan.warnings, isEmpty);
    });

    test('warns clearly when income is insufficient', () {
      final plan = IncomeDistributionEngine.distribute(
        incomeAmount: Money.fromMajor(100000),
        incomeDate: DateTime(2026, 12, 15),
        nextIncomeDate: DateTime(2026, 12, 30),
        obligations: [
          Obligation(
            id: 'ob_1',
            userId: 'u1',
            name: 'Alquiler',
            estimatedAmountMinor: 12000000,
            frequency: RecurrenceFrequency.monthly,
            dueDate: DateTime(2026, 12, 20),
            categoryId: 'cat_housing',
          ),
        ],
        payments: const [],
        expenses: const [],
        variableBudgets: {'Alimentación': Money.fromMajor(20000)},
        scheduledSavings: Money.fromMajor(10000),
      );

      expect(plan.isSufficient, isFalse);
      expect(plan.deficit, Money.fromMajor(50000));
      expect(plan.warnings.length, 2);
    });
  });

  group('ObligationStatusEngine', () {
    test('computes overdue, upcoming, pending, scheduled, and paid accurately', () {
      final today = DateTime(2026, 12, 15);
      Obligation ob(String id, DateTime due, {ObligationStatus status = ObligationStatus.pending}) =>
          Obligation(
            id: id,
            userId: 'u1',
            name: id,
            estimatedAmountMinor: 1000000,
            frequency: RecurrenceFrequency.monthly,
            dueDate: due,
            categoryId: 'cat_services',
            status: status,
            reminderDaysBefore: 3,
          );

      expect(ObligationStatusEngine.computeStatus(obligation: ob('a', DateTime(2026, 12, 14)), today: today),
          ObligationStatus.overdue);
      expect(ObligationStatusEngine.computeStatus(obligation: ob('b', DateTime(2026, 12, 18)), today: today),
          ObligationStatus.upcoming);
      expect(ObligationStatusEngine.computeStatus(obligation: ob('c', DateTime(2026, 12, 25)), today: today),
          ObligationStatus.pending);
      expect(ObligationStatusEngine.computeStatus(obligation: ob('d', DateTime(2027, 1, 10)), today: today),
          ObligationStatus.scheduled);
      expect(
          ObligationStatusEngine.computeStatus(
            obligation: ob('e', DateTime(2026, 12, 10)),
            today: today,
            hasLinkedPayment: true,
          ),
          ObligationStatus.paid);
    });
  });

  group('BudgetRecoveryEngine', () {
    test('splits ₡15.000 recovery across 3 consecutive months', () {
      final plan = BudgetRecoveryEngine.proposePlan(
        amountToRecover: Money.fromMajor(15000),
        startMonth: DateTime(2027, 1, 1),
        months: 3,
      );
      expect(plan.length, 3);
      expect(plan[0].periodLabel, 'Enero 2027');
      expect(plan[0].adjustmentAmount, Money.fromMajor(5000));
      expect(plan[1].periodLabel, 'Febrero 2027');
      expect(plan[2].periodLabel, 'Marzo 2027');
    });
  });
}
