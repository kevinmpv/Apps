import '../../domain/services/reminder_planner.dart';

/// Platform-agnostic contract for scheduling local payment and renewal reminders.
///
/// On Android/iOS, back this with `flutter_local_notifications` + `timezone`
/// configured to `America/Costa_Rica`. On Web/tests, use [NoOpReminderService].
abstract interface class ReminderService {
  Future<void> initialize({String timeZoneName = 'America/Costa_Rica'});
  Future<bool> requestPermission();
  Future<void> syncReminders(List<ScheduledReminder> reminders);
  Future<void> cancelAll();
}

/// Safe default implementation used when native notification plugins are unavailable.
class NoOpReminderService implements ReminderService {
  @override
  Future<void> initialize({String timeZoneName = 'America/Costa_Rica'}) async {}

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<void> syncReminders(List<ScheduledReminder> reminders) async {}

  @override
  Future<void> cancelAll() async {}
}
