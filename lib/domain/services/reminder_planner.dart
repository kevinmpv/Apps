import 'package:equatable/equatable.dart';

import '../../core/money/currency.dart';
import '../../core/money/money.dart';
import '../../core/utils/date_periods.dart';
import '../entities/entities.dart';

enum AlertSeverity { critical, warning, info }

final class ScheduledReminder extends Equatable {
  const ScheduledReminder({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.scheduledAt,
    required this.severity,
    required this.targetRoute,
  });

  final String id;
  final NotificationType type;
  final String title;
  final String body;
  final DateTime scheduledAt;
  final AlertSeverity severity;
  final String targetRoute;

  @override
  List<Object?> get props => [id, type, title, body, scheduledAt, severity, targetRoute];
}

/// Pure Dart planner that builds deduplicated payment, renewal, and budget alerts.
///
/// Consumed both by the live Notifications center UI and future `flutter_local_notifications`.
abstract final class ReminderPlanner {
  static List<ScheduledReminder> buildLiveAlerts({
    required List<Obligation> obligations,
    required List<Subscription> subscriptions,
    required List<Budget> budgets,
    required List<Expense> expenses,
    required List<FinanceCategory> categories,
    required NotificationPreferences preferences,
    required DateTime today,
    CurrencyCode currency = CurrencyCode.crc,
  }) {
    final now = DatePeriods.dateOnly(today);
    final alerts = <ScheduledReminder>[];

    if (preferences.paymentReminders) {
      for (final ob in obligations) {
        if (ob.status == ObligationStatus.paid) continue;
        final due = DatePeriods.dateOnly(ob.dueDate);
        final diffDays = due.difference(now).inDays;
        final amount = Money(ob.effectiveAmountMinor, currency).format();

        if (diffDays < 0) {
          alerts.add(
            ScheduledReminder(
              id: 'ob_overdue_${ob.id}',
              type: NotificationType.paymentReminder,
              title: 'Pago vencido: ${ob.name}',
              body: 'Venció hace ${-diffDays} día(s) por $amount.',
              scheduledAt: due,
              severity: AlertSeverity.critical,
              targetRoute: '/calendario',
            ),
          );
        } else if (diffDays <= ob.reminderDaysBefore) {
          alerts.add(
            ScheduledReminder(
              id: 'ob_upcoming_${ob.id}',
              type: NotificationType.paymentReminder,
              title: diffDays == 0 ? 'Hoy vence: ${ob.name}' : 'Próximo pago: ${ob.name}',
              body: diffDays == 0
                  ? 'Tienes un pago pendiente de $amount.'
                  : 'Vence en $diffDays día(s) por $amount.',
              scheduledAt: due,
              severity: AlertSeverity.warning,
              targetRoute: '/calendario',
            ),
          );
        }
      }
    }

    if (preferences.renewalAlerts) {
      for (final sub in subscriptions) {
        if (!sub.isActive) continue;
        final renewal = DatePeriods.dateOnly(sub.nextRenewalDate);
        final diffDays = renewal.difference(now).inDays;
        if (diffDays >= 0 && diffDays <= sub.reminderDaysBefore) {
          final amount = Money(sub.amountMinor, currency).format();
          alerts.add(
            ScheduledReminder(
              id: 'sub_renewal_${sub.id}',
              type: NotificationType.renewal,
              title: diffDays == 0
                  ? 'Renovación hoy: ${sub.name}'
                  : 'Próxima renovación: ${sub.name}',
              body: 'Se renovará en $diffDays día(s) por $amount.',
              scheduledAt: renewal,
              severity: AlertSeverity.info,
              targetRoute: '/suscripciones',
            ),
          );
        }
      }
    }

    if (preferences.budgetAlerts) {
      final biweekly = DatePeriods.biweeklyFor(now);
      final month = DatePeriods.monthFor(now);
      for (final budget in budgets) {
        final period = budget.periodType == BudgetPeriodType.biweekly ? biweekly : month;
        final spent = expenses
            .where((e) => e.categoryId == budget.categoryId && period.contains(e.date))
            .fold<int>(0, (s, e) => s + e.amountMinor);
        final limit = budget.effectiveLimitMinor;
        if (limit <= 0) continue;
        final ratio = spent / limit;
        if (ratio >= 0.8) {
          final catName =
              categories.where((c) => c.id == budget.categoryId).firstOrNull?.name ?? 'Categoría';
          final pct = (ratio * 100).round();
          final exceeded = ratio >= 1.0;
          alerts.add(
            ScheduledReminder(
              id: 'budget_${budget.id}',
              type: NotificationType.budgetAlert,
              title: exceeded
                  ? 'Presupuesto excedido: $catName'
                  : 'Cerca del límite: $catName',
              body:
                  'Has usado el $pct% (${Money(spent, currency).format()} de ${Money(limit, currency).format()}).',
              scheduledAt: now,
              severity: exceeded ? AlertSeverity.critical : AlertSeverity.warning,
              targetRoute: '/plan',
            ),
          );
        }
      }
    }

    alerts.sort((a, b) {
      final sev = a.severity.index.compareTo(b.severity.index);
      if (sev != 0) return sev;
      return a.scheduledAt.compareTo(b.scheduledAt);
    });

    return alerts;
  }
}
