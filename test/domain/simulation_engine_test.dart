import 'package:flutter_test/flutter_test.dart';
import 'package:moneva/core/money/money.dart';
import 'package:moneva/domain/services/available_money_calculator.dart';
import 'package:moneva/domain/services/simulation_engine.dart';

void main() {
  test('simulatePurchase detects when purchase compromises obligations', () {
    final current = AvailableMoneyBreakdown(
      totalAccountsBalance: Money.fromMajor(300000),
      reservedObligations: Money.fromMajor(120000),
      savingsGoalsTotal: Money.fromMajor(50000),
      emergencyFundTotal: const Money.zero(),
      availableToSpend: Money.fromMajor(130000),
      unpaidObligationIds: const ['ob_1'],
      hasDeficit: false,
    );

    final safe = SimulationEngine.simulatePurchase(
      purchaseAmount: Money.fromMajor(30000),
      current: current,
    );
    expect(safe.compromisesObligations, isFalse);
    expect(safe.projectedAvailable, Money.fromMajor(100000));

    final risky = SimulationEngine.simulatePurchase(
      purchaseAmount: Money.fromMajor(250000),
      current: current,
    );
    expect(risky.compromisesObligations, isTrue);
    expect(risky.projectedAvailable, Money.fromMajor(-120000));
  });

  test('simulateInstallments computes 0% and positive interest accurately', () {
    final zeroInterest = SimulationEngine.simulateInstallments(
      price: Money.fromMajor(120000),
      downPayment: Money.fromMajor(20000),
      installments: 10,
      annualInterestRatePercent: 0,
    );
    expect(zeroInterest.financedAmount, Money.fromMajor(100000));
    expect(zeroInterest.monthlyPayment, Money.fromMajor(10000));
    expect(zeroInterest.totalInterest, const Money.zero());
    expect(zeroInterest.totalCost, Money.fromMajor(120000));

    final withInterest = SimulationEngine.simulateInstallments(
      price: Money.fromMajor(250000),
      downPayment: Money.fromMajor(50000),
      installments: 12,
      annualInterestRatePercent: 24,
      extraFees: Money.fromMajor(5000),
    );
    expect(withInterest.totalInterest.isPositive, isTrue);
    expect(withInterest.totalCost.minorUnits, greaterThan(25500000));
  });

  test('simulateSavings computes months required accurately', () {
    final res = SimulationEngine.simulateSavings(
      targetAmount: Money.fromMajor(120000),
      currentSaved: Money.fromMajor(20000),
      monthlyContribution: Money.fromMajor(25000),
      today: DateTime(2026, 12, 1),
    );
    expect(res.monthsRequired, 4);
    expect(res.estimatedDate, DateTime(2027, 4, 1));
  });
}
