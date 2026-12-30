import 'package:equatable/equatable.dart';

/// Represents a calendar date range `[start, end]` inclusive (date-only, local midnight).
final class DatePeriod extends Equatable {
  const DatePeriod({
    required this.start,
    required this.end,
    required this.label,
  });

  final DateTime start;
  final DateTime end;
  final String label;

  DateTime get startDateOnly => DateTime(start.year, start.month, start.day);
  DateTime get endDateOnly => DateTime(end.year, end.month, end.day);

  int get totalDays => endDateOnly.difference(startDateOnly).inDays + 1;

  bool contains(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    return !d.isBefore(startDateOnly) && !d.isAfter(endDateOnly);
  }

  bool overlaps(DatePeriod other) {
    return !endDateOnly.isBefore(other.startDateOnly) &&
        !startDateOnly.isAfter(other.endDateOnly);
  }

  @override
  List<Object?> get props => [startDateOnly, endDateOnly, label];
}

/// Date helpers for biweekly (1–15 / 16–end of month) and monthly planning.
abstract final class DatePeriods {
  static const List<String> _monthNamesEs = [
    'Enero',
    'Febrero',
    'Marzo',
    'Abril',
    'Mayo',
    'Junio',
    'Julio',
    'Agosto',
    'Septiembre',
    'Octubre',
    'Noviembre',
    'Diciembre',
  ];

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Returns the exact last calendar day of [month] in [year] (handles leap years).
  static int daysInMonth(int year, int month) {
    return DateTime(year, month + 1, 0).day;
  }

  static String monthName(int month) => _monthNamesEs[month - 1];

  /// Returns the biweekly period containing [reference].
  ///
  /// First quincena: day 1 to 15.
  /// Second quincena: day 16 to last day of month (28, 29, 30, or 31).
  static DatePeriod biweeklyFor(DateTime reference) {
    final lastDay = daysInMonth(reference.year, reference.month);
    if (reference.day <= 15) {
      return DatePeriod(
        start: DateTime(reference.year, reference.month, 1),
        end: DateTime(reference.year, reference.month, 15),
        label: '1ª quincena · ${monthName(reference.month)} ${reference.year}',
      );
    }
    return DatePeriod(
      start: DateTime(reference.year, reference.month, 16),
      end: DateTime(reference.year, reference.month, lastDay),
      label: '2ª quincena · ${monthName(reference.month)} ${reference.year}',
    );
  }

  /// Returns the next biweekly period after [period].
  static DatePeriod nextBiweekly(DatePeriod period) {
    final dayAfter = period.endDateOnly.add(const Duration(days: 1));
    return biweeklyFor(dayAfter);
  }

  /// Returns the previous biweekly period before [period].
  static DatePeriod previousBiweekly(DatePeriod period) {
    final dayBefore = period.startDateOnly.subtract(const Duration(days: 1));
    return biweeklyFor(dayBefore);
  }

  /// Returns the full calendar month containing [reference].
  static DatePeriod monthFor(DateTime reference) {
    final lastDay = daysInMonth(reference.year, reference.month);
    return DatePeriod(
      start: DateTime(reference.year, reference.month, 1),
      end: DateTime(reference.year, reference.month, lastDay),
      label: '${monthName(reference.month)} ${reference.year}',
    );
  }

  /// Returns the calendar month shifted by [offset] months from [reference].
  static DatePeriod shiftMonth(DateTime reference, int offset) {
    final target = DateTime(reference.year, reference.month + offset, 1);
    return monthFor(target);
  }

  /// Clamps a target day-of-month (e.g. 30 or 31) into the valid range for [year]/[month].
  static DateTime clampedDay(int year, int month, int desiredDay) {
    final maxDay = daysInMonth(year, month);
    final safeDay = desiredDay.clamp(1, maxDay);
    return DateTime(year, month, safeDay);
  }

  /// Calculates the next occurrence of a monthly pay day from [from] (exclusive).
  static DateTime nextPayDate({
    required DateTime from,
    required List<int> payDays,
  }) {
    final start = dateOnly(from);
    final sortedDays = (List<int>.from(payDays)..sort());
    if (sortedDays.isEmpty) {
      return start.add(const Duration(days: 30));
    }

    for (final day in sortedDays) {
      final candidate = clampedDay(start.year, start.month, day);
      if (candidate.isAfter(start)) return candidate;
    }
    return clampedDay(start.year, start.month + 1, sortedDays.first);
  }
}
