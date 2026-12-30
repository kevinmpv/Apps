import 'package:equatable/equatable.dart';

import '../../core/money/currency.dart';
import '../../core/money/money.dart';
import '../entities/entities.dart';

/// Transparent breakdown of how MONEVA calculates "Dinero realmente disponible".
final class AvailableMoneyBreakdown extends Equatable {
  const AvailableMoneyBreakdown({
    required this.totalAccountsBalance,
    required this.reservedObligations,
    required this.savingsGoalsTotal,
    required this.emergencyFundTotal,
    required this.availableToSpend,
    required this.unpaidObligationIds,
    required this.hasDeficit,
  });

  final Money totalAccountsBalance;
  final Money reservedObligations;
  final Money savingsGoalsTotal;
  final Money emergencyFundTotal;
  final Money availableToSpend;
  final List<String> unpaidObligationIds;
  final bool hasDeficit;

  Money get totalCommitted =>
      reservedObligations + savingsGoalsTotal + emergencyFundTotal;

  @override
  List<Object?> get props => [
        totalAccountsBalance,
        reservedObligations,
        savingsGoalsTotal,
        emergencyFundTotal,
        availableToSpend,
        unpaidObligationIds,
        hasDeficit,
      ];
}

/// Calculates truly available money without ever double-counting paid or linked obligations.
abstract final class AvailableMoneyCalculator {
  static AvailableMoneyBreakdown calculate({
    required List<Account> accounts,
    required List<Obligation> obligations,
    required List<Payment> payments,
    required List<Expense> expenses,
    required List<SavingsGoal> savingsGoals,
    CurrencyCode currency = CurrencyCode.crc,
  }) {
    final totalBalanceMinor = accounts
        .where((a) => !a.isArchived && a.includeInAvailable && a.currency == currency)
        .fold<int>(0, (sum, a) => sum + a.balanceMinor);

    // Collect obligations already settled via status, payment record, or linked expense.
    final settledObligationIds = <String>{
      for (final o in obligations)
        if (o.status == ObligationStatus.paid) o.id,
      for (final p in payments) p.obligationId,
      for (final e in expenses)
        if (e.linkedObligationId != null) e.linkedObligationId!,
    };

    var reservedObligationsMinor = 0;
    final unpaidIds = <String>[];
    for (final obligation in obligations) {
      if (settledObligationIds.contains(obligation.id)) continue;
      reservedObligationsMinor += obligation.effectiveAmountMinor;
      unpaidIds.add(obligation.id);
    }

    var savingsMinor = 0;
    var emergencyMinor = 0;
    for (final goal in savingsGoals) {
      if (goal.isEmergencyFund) {
        emergencyMinor += goal.currentMinor;
      } else {
        savingsMinor += goal.currentMinor;
      }
    }

    final availableMinor =
        totalBalanceMinor - reservedObligationsMinor - savingsMinor - emergencyMinor;

    return AvailableMoneyBreakdown(
      totalAccountsBalance: Money(totalBalanceMinor, currency),
      reservedObligations: Money(reservedObligationsMinor, currency),
      savingsGoalsTotal: Money(savingsMinor, currency),
      emergencyFundTotal: Money(emergencyMinor, currency),
      availableToSpend: Money(availableMinor, currency),
      unpaidObligationIds: unpaidIds,
      hasDeficit: availableMinor < 0,
    );
  }
}
