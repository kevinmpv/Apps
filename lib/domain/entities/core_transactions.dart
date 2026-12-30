import 'package:equatable/equatable.dart';

import '../../core/money/currency.dart';
import 'user_and_enums.dart';

final class Account extends Equatable {
  const Account({
    required this.id,
    required this.userId,
    required this.name,
    required this.type,
    required this.balanceMinor,
    this.currency = CurrencyCode.crc,
    this.includeInAvailable = true,
    this.isArchived = false,
  });

  final String id;
  final String userId;
  final String name;
  final AccountType type;
  final int balanceMinor;
  final CurrencyCode currency;
  final bool includeInAvailable;
  final bool isArchived;

  Account copyWith({
    String? name,
    AccountType? type,
    int? balanceMinor,
    bool? includeInAvailable,
    bool? isArchived,
  }) {
    return Account(
      id: id,
      userId: userId,
      name: name ?? this.name,
      type: type ?? this.type,
      balanceMinor: balanceMinor ?? this.balanceMinor,
      currency: currency,
      includeInAvailable: includeInAvailable ?? this.includeInAvailable,
      isArchived: isArchived ?? this.isArchived,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'name': name,
        'type': type.name,
        'balanceMinor': balanceMinor,
        'currency': currency.code,
        'includeInAvailable': includeInAvailable,
        'isArchived': isArchived,
      };

  factory Account.fromJson(Map<String, dynamic> json) => Account(
        id: json['id'] as String,
        userId: json['userId'] as String,
        name: json['name'] as String,
        type: AccountType.values.byName(json['type'] as String? ?? 'bank'),
        balanceMinor: json['balanceMinor'] as int? ?? 0,
        currency: CurrencyCode.fromCode(json['currency'] as String? ?? 'CRC'),
        includeInAvailable: json['includeInAvailable'] as bool? ?? true,
        isArchived: json['isArchived'] as bool? ?? false,
      );

  @override
  List<Object?> get props =>
      [id, userId, name, type, balanceMinor, currency, includeInAvailable, isArchived];
}

final class FinanceCategory extends Equatable {
  const FinanceCategory({
    required this.id,
    required this.userId,
    required this.name,
    required this.iconName,
    required this.colorValue,
    this.type = CategoryType.expense,
    this.isDefault = false,
  });

  final String id;
  final String userId;
  final String name;
  final String iconName;
  final int colorValue;
  final CategoryType type;
  final bool isDefault;

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'name': name,
        'iconName': iconName,
        'colorValue': colorValue,
        'type': type.name,
        'isDefault': isDefault,
      };

  factory FinanceCategory.fromJson(Map<String, dynamic> json) => FinanceCategory(
        id: json['id'] as String,
        userId: json['userId'] as String,
        name: json['name'] as String,
        iconName: json['iconName'] as String? ?? 'category',
        colorValue: json['colorValue'] as int? ?? 0xFF00D69A,
        type: CategoryType.values.byName(json['type'] as String? ?? 'expense'),
        isDefault: json['isDefault'] as bool? ?? false,
      );

  @override
  List<Object?> get props =>
      [id, userId, name, iconName, colorValue, type, isDefault];

