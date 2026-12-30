import 'package:equatable/equatable.dart';

import '../../core/money/money.dart';
import '../../core/utils/date_periods.dart';

final class RecoveryInstallment extends Equatable {
  const RecoveryInstallment({
    required this.periodLabel,
    required this.adjustmentAmount,
  });

  final String periodLabel;
  final Money adjustmentAmount;

  @override
  List<Object?> get props => [periodLabel, adjustmentAmount];
}

/// Proposes budget recovery adjustments across future months without creating fake expenses.
abstract final class BudgetRecoveryEngine {
  static List<RecoveryInstallment> proposePlan({
    required Money amountToRecover,
    required DateTime startMonth,
    int months = 3,
  }) {
    if (!amountToRecover.isPositive || months <= 0) return const [];
    final shares = amountToRecover.splitEqually(months);
    return List<RecoveryInstallment>.generate(months, (index) {
      final period = DatePeriods.shiftMonth(startMonth, index);
      return RecoveryInstallment(
        periodLabel: period.label,
        adjustmentAmount: shares[index],
      );
    });
  }
}
