import 'package:equatable/equatable.dart';

import '../../core/money/currency.dart';
import '../../core/money/money.dart';
import '../../core/utils/date_periods.dart';
import '../entities/entities.dart';

final class DistributionItem extends Equatable {
  const DistributionItem({
    required this.label,
    required this.amount,
    required this.targetType,
    required this.explanation,
  });

  final String label;
  final Money amount;
  final AllocationTargetType targetType;
  final String explanation;

  @override
  List<Object?> get props => [label, amount, targetType, explanation];
}

final class IncomeDistributionPlan extends Equatable {
  const IncomeDistributionPlan({
    required this.incomeAmount,
    required this.periodStart,
    required this.nextIncomeDate,
    required this.obligationsToCover,
    required this.variableBudgetsTotal,
    required this.scheduledSavingsTotal,
    required this.remainingForPersonal,
    required this.deficit,
    required this.items,
    required this.warnings,
    required this.coveredObligations,
  });

  final Money incomeAmount;
  final DateTime periodStart;
  final DateTime nextIncomeDate;
  final Money obligationsToCover;
  final Money variableBudgetsTotal;
  final Money scheduledSavingsTotal;
  final Money remainingForPersonal;
  final Money deficit;
  final List<DistributionItem> items;
  final List<String> warnings;
  final List<Obligation> coveredObligations;

  bool get isSufficient => !deficit.isPositive;

  @override
  List<Object?> get props => [
        incomeAmount,
        periodStart,
        nextIncomeDate,
        obligationsToCover,
        variableBudgetsTotal,
        scheduledSavingsTotal,
        remainingForPersonal,
        deficit,
        items,
        warnings,
        coveredObligations,
      ];
}

/// Core intelligent income distribution engine (Master Report Section 5.2).
///
/// Never mutates savings goals or reserves automatically.
abstract final class IncomeDistributionEngine {
  static IncomeDistributionPlan distribute({
    required Money incomeAmount,
    required DateTime incomeDate,
    required DateTime nextIncomeDate,
    required List<Obligation> obligations,
    required List<Payment> payments,
    required List<Expense> expenses,
    required Map<String, Money> variableBudgets,
    required Money scheduledSavings,
    CurrencyCode currency = CurrencyCode.crc,
  }) {
    final start = DatePeriods.dateOnly(incomeDate);
    final endExclusive = DatePeriods.dateOnly(nextIncomeDate);

    final settledIds = <String>{
      for (final o in obligations)
        if (o.status == ObligationStatus.paid) o.id,
      for (final p in payments) p.obligationId,
      for (final e in expenses)
        if (e.linkedObligationId != null) e.linkedObligationId!,
    };

    // Obligations due before next income date (inclusive of overdue/pending from before).
    final dueObligations = obligations.where((o) {
      if (settledIds.contains(o.id)) return false;
      final due = DatePeriods.dateOnly(o.dueDate);
      return due.isBefore(endExclusive);
    }).toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

    final obligationsMinor = dueObligations.fold<int>(
      0,
      (sum, o) => sum + o.effectiveAmountMinor,
    );
    final obligationsMoney = Money(obligationsMinor, currency);

    final variableMinor = variableBudgets.values.fold<int>(
      0,
      (sum, m) => sum + m.minorUnits,
    );
    final variableMoney = Money(variableMinor, currency);

    final totalNeededMinor =
        obligationsMinor + variableMinor + scheduledSavings.minorUnits;
    final remainingMinor = incomeAmount.minorUnits - totalNeededMinor;

    final items = <DistributionItem>[
      if (obligationsMoney.isPositive)
        DistributionItem(
          label: 'Obligaciones próximas (${dueObligations.length})',
          amount: obligationsMoney,
          targetType: AllocationTargetType.obligations,
          explanation:
              'Cubren pagos pendientes o vencidos antes de tu próximo ingreso (${endExclusive.day}/${endExclusive.month}).',
        ),
      ...variableBudgets.entries
          .where((e) => e.value.isPositive)
          .map((e) => DistributionItem(
                label: e.key,
                amount: e.value,
                targetType: e.key.toLowerCase().contains('transporte')
                    ? AllocationTargetType.transport
                    : AllocationTargetType.food,
                explanation: 'Presupuesto estimado para el periodo.',
              )),
      if (scheduledSavings.isPositive)
        DistributionItem(
          label: 'Ahorro programado',
          amount: scheduledSavings,
          targetType: AllocationTargetType.savings,
          explanation:
              'Aporte recomendado hacia tus metas. No se descuenta sin tu confirmación.',
        ),
    ];

    final warnings = <String>[];
    final deficit = remainingMinor < 0
        ? Money(-remainingMinor, currency)
        : Money.zero(currency);

    if (deficit.isPositive) {
      warnings.add(
        'Con los ingresos registrados, te faltan ${deficit.format()} para cubrir todas las obligaciones, presupuestos y ahorros previstos.',
      );
      if (obligationsMinor > incomeAmount.minorUnits) {
        final essentialGap =
            Money(obligationsMinor - incomeAmount.minorUnits, currency);
        warnings.add(
          'Tus obligaciones esenciales superan el ingreso por ${essentialGap.format()}.',
        );
      }
    }

    return IncomeDistributionPlan(
      incomeAmount: incomeAmount,
      periodStart: start,
      nextIncomeDate: endExclusive,
      obligationsToCover: obligationsMoney,
      variableBudgetsTotal: variableMoney,
      scheduledSavingsTotal: scheduledSavings,
      remainingForPersonal: remainingMinor > 0
          ? Money(remainingMinor, currency)
          : Money.zero(currency),
      deficit: deficit,
      items: items,
      warnings: warnings,
      coveredObligations: dueObligations,
    );
  }
}
