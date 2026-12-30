import 'package:equatable/equatable.dart';

import '../../core/money/currency.dart';
import '../../core/money/money.dart';
import '../../core/utils/date_periods.dart';
import '../entities/entities.dart';

enum InsightTone { positive, neutral, warning }

final class FinancialInsightItem extends Equatable {
  const FinancialInsightItem({
    required this.message,
    required this.periodLabel,
    required this.tone,
  });

  final String message;
  final String periodLabel;
  final InsightTone tone;

  @override
  List<Object?> get props => [message, periodLabel, tone];
}

final class PeriodComparison extends Equatable {
  const PeriodComparison({
    required this.currentPeriod,
    required this.previousPeriod,
    required this.currentIncome,
    required this.previousIncome,
    required this.currentExpenses,
    required this.previousExpenses,
    required this.expenseDelta,
    required this.incomeDelta,
    required this.savingsRatePercent,
    required this.extraordinarySharePercent,
  });

  final DatePeriod currentPeriod;
  final DatePeriod previousPeriod;
  final Money currentIncome;
  final Money previousIncome;
  final Money currentExpenses;
  final Money previousExpenses;
  final Money expenseDelta;
  final Money incomeDelta;
  final int savingsRatePercent;
  final int extraordinarySharePercent;

  Money get currentBalance => currentIncome - currentExpenses;

  @override
  List<Object?> get props => [
        currentPeriod,
        previousPeriod,
        currentIncome,
        previousIncome,
        currentExpenses,
        previousExpenses,
        expenseDelta,
        incomeDelta,
        savingsRatePercent,
        extraordinarySharePercent,
      ];
}

/// Generates grounded, period-labeled Spanish observations from real user records.
abstract final class FinancialInsightsEngine {
  static PeriodComparison comparePeriods({
    required DatePeriod currentPeriod,
    required DatePeriod previousPeriod,
    required List<Income> incomes,
    required List<Expense> expenses,
    required List<SavingsTransaction> savingsTransactions,
    CurrencyCode currency = CurrencyCode.crc,
  }) {
    int sumIncome(DatePeriod p) => incomes
        .where((i) => i.status == IncomeStatus.received && p.contains(i.receivedAt ?? i.dueDate))
        .fold<int>(0, (s, i) => s + i.effectiveAmountMinor);

    int sumExpenses(DatePeriod p) => expenses
        .where((e) => p.contains(e.date))
        .fold<int>(0, (s, e) => s + e.amountMinor);

    final curInc = sumIncome(currentPeriod);
    final prevInc = sumIncome(previousPeriod);
    final curExp = sumExpenses(currentPeriod);
    final prevExp = sumExpenses(previousPeriod);

    final extraExp = expenses
        .where((e) =>
            currentPeriod.contains(e.date) && e.expenseType == ExpenseType.extraordinary)
        .fold<int>(0, (s, e) => s + e.amountMinor);

    final netSaved = savingsTransactions
        .where((t) => currentPeriod.contains(t.date))
        .fold<int>(
          0,
          (s, t) =>
              t.type == SavingsTransactionType.deposit ? s + t.amountMinor : s - t.amountMinor,
        );

    final savingsRate = curInc <= 0 ? 0 : ((netSaved.clamp(0, curInc) * 100) ~/ curInc);
    final extraShare = curExp <= 0 ? 0 : ((extraExp * 100) ~/ curExp);

    return PeriodComparison(
      currentPeriod: currentPeriod,
      previousPeriod: previousPeriod,
      currentIncome: Money(curInc, currency),
      previousIncome: Money(prevInc, currency),
      currentExpenses: Money(curExp, currency),
      previousExpenses: Money(prevExp, currency),
      expenseDelta: Money(curExp - prevExp, currency),
      incomeDelta: Money(curInc - prevInc, currency),
      savingsRatePercent: savingsRate,
      extraordinarySharePercent: extraShare,
    );
  }

  static List<FinancialInsightItem> generateInsights({
    required PeriodComparison comparison,
    required List<Expense> expenses,
    required List<FinanceCategory> categories,
  }) {
    final insights = <FinancialInsightItem>[];
    final label = comparison.currentPeriod.label;

    if (comparison.previousExpenses.isPositive && comparison.currentExpenses.minorUnits >= 0) {
      final delta = comparison.expenseDelta;
      if (delta.isNegative) {
        insights.add(
          FinancialInsightItem(
            message:
                'En $label gastaste ${delta.abs().format()} menos que en ${comparison.previousPeriod.label}.',
            periodLabel: label,
            tone: InsightTone.positive,
          ),
        );
      } else if (delta.isPositive) {
        insights.add(
          FinancialInsightItem(
            message:
                'En $label gastaste ${delta.format()} más que en ${comparison.previousPeriod.label}.',
            periodLabel: label,
            tone: InsightTone.warning,
          ),
        );
      }
    }

    final currentExpenses =
        expenses.where((e) => comparison.currentPeriod.contains(e.date)).toList();
    if (currentExpenses.isNotEmpty) {
      final byCategory = <String, int>{};
      for (final e in currentExpenses) {
        byCategory[e.categoryId] = (byCategory[e.categoryId] ?? 0) + e.amountMinor;
      }
      final topEntry = byCategory.entries.reduce((a, b) => a.value >= b.value ? a : b);
      final catName =
          categories.where((c) => c.id == topEntry.key).firstOrNull?.name ?? 'Otros';
      insights.add(
        FinancialInsightItem(
          message: 'Tu categoría con mayor gasto en $label es $catName.',
          periodLabel: label,
          tone: InsightTone.neutral,
        ),
      );
    }

    if (comparison.extraordinarySharePercent > 0) {
      insights.add(
        FinancialInsightItem(
          message:
              'Los gastos extraordinarios representan el ${comparison.extraordinarySharePercent}% de tus gastos de $label.',
          periodLabel: label,
          tone: comparison.extraordinarySharePercent >= 20
              ? InsightTone.warning
              : InsightTone.neutral,
        ),
      );
    }

    if (comparison.savingsRatePercent > 0) {
      insights.add(
        FinancialInsightItem(
          message: 'Tu tasa de ahorro en $label es del ${comparison.savingsRatePercent}%.',
          periodLabel: label,
          tone: InsightTone.positive,
        ),
      );
    }

    return insights;
  }

  /// Calculates recommended monthly contribution to reach a goal by [targetDate].
  /// Returns null when the goal is already met or no future target date is set.
  static Money? recommendedMonthlySaving({
    required SavingsGoal goal,
    required DateTime today,
    CurrencyCode currency = CurrencyCode.crc,
  }) {
    if (goal.remainingMinor <= 0 || goal.targetDate == null) return null;
    final monthsLeft =
        ((goal.targetDate!.year - today.year) * 12) + (goal.targetDate!.month - today.month);
    if (monthsLeft <= 0) return Money(goal.remainingMinor, currency);
    final perMonth = (goal.remainingMinor + monthsLeft - 1) ~/ monthsLeft;
    return Money(perMonth, currency);
  }
}
