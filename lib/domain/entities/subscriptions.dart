import 'package:equatable/equatable.dart';

import 'user_and_enums.dart';

/// Recurring digital or service subscription (Master Report Section 11).
final class Subscription extends Equatable {
  const Subscription({
    required this.id,
    required this.userId,
    required this.name,
    required this.amountMinor,
    required this.frequency,
    required this.nextRenewalDate,
    required this.categoryId,
    this.paymentMethod = 'Tarjeta',
    this.isActive = true,
    this.reminderDaysBefore = 3,
  });

  final String id;
  final String userId;
  final String name;
  final int amountMinor;
  final RecurrenceFrequency frequency;
  final DateTime nextRenewalDate;
  final String categoryId;
  final String paymentMethod;
  final bool isActive;
  final int reminderDaysBefore;

  /// Monthly equivalent cost in minor units (used for subscription totals).
  int get monthlyEquivalentMinor {
    switch (frequency) {
      case RecurrenceFrequency.weekly:
        return (amountMinor * 52) ~/ 12;
      case RecurrenceFrequency.biweekly:
        return amountMinor * 2;
      case RecurrenceFrequency.monthly:
        return amountMinor;
      case RecurrenceFrequency.yearly:
        return amountMinor ~/ 12;
      case RecurrenceFrequency.irregular:
        return amountMinor;
    }
  }

  int get yearlyEquivalentMinor {
    switch (frequency) {
      case RecurrenceFrequency.weekly:
        return amountMinor * 52;
      case RecurrenceFrequency.biweekly:
        return amountMinor * 24;
      case RecurrenceFrequency.monthly:
        return amountMinor * 12;
      case RecurrenceFrequency.yearly:
        return amountMinor;
      case RecurrenceFrequency.irregular:
        return amountMinor;
    }
  }

  Subscription copyWith({
    String? name,
    int? amountMinor,
    RecurrenceFrequency? frequency,
    DateTime? nextRenewalDate,
    String? categoryId,
    String? paymentMethod,
    bool? isActive,
    int? reminderDaysBefore,
  }) {
    return Subscription(
      id: id,
      userId: userId,
      name: name ?? this.name,
      amountMinor: amountMinor ?? this.amountMinor,
      frequency: frequency ?? this.frequency,
      nextRenewalDate: nextRenewalDate ?? this.nextRenewalDate,
      categoryId: categoryId ?? this.categoryId,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      isActive: isActive ?? this.isActive,
      reminderDaysBefore: reminderDaysBefore ?? this.reminderDaysBefore,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'name': name,
        'amountMinor': amountMinor,
        'frequency': frequency.name,
        'nextRenewalDate': nextRenewalDate.toIso8601String(),
        'categoryId': categoryId,
        'paymentMethod': paymentMethod,
        'isActive': isActive,
        'reminderDaysBefore': reminderDaysBefore,
      };

  factory Subscription.fromJson(Map<String, dynamic> json) => Subscription(
        id: json['id'] as String,
        userId: json['userId'] as String,
        name: json['name'] as String,
        amountMinor: json['amountMinor'] as int? ?? 0,
        frequency: RecurrenceFrequency.values
            .byName(json['frequency'] as String? ?? 'monthly'),
        nextRenewalDate: DateTime.parse(json['nextRenewalDate'] as String),
        categoryId: json['categoryId'] as String? ?? 'cat_entertainment',
        paymentMethod: json['paymentMethod'] as String? ?? 'Tarjeta',
        isActive: json['isActive'] as bool? ?? true,
        reminderDaysBefore: json['reminderDaysBefore'] as int? ?? 3,
      );

  @override
  List<Object?> get props => [
        id,
        userId,
        name,
        amountMinor,
        frequency,
        nextRenewalDate,
        categoryId,
        paymentMethod,
        isActive,
        reminderDaysBefore,
      ];
}
