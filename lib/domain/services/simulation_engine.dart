import 'dart:math' as math;

import 'package:equatable/equatable.dart';

import '../../core/money/currency.dart';
import '../../core/money/money.dart';
import 'available_money_calculator.dart';

final class PurchaseSimulationResult extends Equatable {
  const PurchaseSimulationResult({
    required this.purchaseAmount,
    required this.currentAvailable,
    required this.projectedAvailable,
    required this.compromisesObligations,
    required this.message,
  });

  final Money purchaseAmount;
  final Money currentAvailable;
  final Money projectedAvailable;
  final bool compromisesObligations;
  final String message;

  @override
  List<Object?> get props => [
        purchaseAmount,
        currentAvailable,
        projectedAvailable,
        compromisesObligations,
        message,
      ];
}

final class InstallmentSimulationResult extends Equatable {
  const InstallmentSimulationResult({
    required this.financedAmount,
    required this.monthlyPayment,
    required this.totalInterest,
    required this.totalCost,
    required this.installments,
  });

  final Money financedAmount;
  final Money monthlyPayment;
  final Money totalInterest;
  final Money totalCost;
  final int installments;

  @override
  List<Object?> get props => [
        financedAmount,
        monthlyPayment,
        totalInterest,
        totalCost,
        installments,
      ];
}

final class SavingsSimulationResult extends Equatable {
  const SavingsSimulationResult({
    required this.targetAmount,
    required this.currentSaved,
    required this.monthlyContribution,
    required this.monthsRequired,
    required this.estimatedDate,
  });

  final Money targetAmount;
  final Money currentSaved;
  final Money monthlyContribution;
  final int monthsRequired;
  final DateTime estimatedDate;

  @override
  List<Object?> get props => [
        targetAmount,
        currentSaved,
        monthlyContribution,
        monthsRequired,
        estimatedDate,
      ];
}

/// Pure read-only financial simulation engine (Master Report Section 13).
abstract final class SimulationEngine {
  static PurchaseSimulationResult simulatePurchase({
    required Money purchaseAmount,
    required AvailableMoneyBreakdown current,
  }) {
    final projected = current.availableToSpend - purchaseAmount;
    final compromises = projected.isNegative;

    final message = compromises
        ? 'Esta compra dejaría un faltante de ${projected.abs().format()} y comprometería tus obligaciones o ahorros.'
        : projected.isZero
            ? 'Puedes realizarla, pero consumirías todo tu dinero disponible del periodo.'
            : 'Puedes realizarla sin comprometer obligaciones. Te quedarían ${projected.format()} disponibles.';

    return PurchaseSimulationResult(
      purchaseAmount: purchaseAmount,
      currentAvailable: current.availableToSpend,
      projectedAvailable: projected,
      compromisesObligations: compromises,
      message: message,
    );
  }

  static InstallmentSimulationResult simulateInstallments({
    required Money price,
    required Money downPayment,
    required int installments,
    required double annualInterestRatePercent,
    Money? extraFees,
    CurrencyCode currency = CurrencyCode.crc,
  }) {
    final safeInstallments = installments <= 0 ? 1 : installments;
    final fees = extraFees ?? Money.zero(currency);
    final principalMinor =
        (price.minorUnits - downPayment.minorUnits).clamp(0, price.minorUnits);
    final financed = Money(principalMinor, currency);

    if (principalMinor == 0) {
      return InstallmentSimulationResult(
        financedAmount: financed,
        monthlyPayment: Money.zero(currency),
        totalInterest: Money.zero(currency),
        totalCost: downPayment + fees,
        installments: safeInstallments,
      );
    }

    int monthlyMinor;
    int totalPaymentsMinor;

    if (annualInterestRatePercent <= 0) {
      monthlyMinor = (principalMinor + safeInstallments - 1) ~/ safeInstallments;
      totalPaymentsMinor = principalMinor;
    } else {
      final monthlyRate = (annualInterestRatePercent / 100.0) / 12.0;
      final factor = math.pow(1 + monthlyRate, safeInstallments);
      final paymentDouble = principalMinor * (monthlyRate * factor) / (factor - 1);
      monthlyMinor = paymentDouble.round();
      totalPaymentsMinor = monthlyMinor * safeInstallments;
    }

    final interestMinor = (totalPaymentsMinor - principalMinor).clamp(0, totalPaymentsMinor);
    final totalCostMinor = downPayment.minorUnits + totalPaymentsMinor + fees.minorUnits;

    return InstallmentSimulationResult(
      financedAmount: financed,
      monthlyPayment: Money(monthlyMinor, currency),
      totalInterest: Money(interestMinor, currency),
      totalCost: Money(totalCostMinor, currency),
      installments: safeInstallments,
    );
  }

  static SavingsSimulationResult simulateSavings({
    required Money targetAmount,
    required Money currentSaved,
    required Money monthlyContribution,
    required DateTime today,
  }) {
    final remainingMinor = (targetAmount.minorUnits - currentSaved.minorUnits)
        .clamp(0, targetAmount.minorUnits);
    if (remainingMinor == 0 || !monthlyContribution.isPositive) {
      return SavingsSimulationResult(
        targetAmount: targetAmount,
        currentSaved: currentSaved,
        monthlyContribution: monthlyContribution,
        monthsRequired: 0,
        estimatedDate: today,
      );
    }

    final months =
        (remainingMinor + monthlyContribution.minorUnits - 1) ~/ monthlyContribution.minorUnits;
    final estimated = DateTime(today.year, today.month + months, today.day);

    return SavingsSimulationResult(
      targetAmount: targetAmount,
      currentSaved: currentSaved,
      monthlyContribution: monthlyContribution,
      monthsRequired: months,
      estimatedDate: estimated,
    );
  }
}
