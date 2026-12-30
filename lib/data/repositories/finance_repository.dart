import 'package:equatable/equatable.dart';

import '../../domain/entities/entities.dart';

/// Complete user financial snapshot persisted per userId.
final class FinanceSnapshot extends Equatable {
  const FinanceSnapshot({
    required this.profile,
    this.accounts = const [],
    this.categories = const [],
    this.incomes = const [],
    this.expenses = const [],
    this.obligations = const [],
    this.payments = const [],
    this.budgets = const [],
    this.allocations = const [],
    this.savingsGoals = const [],
    this.savingsTransactions = const [],
    this.subscriptions = const [],
  });

  final UserProfile profile;
  final List<Account> accounts;
  final List<FinanceCategory> categories;
  final List<Income> incomes;
  final List<Expense> expenses;
  final List<Obligation> obligations;
  final List<Payment> payments;
  final List<Budget> budgets;
  final List<BudgetAllocation> allocations;
  final List<SavingsGoal> savingsGoals;
  final List<SavingsTransaction> savingsTransactions;
  final List<Subscription> subscriptions;

  factory FinanceSnapshot.initial(String userId) {
    return FinanceSnapshot(
      profile: UserProfile(
        id: userId,
        displayName: 'Usuario',
        email: '',
      ),
      accounts: [
        Account(
          id: 'acc_main',
          userId: userId,
          name: 'Cuenta principal',
          type: AccountType.bank,
          balanceMinor: 0,
        ),
      ],
      categories: FinanceCategory.defaultExpenseCategories(userId),
    );
  }

  FinanceSnapshot copyWith({
    UserProfile? profile,
    List<Account>? accounts,
    List<FinanceCategory>? categories,
    List<Income>? incomes,
    List<Expense>? expenses,
    List<Obligation>? obligations,
    List<Payment>? payments,
    List<Budget>? budgets,
    List<BudgetAllocation>? allocations,
    List<SavingsGoal>? savingsGoals,
    List<SavingsTransaction>? savingsTransactions,
    List<Subscription>? subscriptions,
  }) {
    return FinanceSnapshot(
      profile: profile ?? this.profile,
      accounts: accounts ?? this.accounts,
      categories: categories ?? this.categories,
      incomes: incomes ?? this.incomes,
      expenses: expenses ?? this.expenses,
      obligations: obligations ?? this.obligations,
      payments: payments ?? this.payments,
      budgets: budgets ?? this.budgets,
      allocations: allocations ?? this.allocations,
      savingsGoals: savingsGoals ?? this.savingsGoals,
      savingsTransactions: savingsTransactions ?? this.savingsTransactions,
      subscriptions: subscriptions ?? this.subscriptions,
    );
  }

  Map<String, dynamic> toJson() => {
        'profile': profile.toJson(),
        'accounts': accounts.map((e) => e.toJson()).toList(),
        'categories': categories.map((e) => e.toJson()).toList(),
        'incomes': incomes.map((e) => e.toJson()).toList(),
        'expenses': expenses.map((e) => e.toJson()).toList(),
        'obligations': obligations.map((e) => e.toJson()).toList(),
        'payments': payments.map((e) => e.toJson()).toList(),
        'budgets': budgets.map((e) => e.toJson()).toList(),
        'allocations': allocations.map((e) => e.toJson()).toList(),
        'savingsGoals': savingsGoals.map((e) => e.toJson()).toList(),
        'savingsTransactions':
            savingsTransactions.map((e) => e.toJson()).toList(),
        'subscriptions': subscriptions.map((e) => e.toJson()).toList(),
      };

  factory FinanceSnapshot.fromJson(Map<String, dynamic> json) {
    final profile = UserProfile.fromJson(json['profile'] as Map<String, dynamic>);
    return FinanceSnapshot(
      profile: profile,
      accounts: (json['accounts'] as List<dynamic>? ?? const [])
          .map((e) => Account.fromJson(e as Map<String, dynamic>))
          .toList(),
      categories: (json['categories'] as List<dynamic>? ?? const [])
          .map((e) => FinanceCategory.fromJson(e as Map<String, dynamic>))
          .toList(),
      incomes: (json['incomes'] as List<dynamic>? ?? const [])
          .map((e) => Income.fromJson(e as Map<String, dynamic>))
          .toList(),
      expenses: (json['expenses'] as List<dynamic>? ?? const [])
          .map((e) => Expense.fromJson(e as Map<String, dynamic>))
          .toList(),
      obligations: (json['obligations'] as List<dynamic>? ?? const [])
          .map((e) => Obligation.fromJson(e as Map<String, dynamic>))
          .toList(),
      payments: (json['payments'] as List<dynamic>? ?? const [])
          .map((e) => Payment.fromJson(e as Map<String, dynamic>))
          .toList(),
      budgets: (json['budgets'] as List<dynamic>? ?? const [])
          .map((e) => Budget.fromJson(e as Map<String, dynamic>))
          .toList(),
      allocations: (json['allocations'] as List<dynamic>? ?? const [])
          .map((e) => BudgetAllocation.fromJson(e as Map<String, dynamic>))
          .toList(),
      savingsGoals: (json['savingsGoals'] as List<dynamic>? ?? const [])
          .map((e) => SavingsGoal.fromJson(e as Map<String, dynamic>))
          .toList(),
      savingsTransactions:
          (json['savingsTransactions'] as List<dynamic>? ?? const [])
              .map((e) => SavingsTransaction.fromJson(e as Map<String, dynamic>))
              .toList(),
      subscriptions: (json['subscriptions'] as List<dynamic>? ?? const [])
          .map((e) => Subscription.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  @override
  List<Object?> get props => [
        profile,
        accounts,
        categories,
        incomes,
        expenses,
        obligations,
        payments,
        budgets,
        allocations,
        savingsGoals,
        savingsTransactions,
        subscriptions,
      ];
}

/// Abstract repository contract so Firestore can be swapped in later without touching UI/domain.
abstract interface class FinanceRepository {
  Future<FinanceSnapshot> load(String userId);
  Future<void> save(FinanceSnapshot snapshot);
  Future<void> clear(String userId);
}
