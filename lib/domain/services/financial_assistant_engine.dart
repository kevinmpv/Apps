import '../../core/money/money.dart';
import '../../core/utils/date_periods.dart';
import '../../data/repositories/finance_repository.dart';
import '../entities/entities.dart';
import 'available_money_calculator.dart';
import 'simulation_engine.dart';

/// Deterministic, grounded local financial assistant (Master Report Section 16).
///
/// Always queries the user's real [FinanceSnapshot], never invents numbers,
/// labels the period used, and never executes financial operations automatically.
abstract final class FinancialAssistantEngine {
  static String answer({
    required String question,
    required FinanceSnapshot snapshot,
    required AvailableMoneyBreakdown available,
    required DateTime today,
  }) {
    final q = _normalize(question);
    final currency = snapshot.profile.currency;
    final currentMonth = DatePeriods.monthFor(today);

    // 1. Purchase feasibility check ("¿Puedo comprar algo de ₡35.000?")
    if (q.contains('comprar') || q.contains('alcanza')) {
      final parsedAmount = _extractMoney(question, currency);
      if (parsedAmount == null || !parsedAmount.isPositive) {
        return 'Indícame el monto de la compra (por ejemplo: "¿Puedo comprar algo de ${Money.fromMajor(35000, currency).format()}?") para evaluarlo con tu saldo disponible.';
      }
      final sim = SimulationEngine.simulatePurchase(
        purchaseAmount: parsedAmount,
        current: available,
      );
      return '${sim.message}\n\n(Disponible actual: ${sim.currentAvailable.format()} · Saldo tras compra: ${sim.projectedAvailable.format()}).';
    }

    // 2. Available money ("¿Cuánto dinero tengo disponible?")
    if (q.contains('disponible') || q.contains('libre') || q.contains('puedo gastar')) {
      return 'Tu dinero realmente disponible es ${available.availableToSpend.format()}.\n\nDesglose:\n• Saldo en cuentas: ${available.totalAccountsBalance.format()}\n• Reservas para obligaciones: -${available.reservedObligations.format()}\n• Metas de ahorro: -${available.savingsGoalsTotal.format()}\n• Fondo de emergencias: -${available.emergencyFundTotal.format()}';
    }

    // 3. Pending obligations ("¿Qué pagos tengo pendientes?")
    if (q.contains('pago') || q.contains('pendiente') || q.contains('obligacion') || q.contains('vence')) {
      final unpaid = snapshot.obligations
          .where((o) => o.status != ObligationStatus.paid)
          .toList()
        ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
      if (unpaid.isEmpty) {
        return 'No tienes obligaciones pendientes registradas en este momento.';
      }
      final totalMinor = unpaid.fold<int>(0, (s, o) => s + o.effectiveAmountMinor);
      final lines = unpaid.take(5).map(
            (o) => '• ${o.name}: ${Money(o.effectiveAmountMinor, currency).format()} (vence ${o.dueDate.day}/${o.dueDate.month})',
          );
      return 'Tienes ${unpaid.length} pago(s) pendiente(s) por ${Money(totalMinor, currency).format()}:\n${lines.join('\n')}';
    }

    // 4. Savings total ("¿Cuánto llevo ahorrado?")
    if (q.contains('ahorr')) {
      final totalMinor = snapshot.savingsGoals.fold<int>(0, (s, g) => s + g.currentMinor);
      final emergencyMinor = snapshot.savingsGoals
          .where((g) => g.isEmergencyFund)
          .fold<int>(0, (s, g) => s + g.currentMinor);
      if (snapshot.savingsGoals.isEmpty) {
        return 'Aún no tienes metas de ahorro registradas. Puedes crear tu primera meta en la pestaña Ahorro.';
      }
      return 'Llevas ahorrado un total de ${Money(totalMinor, currency).format()} en ${snapshot.savingsGoals.length} meta(s)'
          '${emergencyMinor > 0 ? ' (incluye ${Money(emergencyMinor, currency).format()} en Fondo de emergencias)' : ''}.';
    }

    // 5. Subscriptions ("¿Cuánto pago en suscripciones?")
    if (q.contains('suscrip')) {
      final active = snapshot.subscriptions.where((s) => s.isActive).toList();
      if (active.isEmpty) {
        return 'No tienes suscripciones activas registradas.';
      }
      final monthly = active.fold<int>(0, (s, sub) => s + sub.monthlyEquivalentMinor);
      final yearly = active.fold<int>(0, (s, sub) => s + sub.yearlyEquivalentMinor);
      return 'Tienes ${active.length} suscripción(es) activa(s): ${Money(monthly, currency).format()}/mes (${Money(yearly, currency).format()}/año proyectado).';
    }

    // 6. Top spending category ("¿En qué estoy gastando más?")
    if (q.contains('en que') || q.contains('categoria') || q.contains('gastando mas')) {
      final monthExpenses =
          snapshot.expenses.where((e) => currentMonth.contains(e.date)).toList();
      if (monthExpenses.isEmpty) {
        return 'Aún no hay gastos registrados en ${currentMonth.label}.';
      }
      final byCategory = <String, int>{};
      for (final e in monthExpenses) {
        byCategory[e.categoryId] = (byCategory[e.categoryId] ?? 0) + e.amountMinor;
      }
      final top = byCategory.entries.reduce((a, b) => a.value >= b.value ? a : b);
      final catName =
          snapshot.categories.where((c) => c.id == top.key).firstOrNull?.name ?? 'Otros';
      final totalMonth = monthExpenses.fold<int>(0, (s, e) => s + e.amountMinor);
      final pct = totalMonth <= 0 ? 0 : ((top.value * 100) ~/ totalMonth);
      return 'En ${currentMonth.label}, tu categoría con mayor gasto es $catName con ${Money(top.value, currency).format()} ($pct% del total del mes).';
    }

    // 7. Monthly expenses ("¿Cuánto gasté este mes?")
    if (q.contains('gast')) {
      final monthExpenses =
          snapshot.expenses.where((e) => currentMonth.contains(e.date)).toList();
      final totalMinor = monthExpenses.fold<int>(0, (s, e) => s + e.amountMinor);
      return 'En ${currentMonth.label} has registrado ${monthExpenses.length} gasto(s) por un total de ${Money(totalMinor, currency).format()}.';
    }

    // 8. Monthly income ("¿Cuánto ingresé este mes?")
    if (q.contains('ingres') || q.contains('salario')) {
      final receivedMinor = snapshot.incomes
          .where((i) =>
              i.status == IncomeStatus.received &&
              currentMonth.contains(i.receivedAt ?? i.dueDate))
          .fold<int>(0, (s, i) => s + i.effectiveAmountMinor);
      return 'En ${currentMonth.label} has recibido ${Money(receivedMinor, currency).format()} en ingresos confirmados.';
    }

    return 'Puedo responder sobre tus datos reales. Prueba preguntar:\n• ¿Cuánto dinero tengo disponible?\n• ¿Cuánto gasté este mes?\n• ¿Qué pagos tengo pendientes?\n• ¿En qué estoy gastando más?\n• ¿Puedo comprar algo de ${Money.fromMajor(35000, currency).format()}?';
  }

  static String _normalize(String text) => text
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u');

  static Money? _extractMoney(String text, dynamic currency) {
    final match = RegExp(r'\d[\d.,]*').firstMatch(text);
    if (match == null) return null;
    return Money.tryParse(match.group(0)!, currency);
  }
}
