import 'package:equatable/equatable.dart';

import '../../core/money/currency.dart';

enum RecurrenceFrequency {
  weekly('Semanal'),
  biweekly('Quincenal'),
  monthly('Mensual'),
  yearly('Anual'),
  irregular('Irregular');

  const RecurrenceFrequency(this.label);
  final String label;
}

enum IncomeStatus {
  expected('Previsto'),
  received('Recibido');

  const IncomeStatus(this.label);
  final String label;
}

enum ExpenseType {
  planned('Planificado'),
  unplanned('No planificado'),
  extraordinary('Extraordinario'),
  recurring('Recurrente');

  const ExpenseType(this.label);
  final String label;
}

enum ObligationStatus {
  scheduled('Programado'),
  pending('Pendiente'),
  upcoming('Próximo a vencer'),
  paid('Pagado'),
  overdue('Vencido');

  const ObligationStatus(this.label);
  final String label;
}

enum AccountType {
  bank('Cuenta bancaria'),
  cash('Efectivo'),
  card('Tarjeta'),
  digital('Billetera digital');

  const AccountType(this.label);
  final String label;
}

enum CategoryType {
  expense,
  income,
}

enum AllocationTargetType {
  obligations('Obligaciones'),
  food('Alimentación'),
  transport('Transporte'),
  savings('Ahorros'),
  emergency('Emergencias'),
  personal('Compras personales');

  const AllocationTargetType(this.label);
  final String label;
}

enum SavingsTransactionType {
  deposit('Aporte'),
  withdrawal('Retiro');

  const SavingsTransactionType(this.label);
  final String label;
}

enum SavingsOrigin {
  manual('Manual'),
  scheduled('Programado'),
  extraordinary('Extraordinario');

  const SavingsOrigin(this.label);
  final String label;
}

enum GoalPriority {
  high('Alta'),
  medium('Media'),
  low('Baja');

  const GoalPriority(this.label);
  final String label;
}

enum BudgetPeriodType {
  biweekly('Quincenal'),
  monthly('Mensual');

  const BudgetPeriodType(this.label);
  final String label;
}

enum NotificationType {
  paymentReminder('Recordatorios de pagos'),
  budgetAlert('Alertas presupuestarias'),
  confirmation('Confirmaciones de registro'),
  purchase('Avisos de compras'),
  savings('Seguimiento de ahorros'),
  renewal('Avisos de renovaciones'),
  summary('Resúmenes financieros');

  const NotificationType(this.label);
  final String label;
}

enum PurchaseSource { manual, ocr, email }

enum PurchaseStatus { pendingConfirmation, confirmed, ignored }

enum SimulationType { purchase, savings, installments }

enum ReportFormat { pdf, xlsx, csv }

final class NotificationPreferences extends Equatable {
  const NotificationPreferences({
    this.paymentReminders = true,
    this.budgetAlerts = true,
    this.confirmations = true,
    this.purchaseAlerts = true,
    this.savingsUpdates = true,
    this.renewalAlerts = true,
    this.summaries = true,
    this.defaultReminderDaysBefore = 3,
  });

  final bool paymentReminders;
  final bool budgetAlerts;
  final bool confirmations;
  final bool purchaseAlerts;
  final bool savingsUpdates;
  final bool renewalAlerts;
  final bool summaries;
  final int defaultReminderDaysBefore;

  NotificationPreferences copyWith({
    bool? paymentReminders,
    bool? budgetAlerts,
    bool? confirmations,
    bool? purchaseAlerts,
    bool? savingsUpdates,
    bool? renewalAlerts,
    bool? summaries,
    int? defaultReminderDaysBefore,
  }) {
    return NotificationPreferences(
      paymentReminders: paymentReminders ?? this.paymentReminders,
      budgetAlerts: budgetAlerts ?? this.budgetAlerts,
      confirmations: confirmations ?? this.confirmations,
      purchaseAlerts: purchaseAlerts ?? this.purchaseAlerts,
      savingsUpdates: savingsUpdates ?? this.savingsUpdates,
      renewalAlerts: renewalAlerts ?? this.renewalAlerts,
      summaries: summaries ?? this.summaries,
      defaultReminderDaysBefore:
          defaultReminderDaysBefore ?? this.defaultReminderDaysBefore,
    );
  }