  /// Default expense categories from Master Report Section 7.3.
  static List<FinanceCategory> defaultExpenseCategories(String userId) => [
        FinanceCategory(id: 'cat_food', userId: userId, name: 'Alimentación', iconName: 'restaurant', colorValue: 0xFF00D69A, isDefault: true),
        FinanceCategory(id: 'cat_housing', userId: userId, name: 'Vivienda', iconName: 'home', colorValue: 0xFF4CA9FF, isDefault: true),
        FinanceCategory(id: 'cat_transport', userId: userId, name: 'Transporte', iconName: 'directions_car', colorValue: 0xFFE9AD50, isDefault: true),
        FinanceCategory(id: 'cat_services', userId: userId, name: 'Servicios', iconName: 'bolt', colorValue: 0xFF8C7DFF, isDefault: true),
        FinanceCategory(id: 'cat_health', userId: userId, name: 'Salud', iconName: 'favorite', colorValue: 0xFFE46D70, isDefault: true),
        FinanceCategory(id: 'cat_education', userId: userId, name: 'Educación', iconName: 'school', colorValue: 0xFF4FD1C5, isDefault: true),
        FinanceCategory(id: 'cat_entertainment', userId: userId, name: 'Entretenimiento', iconName: 'movie', colorValue: 0xFFF687B3, isDefault: true),
        FinanceCategory(id: 'cat_shopping', userId: userId, name: 'Compras personales', iconName: 'shopping_bag', colorValue: 0xFF63B3ED, isDefault: true),
        FinanceCategory(id: 'cat_tech', userId: userId, name: 'Tecnología', iconName: 'devices', colorValue: 0xFF008F6B, isDefault: true),
        FinanceCategory(id: 'cat_travel', userId: userId, name: 'Viajes', iconName: 'flight', colorValue: 0xFFFBD38D, isDefault: true),
        FinanceCategory(id: 'cat_other', userId: userId, name: 'Otros', iconName: 'more_horiz', colorValue: 0xFF89938F, isDefault: true),
      ];
}

final class Income extends Equatable {
  const Income({
    required this.id,
    required this.userId,
    required this.sourceName,
    required this.expectedAmountMinor,
    this.actualAmountMinor,
    required this.frequency,
    this.payDays = const [15, 30],
    required this.dueDate,
    this.receivedAt,
    this.status = IncomeStatus.expected,
    this.accountId,
    this.description,
  });

  final String id;
  final String userId;
  final String sourceName;
  final int expectedAmountMinor;
  final int? actualAmountMinor;
  final RecurrenceFrequency frequency;
  final List<int> payDays;
  final DateTime dueDate;
  final DateTime? receivedAt;
  final IncomeStatus status;
  final String? accountId;
  final String? description;

  /// Effective amount: actual if received, otherwise expected.
  int get effectiveAmountMinor =>
      status == IncomeStatus.received ? (actualAmountMinor ?? expectedAmountMinor) : expectedAmountMinor;

  Income copyWith({
    String? sourceName,
    int? expectedAmountMinor,
    int? actualAmountMinor,
    RecurrenceFrequency? frequency,
    List<int>? payDays,
    DateTime? dueDate,
    DateTime? receivedAt,
    IncomeStatus? status,
    String? accountId,
    String? description,
  }) {
    return Income(
      id: id,
      userId: userId,
      sourceName: sourceName ?? this.sourceName,
      expectedAmountMinor: expectedAmountMinor ?? this.expectedAmountMinor,
      actualAmountMinor: actualAmountMinor ?? this.actualAmountMinor,
      frequency: frequency ?? this.frequency,
      payDays: payDays ?? this.payDays,
      dueDate: dueDate ?? this.dueDate,
      receivedAt: receivedAt ?? this.receivedAt,
      status: status ?? this.status,
      accountId: accountId ?? this.accountId,
      description: description ?? this.description,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'sourceName': sourceName,
        'expectedAmountMinor': expectedAmountMinor,
        'actualAmountMinor': actualAmountMinor,
        'frequency': frequency.name,
        'payDays': payDays,
        'dueDate': dueDate.toIso8601String(),
        'receivedAt': receivedAt?.toIso8601String(),
        'status': status.name,
        'accountId': accountId,
        'description': description,
      };

  factory Income.fromJson(Map<String, dynamic> json) => Income(
        id: json['id'] as String,
        userId: json['userId'] as String,
        sourceName: json['sourceName'] as String,
        expectedAmountMinor: json['expectedAmountMinor'] as int? ?? 0,
        actualAmountMinor: json['actualAmountMinor'] as int?,
        frequency: RecurrenceFrequency.values
            .byName(json['frequency'] as String? ?? 'biweekly'),
        payDays: (json['payDays'] as List<dynamic>?)?.cast<int>() ?? const [15, 30],
        dueDate: DateTime.parse(json['dueDate'] as String),
        receivedAt: json['receivedAt'] != null
            ? DateTime.parse(json['receivedAt'] as String)
            : null,
        status:
            IncomeStatus.values.byName(json['status'] as String? ?? 'expected'),
        accountId: json['accountId'] as String?,
        description: json['description'] as String?,
      );

  @override
  List<Object?> get props => [
        id,
        userId,
        sourceName,
        expectedAmountMinor,
        actualAmountMinor,
        frequency,
        payDays,
        dueDate,
        receivedAt,
        status,
        accountId,
        description,
      ];
}

final class Expense extends Equatable {
  const Expense({
    required this.id,
    required this.userId,
    required this.title,
    required this.amountMinor,
    required this.date,
    required this.categoryId,
    this.accountId,
    this.expenseType = ExpenseType.planned,
    this.description,
    this.linkedObligationId,
    this.linkedPaymentId,
    this.linkedPurchaseId,
  });

