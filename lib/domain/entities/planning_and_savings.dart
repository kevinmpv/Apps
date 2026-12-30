import 'package:equatable/equatable.dart';

import 'user_and_enums.dart';

final class Budget extends Equatable {
  const Budget({
    required this.id,
    required this.userId,
    required this.periodType,
    required this.periodStart,
    required this.periodEnd,
    required this.categoryId,
    required this.limitMinor,
    this.recoveryAdjustmentMinor = 0,
  });

  final String id;
  final String userId;
  final BudgetPeriodType periodType;
  final DateTime periodStart;
  final DateTime periodEnd;
  final String categoryId;
  final int limitMinor;

  /// Adjustment from a budget recovery plan (reduces effective limit without adding a fake expense).
  final int recoveryAdjustmentMinor;

  int get effectiveLimitMinor =>
      (limitMinor - recoveryAdjustmentMinor).clamp(0, limitMinor);

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'periodType': periodType.name,
        'periodStart': periodStart.toIso8601String(),
        'periodEnd': periodEnd.toIso8601String(),
        'categoryId': categoryId,
        'limitMinor': limitMinor,
        'recoveryAdjustmentMinor': recoveryAdjustmentMinor,
      };

  factory Budget.fromJson(Map<String, dynamic> json) => Budget(
        id: json['id'] as String,
        userId: json['userId'] as String,
        periodType: BudgetPeriodType.values
            .byName(json['periodType'] as String? ?? 'monthly'),
        periodStart: DateTime.parse(json['periodStart'] as String),
        periodEnd: DateTime.parse(json['periodEnd'] as String),
        categoryId: json['categoryId'] as String,
        limitMinor: json['limitMinor'] as int? ?? 0,
        recoveryAdjustmentMinor: json['recoveryAdjustmentMinor'] as int? ?? 0,
      );

  @override
  List<Object?> get props => [
        id,
        userId,
        periodType,
        periodStart,
        periodEnd,
        categoryId,
        limitMinor,
        recoveryAdjustmentMinor,
      ];
}

final class BudgetAllocation extends Equatable {
  const BudgetAllocation({
    required this.id,
    required this.userId,
    this.incomeId,
    required this.periodStart,
    required this.periodEnd,
    required this.targetType,
    this.categoryId,
    required this.allocatedMinor,
    this.isReservedOnly = true,
  });

  final String id;
  final String userId;
  final String? incomeId;
  final DateTime periodStart;
  final DateTime periodEnd;
  final AllocationTargetType targetType;
  final String? categoryId;
  final int allocatedMinor;

  /// True means logical budget reservation (not a bank transfer or expense).
  final bool isReservedOnly;

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'incomeId': incomeId,
        'periodStart': periodStart.toIso8601String(),
        'periodEnd': periodEnd.toIso8601String(),
        'targetType': targetType.name,
        'categoryId': categoryId,
        'allocatedMinor': allocatedMinor,
        'isReservedOnly': isReservedOnly,
      };

  factory BudgetAllocation.fromJson(Map<String, dynamic> json) =>
      BudgetAllocation(
        id: json['id'] as String,
        userId: json['userId'] as String,
        incomeId: json['incomeId'] as String?,
        periodStart: DateTime.parse(json['periodStart'] as String),
        periodEnd: DateTime.parse(json['periodEnd'] as String),
        targetType: AllocationTargetType.values
            .byName(json['targetType'] as String? ?? 'obligations'),
        categoryId: json['categoryId'] as String?,
        allocatedMinor: json['allocatedMinor'] as int? ?? 0,
        isReservedOnly: json['isReservedOnly'] as bool? ?? true,
      );

  @override
  List<Object?> get props => [
        id,
        userId,
        incomeId,
        periodStart,
        periodEnd,
        targetType,
        categoryId,
        allocatedMinor,
        isReservedOnly,
      ];
}

final class SavingsGoal extends Equatable {
  const SavingsGoal({
    required this.id,
    required this.userId,
    required this.name,
    this.description,
    required this.targetMinor,
    this.currentMinor = 0,
    this.targetDate,
    this.priority = GoalPriority.medium,
    this.scheduledContributionMinor = 0,
    this.isEmergencyFund = false,
  });