  Map<String, dynamic> toJson() => {
        'paymentReminders': paymentReminders,
        'budgetAlerts': budgetAlerts,
        'confirmations': confirmations,
        'purchaseAlerts': purchaseAlerts,
        'savingsUpdates': savingsUpdates,
        'renewalAlerts': renewalAlerts,
        'summaries': summaries,
        'defaultReminderDaysBefore': defaultReminderDaysBefore,
      };

  factory NotificationPreferences.fromJson(Map<String, dynamic> json) {
    return NotificationPreferences(
      paymentReminders: json['paymentReminders'] as bool? ?? true,
      budgetAlerts: json['budgetAlerts'] as bool? ?? true,
      confirmations: json['confirmations'] as bool? ?? true,
      purchaseAlerts: json['purchaseAlerts'] as bool? ?? true,
      savingsUpdates: json['savingsUpdates'] as bool? ?? true,
      renewalAlerts: json['renewalAlerts'] as bool? ?? true,
      summaries: json['summaries'] as bool? ?? true,
      defaultReminderDaysBefore: json['defaultReminderDaysBefore'] as int? ?? 3,
    );
  }

  @override
  List<Object?> get props => [
        paymentReminders,
        budgetAlerts,
        confirmations,
        purchaseAlerts,
        savingsUpdates,
        renewalAlerts,
        summaries,
        defaultReminderDaysBefore,
      ];
}

final class UserProfile extends Equatable {
  const UserProfile({
    required this.id,
    required this.displayName,
    required this.email,
    this.country = 'CR',
    this.currency = CurrencyCode.crc,
    this.locale = 'es_CR',
    this.weekStartDay = DateTime.monday,
    this.isDarkMode = true,
    this.onboardingCompleted = false,
    this.notificationPreferences = const NotificationPreferences(),
  });

  final String id;
  final String displayName;
  final String email;
  final String country;
  final CurrencyCode currency;
  final String locale;
  final int weekStartDay;
  final bool isDarkMode;
  final bool onboardingCompleted;
  final NotificationPreferences notificationPreferences;

  UserProfile copyWith({
    String? displayName,
    String? email,
    String? country,
    CurrencyCode? currency,
    String? locale,
    int? weekStartDay,
    bool? isDarkMode,
    bool? onboardingCompleted,
    NotificationPreferences? notificationPreferences,
  }) {
    return UserProfile(
      id: id,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      country: country ?? this.country,
      currency: currency ?? this.currency,
      locale: locale ?? this.locale,
      weekStartDay: weekStartDay ?? this.weekStartDay,
      isDarkMode: isDarkMode ?? this.isDarkMode,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      notificationPreferences:
          notificationPreferences ?? this.notificationPreferences,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'displayName': displayName,
        'email': email,
        'country': country,
        'currency': currency.code,
        'locale': locale,
        'weekStartDay': weekStartDay,
        'isDarkMode': isDarkMode,
        'onboardingCompleted': onboardingCompleted,
        'notificationPreferences': notificationPreferences.toJson(),
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      displayName: json['displayName'] as String? ?? 'Usuario',
      email: json['email'] as String? ?? '',
      country: json['country'] as String? ?? 'CR',
      currency: CurrencyCode.fromCode(json['currency'] as String? ?? 'CRC'),
      locale: json['locale'] as String? ?? 'es_CR',
      weekStartDay: json['weekStartDay'] as int? ?? DateTime.monday,
      isDarkMode: json['isDarkMode'] as bool? ?? true,
      onboardingCompleted: json['onboardingCompleted'] as bool? ?? false,
      notificationPreferences: json['notificationPreferences'] != null
          ? NotificationPreferences.fromJson(
              json['notificationPreferences'] as Map<String, dynamic>,
            )
          : const NotificationPreferences(),
    );
  }

  @override
  List<Object?> get props => [
        id,
        displayName,
        email,
        country,
        currency,
        locale,
        weekStartDay,
        isDarkMode,
        onboardingCompleted,
        notificationPreferences,
      ];
}