  final String id;
  final String userId;
  final String title;
  final int amountMinor;
  final DateTime date;
  final String categoryId;
  final String? accountId;
  final ExpenseType expenseType;
  final String? description;
  final String? linkedObligationId;
  final String? linkedPaymentId;
  final String? linkedPurchaseId;

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'title': title,
        'amountMinor': amountMinor,
        'date': date.toIso8601String(),
        'categoryId': categoryId,
        'accountId': accountId,
        'expenseType': expenseType.name,
        'description': description,
        'linkedObligationId': linkedObligationId,
        'linkedPaymentId': linkedPaymentId,
        'linkedPurchaseId': linkedPurchaseId,
      };

  factory Expense.fromJson(Map<String, dynamic> json) => Expense(
        id: json['id'] as String,
        userId: json['userId'] as String,
        title: json['title'] as String,
        amountMinor: json['amountMinor'] as int? ?? 0,
        date: DateTime.parse(json['date'] as String),
        categoryId: json['categoryId'] as String? ?? 'cat_other',
        accountId: json['accountId'] as String?,
        expenseType: ExpenseType.values
            .byName(json['expenseType'] as String? ?? 'planned'),
        description: json['description'] as String?,
        linkedObligationId: json['linkedObligationId'] as String?,
        linkedPaymentId: json['linkedPaymentId'] as String?,
        linkedPurchaseId: json['linkedPurchaseId'] as String?,
      );

  @override
  List<Object?> get props => [
        id,
        userId,
        title,
        amountMinor,
        date,
        categoryId,
        accountId,
        expenseType,
        description,
        linkedObligationId,
        linkedPaymentId,
        linkedPurchaseId,
      ];
}

final class Obligation extends Equatable {
  const Obligation({
    required this.id,
    required this.userId,
    required this.name,
    required this.estimatedAmountMinor,
    this.actualAmountMinor,
    this.isVariableAmount = false,
    required this.frequency,
    required this.dueDate,
    required this.categoryId,
    this.status = ObligationStatus.pending,
    this.reminderDaysBefore = 3,
    this.autoCreateNext = true,
  });

  final String id;
  final String userId;
  final String name;
  final int estimatedAmountMinor;
  final int? actualAmountMinor;
  final bool isVariableAmount;
  final RecurrenceFrequency frequency;
  final DateTime dueDate;
  final String categoryId;
  final ObligationStatus status;
  final int reminderDaysBefore;
  final bool autoCreateNext;

  int get effectiveAmountMinor => actualAmountMinor ?? estimatedAmountMinor;

