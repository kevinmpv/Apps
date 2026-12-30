import 'package:flutter_test/flutter_test.dart';
import 'package:moneva/domain/entities/entities.dart';
import 'package:moneva/domain/services/reminder_planner.dart';

void main() {
  test('buildLiveAlerts produces overdue, upcoming, renewal, and budget alerts respecting preferences', () {
    final today = DateTime(2026, 12, 20);
    final categories = FinanceCategory.defaultExpenseCategories('u1');

    final obligations = [
      Obligation(
        id: 'ob_overdue',
        userId: 'u1',
        name: 'Agua',
        estimatedAmountMinor: 1200000,
        frequency: RecurrenceFrequency.monthly,
        dueDate: DateTime(2026, 12, 18),
        categoryId: 'cat_services',
      ),
      Obligation(
        id: 'ob_upcoming',
        userId: 'u1',
        name: 'Electricidad',
        estimatedAmountMinor: 2500000,
        frequency: RecurrenceFrequency.monthly,
        dueDate: DateTime(2026, 12, 22),
        categoryId: 'cat_services',
        reminderDaysBefore: 3,
      ),
      Obligation(
        id: 'ob_paid',
        userId: 'u1',
        name: 'Internet',
        estimatedAmountMinor: 3000000,
        frequency: RecurrenceFrequency.monthly,
        dueDate: DateTime(2026, 12, 19),
        categoryId: 'cat_services',
        status: ObligationStatus.paid,
      ),
    ];

    final subscriptions = [
      Subscription(
        id: 'sub_1',
        userId: 'u1',
        name: 'Música',
        amountMinor: 400000,
        frequency: RecurrenceFrequency.monthly,
        nextRenewalDate: DateTime(2026, 12, 21),
        categoryId: 'cat_entertainment',
        reminderDaysBefore: 3,
      ),
    ];

    final budgets = [
      Budget(
        id: 'b_1',
        userId: 'u1',
        periodType: BudgetPeriodType.monthly,
        periodStart: DateTime(2026, 12, 1),
        periodEnd: DateTime(2026, 12, 31),
        categoryId: 'cat_food',
        limitMinor: 5000000,
      ),
    ];

    final expenses = [
      Expense(
        id: 'e_1',
        userId: 'u1',
        title: 'Super',
        amountMinor: 4500000, // 90%
        date: DateTime(2026, 12, 10),
        categoryId: 'cat_food',
      ),
    ];

    final alerts = ReminderPlanner.buildLiveAlerts(
      obligations: obligations,
      subscriptions: subscriptions,
      budgets: budgets,
      expenses: expenses,
      categories: categories,
      preferences: const NotificationPreferences(),
      today: today,
    );

    expect(alerts.length, 4);
    expect(alerts.first.severity, AlertSeverity.critical);
    expect(alerts.any((a) => a.title.contains('Agua')), isTrue);
    expect(alerts.any((a) => a.title.contains('Electricidad')), isTrue);
    expect(alerts.any((a) => a.title.contains('Música')), isTrue);
    expect(alerts.any((a) => a.title.contains('Alimentación')), isTrue);

    // Turning off paymentReminders suppresses overdue & upcoming obligation alerts
    final muted = ReminderPlanner.buildLiveAlerts(
      obligations: obligations,
      subscriptions: subscriptions,
      budgets: budgets,
      expenses: expenses,
      categories: categories,
      preferences: const NotificationPreferences(paymentReminders: false),
      today: today,
    );
    expect(muted.any((a) => a.title.contains('Agua')), isFalse);
    expect(muted.length, 2);
  });
}