  final String id;
  final String userId;
  final String name;
  final String? description;
  final int targetMinor;
  final int currentMinor;
  final DateTime? targetDate;
  final GoalPriority priority;
  final int scheduledContributionMinor;
  final bool isEmergencyFund;

  int get remainingMinor => (targetMinor - currentMinor).clamp(0, targetMinor);
  double get progress =>
      targetMinor <= 0 ? 0.0 : (currentMinor / targetMinor).clamp(0.0, 1.0);

  SavingsGoal copyWith({
    String? name,
    String? description,
    int? targetMinor,
    int? currentMinor,
    DateTime? targetDate,
    GoalPriority? priority,
    int? scheduledContributionMinor,
  }) {
    return SavingsGoal(
      id: id,
      userId: userId,
      name: name ?? this.name,
      description: description ?? this.description,
      targetMinor: targetMinor ?? this.targetMinor,
      currentMinor: currentMinor ?? this.currentMinor,
      targetDate: targetDate ?? this.targetDate,
      priority: priority ?? this.priority,
      scheduledContributionMinor:
          scheduledContributionMinor ?? this.scheduledContributionMinor,
      isEmergencyFund: isEmergencyFund,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'name': name,
        'description': description,
        'targetMinor': targetMinor,
        'currentMinor': currentMinor,
        'targetDate': targetDate?.toIso8601String(),
        'priority': priority.name,
        'scheduledContributionMinor': scheduledContributionMinor,
        'isEmergencyFund': isEmergencyFund,
      };

  factory SavingsGoal.fromJson(Map<String, dynamic> json) => SavingsGoal(
        id: json['id'] as String,
        userId: json['userId'] as String,
        name: json['name'] as String,
        description: json['description'] as String?,
        targetMinor: json['targetMinor'] as int? ?? 0,
        currentMinor: json['currentMinor'] as int? ?? 0,
        targetDate: json['targetDate'] != null
            ? DateTime.parse(json['targetDate'] as String)
            : null,
        priority: GoalPriority.values
            .byName(json['priority'] as String? ?? 'medium'),
        scheduledContributionMinor:
            json['scheduledContributionMinor'] as int? ?? 0,
        isEmergencyFund: json['isEmergencyFund'] as bool? ?? false,
      );

  @override
  List<Object?> get props => [
        id,
        userId,
        name,
        description,
        targetMinor,
        currentMinor,
        targetDate,
        priority,
        scheduledContributionMinor,
        isEmergencyFund,
      ];
}

final class SavingsTransaction extends Equatable {
  const SavingsTransaction({
    required this.id,
    required this.userId,
    required this.goalId,
    required this.type,
    required this.amountMinor,
    required this.date,
    this.sourceAccountId,
    this.reason,
    this.origin = SavingsOrigin.manual,
  });

  final String id;
  final String userId;
  final String goalId;
  final SavingsTransactionType type;
  final int amountMinor;
  final DateTime date;
  final String? sourceAccountId;
  final String? reason;
  final SavingsOrigin origin;

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'goalId': goalId,
        'type': type.name,
        'amountMinor': amountMinor,
        'date': date.toIso8601String(),
        'sourceAccountId': sourceAccountId,
        'reason': reason,
        'origin': origin.name,
      };

  factory SavingsTransaction.fromJson(Map<String, dynamic> json) =>
      SavingsTransaction(
        id: json['id'] as String,
        userId: json['userId'] as String,
        goalId: json['goalId'] as String,
        type: SavingsTransactionType.values
            .byName(json['type'] as String? ?? 'deposit'),
        amountMinor: json['amountMinor'] as int? ?? 0,
        date: DateTime.parse(json['date'] as String),
        sourceAccountId: json['sourceAccountId'] as String?,
        reason: json['reason'] as String?,
        origin:
            SavingsOrigin.values.byName(json['origin'] as String? ?? 'manual'),
      );

  @override
  List<Object?> get props =>
      [id, userId, goalId, type, amountMinor, date, sourceAccountId, reason, origin];
}