  Obligation copyWith({
    String? name,
    int? estimatedAmountMinor,
    int? actualAmountMinor,
    bool? isVariableAmount,
    RecurrenceFrequency? frequency,
    DateTime? dueDate,
    String? categoryId,
    ObligationStatus? status,
    int? reminderDaysBefore,
    bool? autoCreateNext,
  }) {
    return Obligation(
      id: id,
      userId: userId,
      name: name ?? this.name,
      estimatedAmountMinor: estimatedAmountMinor ?? this.estimatedAmountMinor,
      actualAmountMinor: actualAmountMinor ?? this.actualAmountMinor,
      isVariableAmount: isVariableAmount ?? this.isVariableAmount,
      frequency: frequency ?? this.frequency,
      dueDate: dueDate ?? this.dueDate,
      categoryId: categoryId ?? this.categoryId,
      status: status ?? this.status,
      reminderDaysBefore: reminderDaysBefore ?? this.reminderDaysBefore,
      autoCreateNext: autoCreateNext ?? this.autoCreateNext,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'name': name,
        'estimatedAmountMinor': estimatedAmountMinor,
        'actualAmountMinor': actualAmountMinor,
        'isVariableAmount': isVariableAmount,
        'frequency': frequency.name,
        'dueDate': dueDate.toIso8601String(),
        'categoryId': categoryId,
        'status': status.name,
        'reminderDaysBefore': reminderDaysBefore,
        'autoCreateNext': autoCreateNext,
      };

  factory Obligation.fromJson(Map<String, dynamic> json) => Obligation(
        id: json['id'] as String,
        userId: json['userId'] as String,
        name: json['name'] as String,
        estimatedAmountMinor: json['estimatedAmountMinor'] as int? ?? 0,
        actualAmountMinor: json['actualAmountMinor'] as int?,
        isVariableAmount: json['isVariableAmount'] as bool? ?? false,
        frequency: RecurrenceFrequency.values
            .byName(json['frequency'] as String? ?? 'monthly'),
        dueDate: DateTime.parse(json['dueDate'] as String),
        categoryId: json['categoryId'] as String? ?? 'cat_services',
        status: ObligationStatus.values
            .byName(json['status'] as String? ?? 'pending'),
        reminderDaysBefore: json['reminderDaysBefore'] as int? ?? 3,
        autoCreateNext: json['autoCreateNext'] as bool? ?? true,
      );

  @override
  List<Object?> get props => [
        id,
        userId,
        name,
        estimatedAmountMinor,
        actualAmountMinor,
        isVariableAmount,
        frequency,
        dueDate,
        categoryId,
        status,
        reminderDaysBefore,
        autoCreateNext,
      ];
}

final class Payment extends Equatable {
  const Payment({
    required this.id,
    required this.userId,
    required this.obligationId,
    required this.amountMinor,
    required this.paidAt,
    required this.method,
    this.accountId,
    this.receiptPath,
    this.linkedExpenseId,
  });

  final String id;
  final String userId;
  final String obligationId;
  final int amountMinor;
  final DateTime paidAt;
  final String method;
  final String? accountId;
  final String? receiptPath;

  /// Links 1:1 with an [Expense] so the financial engine never double-counts.
  final String? linkedExpenseId;

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'obligationId': obligationId,
        'amountMinor': amountMinor,
        'paidAt': paidAt.toIso8601String(),
        'method': method,
        'accountId': accountId,
        'receiptPath': receiptPath,
        'linkedExpenseId': linkedExpenseId,
      };

  factory Payment.fromJson(Map<String, dynamic> json) => Payment(
        id: json['id'] as String,
        userId: json['userId'] as String,
        obligationId: json['obligationId'] as String,
        amountMinor: json['amountMinor'] as int? ?? 0,
        paidAt: DateTime.parse(json['paidAt'] as String),
        method: json['method'] as String? ?? 'Transferencia',
        accountId: json['accountId'] as String?,
        receiptPath: json['receiptPath'] as String?,
        linkedExpenseId: json['linkedExpenseId'] as String?,
      );

  @override
  List<Object?> get props => [
        id,
        userId,
        obligationId,
        amountMinor,
        paidAt,
        method,
        accountId,
        receiptPath,
        linkedExpenseId,
      ];
}
