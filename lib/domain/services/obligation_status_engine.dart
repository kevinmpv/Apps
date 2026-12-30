import '../../core/utils/date_periods.dart';
import '../entities/entities.dart';

/// Computes dynamic obligation payment status based on today's date and reminder window.
abstract final class ObligationStatusEngine {
  static ObligationStatus computeStatus({
    required Obligation obligation,
    required DateTime today,
    bool hasLinkedPayment = false,
  }) {
    if (obligation.status == ObligationStatus.paid || hasLinkedPayment) {
      return ObligationStatus.paid;
    }

    final now = DatePeriods.dateOnly(today);
    final due = DatePeriods.dateOnly(obligation.dueDate);
    final diffDays = due.difference(now).inDays;

    if (diffDays < 0) return ObligationStatus.overdue;
    if (diffDays <= obligation.reminderDaysBefore) {
      return ObligationStatus.upcoming;
    }
    if (diffDays <= 15) return ObligationStatus.pending;
    return ObligationStatus.scheduled;
  }

  static List<Obligation> refreshStatuses({
    required List<Obligation> obligations,
    required List<Payment> payments,
    required DateTime today,
  }) {
    final paidIds = payments.map((p) => p.obligationId).toSet();
    return obligations.map((o) {
      final status = computeStatus(
        obligation: o,
        today: today,
        hasLinkedPayment: paidIds.contains(o.id),
      );
      return o.copyWith(status: status);
    }).toList();
  }
}
