import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/money/currency.dart';
import '../../core/money/money.dart';
import '../../core/utils/date_periods.dart';
import '../../data/repositories/finance_repository.dart';
import '../../domain/entities/entities.dart';
import '../../domain/services/available_money_calculator.dart';
import '../../domain/services/income_distribution_engine.dart';
import '../../domain/services/obligation_status_engine.dart';
import '../../domain/services/reminder_planner.dart';

const _uuid = Uuid();
const defaultLocalUserId = 'local_user';

/// Overridden in `main.dart` with [LocalFinanceRepository].
final financeRepositoryProvider = Provider<FinanceRepository>((ref) {
  throw UnimplementedError('financeRepositoryProvider must be overridden');
});

class FinanceController extends AsyncNotifier<FinanceSnapshot> {
  @override
  Future<FinanceSnapshot> build() async {
    final repo = ref.read(financeRepositoryProvider);
    final loaded = await repo.load(defaultLocalUserId);
    final refreshedObligations = ObligationStatusEngine.refreshStatuses(
      obligations: loaded.obligations,
      payments: loaded.payments,
      today: DateTime.now(),
    );
    return loaded.copyWith(obligations: refreshedObligations);
  }

  Future<void> _commit(FinanceSnapshot next) async {
    state = AsyncData(next);
    await ref.read(financeRepositoryProvider).save(next);
  }

  Future<void> toggleThemeMode() async {
    final current = state.value;
    if (current == null) return;
    await _commit(
      current.copyWith(
        profile: current.profile.copyWith(
          isDarkMode: !current.profile.isDarkMode,
        ),
      ),
    );
  }

  Future<void> completeOnboarding({
    required String displayName,
    required CurrencyCode currency,
    required int initialBalanceMinor,
  }) async {
    final current = state.value;
    if (current == null) return;
    final accounts = List<Account>.from(current.accounts);
    if (accounts.isNotEmpty) {
      accounts[0] = accounts[0].copyWith(balanceMinor: initialBalanceMinor);
    }
    await _commit(
      current.copyWith(
        profile: current.profile.copyWith(
          displayName: displayName.trim().isEmpty ? 'Usuario' : displayName.trim(),
          currency: currency,
          onboardingCompleted: true,
        ),
        accounts: accounts,
      ),
    );
  }

  /// Atomically persists the guided multi-step onboarding wizard data.
  Future<void> completeOnboardingFull({
    required String displayName,
    required CurrencyCode currency,
    required int initialBalanceMinor,
    List<Income> incomes = const [],
    List<Obligation> obligations = const [],
    List<Budget> budgets = const [],
    SavingsGoal? initialSavingsGoal,
  }) async {
    final current = state.value;
    if (current == null) return;
    final userId = current.profile.id;
    final accounts = List<Account>.from(current.accounts);
    final mainAccId = accounts.isNotEmpty ? accounts.first.id : null;
    if (accounts.isNotEmpty) {
      accounts[0] = accounts[0].copyWith(balanceMinor: initialBalanceMinor);
    }

    final normalizedIncomes = incomes
        .map((i) => Income(
              id: i.id.isEmpty ? _uuid.v4() : i.id,
              userId: userId,
              sourceName: i.sourceName,
              expectedAmountMinor: i.expectedAmountMinor,
              actualAmountMinor: i.actualAmountMinor,
              frequency: i.frequency,
              payDays: i.payDays,
              dueDate: i.dueDate,
              receivedAt: i.receivedAt,
              status: i.status,
              accountId: mainAccId,
              description: i.description,
            ))
        .toList();

    final today = DateTime.now();
    final normalizedObligations = obligations
        .map((o) {
          final base = Obligation(
            id: o.id.isEmpty ? _uuid.v4() : o.id,
            userId: userId,
            name: o.name,
            estimatedAmountMinor: o.estimatedAmountMinor,
            isVariableAmount: o.isVariableAmount,
            frequency: o.frequency,
            dueDate: o.dueDate,
            categoryId: o.categoryId,
            reminderDaysBefore: o.reminderDaysBefore,
          );
          return base.copyWith(
            status: ObligationStatusEngine.computeStatus(
              obligation: base,
              today: today,
            ),
          );
        })
        .toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

    final normalizedBudgets = budgets
        .map((b) => Budget(
              id: b.id.isEmpty ? _uuid.v4() : b.id,
              userId: userId,
              periodType: b.periodType,
              periodStart: b.periodStart,
              periodEnd: b.periodEnd,
              categoryId: b.categoryId,
              limitMinor: b.limitMinor,
            ))
        .toList();

    final goals = List<SavingsGoal>.from(current.savingsGoals);
    if (initialSavingsGoal != null) {
      goals.add(
        SavingsGoal(
          id: initialSavingsGoal.id.isEmpty ? _uuid.v4() : initialSavingsGoal.id,
          userId: userId,
          name: initialSavingsGoal.name,
          targetMinor: initialSavingsGoal.targetMinor,
          currentMinor: initialSavingsGoal.currentMinor,
          scheduledContributionMinor: initialSavingsGoal.scheduledContributionMinor,
          isEmergencyFund: initialSavingsGoal.isEmergencyFund,
        ),
      );
    }

    await _commit(
      current.copyWith(
        profile: current.profile.copyWith(
          displayName: displayName.trim().isEmpty ? 'Usuario' : displayName.trim(),
          currency: currency,
          onboardingCompleted: true,
        ),
        accounts: accounts,
        incomes: [...normalizedIncomes, ...current.incomes],
        obligations: normalizedObligations,
        budgets: normalizedBudgets,
        savingsGoals: goals,
      ),
    );
  }

  Future<void> updateProfile({
    String? displayName,
    String? email,
    CurrencyCode? currency,
    NotificationPreferences? notificationPreferences,
  }) async {
    final current = state.value;
    if (current == null) return;
    await _commit(
      current.copyWith(
        profile: current.profile.copyWith(
          displayName: displayName,
          email: email,
          currency: currency,
          notificationPreferences: notificationPreferences,
        ),
      ),
    );
  }

  Future<void> addIncome({
    required String sourceName,
    required int amountMinor,
    required RecurrenceFrequency frequency,
    required DateTime dueDate,
    required bool markReceived,
    String? description,
  }) async {
    final current = state.value;
    if (current == null || sourceName.trim().isEmpty || amountMinor <= 0) return;

    final mainAccountId = current.accounts.isNotEmpty ? current.accounts.first.id : null;
    final income = Income(
      id: _uuid.v4(),
      userId: current.profile.id,
      sourceName: sourceName.trim(),
      expectedAmountMinor: amountMinor,
      actualAmountMinor: markReceived ? amountMinor : null,
      frequency: frequency,
      dueDate: dueDate,
      receivedAt: markReceived ? DateTime.now() : null,
      status: markReceived ? IncomeStatus.received : IncomeStatus.expected,
      accountId: mainAccountId,
      description: description?.trim().isEmpty == true ? null : description?.trim(),
    );

    final accounts = List<Account>.from(current.accounts);
    if (markReceived && accounts.isNotEmpty) {
      accounts[0] = accounts[0].copyWith(
        balanceMinor: accounts[0].balanceMinor + amountMinor,
      );
    }

    await _commit(
      current.copyWith(
        incomes: [income, ...current.incomes],
        accounts: accounts,
      ),
    );
  }

  Future<void> addExpense({
    required String title,
    required int amountMinor,
    required String categoryId,
    required ExpenseType expenseType,
    required DateTime date,
    String? description,
  }) async {
    final current = state.value;
    if (current == null || title.trim().isEmpty || amountMinor <= 0) return;

    final mainAccountId = current.accounts.isNotEmpty ? current.accounts.first.id : null;
    final expense = Expense(
      id: _uuid.v4(),
      userId: current.profile.id,
      title: title.trim(),
      amountMinor: amountMinor,
      date: date,
      categoryId: categoryId,
      accountId: mainAccountId,
      expenseType: expenseType,
      description: description?.trim().isEmpty == true ? null : description?.trim(),
    );

    final accounts = List<Account>.from(current.accounts);
    if (accounts.isNotEmpty) {
      accounts[0] = accounts[0].copyWith(
        balanceMinor: accounts[0].balanceMinor - amountMinor,
      );
    }

    await _commit(
      current.copyWith(
        expenses: [expense, ...current.expenses],
        accounts: accounts,
      ),
    );
  }

  Future<void> addObligation({
    required String name,
    required int amountMinor,
    required RecurrenceFrequency frequency,
    required DateTime dueDate,
    required String categoryId,
    bool isVariableAmount = false,
    int reminderDaysBefore = 3,
  }) async {
    final current = state.value;
    if (current == null || name.trim().isEmpty || amountMinor <= 0) return;

    final base = Obligation(
      id: _uuid.v4(),
      userId: current.profile.id,
      name: name.trim(),
      estimatedAmountMinor: amountMinor,
      isVariableAmount: isVariableAmount,
      frequency: frequency,
      dueDate: dueDate,
      categoryId: categoryId,
      reminderDaysBefore: reminderDaysBefore.clamp(0, 30),
    );
    final refreshed = base.copyWith(
      status: ObligationStatusEngine.computeStatus(
        obligation: base,
        today: DateTime.now(),
      ),
    );

    await _commit(
      current.copyWith(
        obligations: [...current.obligations, refreshed]
          ..sort((a, b) => a.dueDate.compareTo(b.dueDate)),
      ),
    );
  }

  /// Pays an obligation and creates a 1:1 linked Expense + Payment so it is never double-counted.
  Future<void> payObligation({
    required String obligationId,
    required int amountMinor,
    required String method,
  }) async {
    final current = state.value;
    if (current == null || amountMinor <= 0) return;

    final idx = current.obligations.indexWhere((o) => o.id == obligationId);
    if (idx == -1) return;
    final ob = current.obligations[idx];
    if (ob.status == ObligationStatus.paid) return;

    final expenseId = _uuid.v4();
    final paymentId = _uuid.v4();
    final now = DateTime.now();
    final mainAccountId = current.accounts.isNotEmpty ? current.accounts.first.id : null;

    final expense = Expense(
      id: expenseId,
      userId: current.profile.id,
      title: 'Pago: ${ob.name}',
      amountMinor: amountMinor,
      date: now,
      categoryId: ob.categoryId,
      accountId: mainAccountId,
      expenseType: ExpenseType.recurring,
      linkedObligationId: ob.id,
      linkedPaymentId: paymentId,
    );

    final payment = Payment(
      id: paymentId,
      userId: current.profile.id,
      obligationId: ob.id,
      amountMinor: amountMinor,
      paidAt: now,
      method: method,
      accountId: mainAccountId,
      linkedExpenseId: expenseId,
    );

    final obligations = List<Obligation>.from(current.obligations);
    obligations[idx] = ob.copyWith(
      actualAmountMinor: amountMinor,
      status: ObligationStatus.paid,
    );

    final accounts = List<Account>.from(current.accounts);
    if (accounts.isNotEmpty) {
      accounts[0] = accounts[0].copyWith(
        balanceMinor: accounts[0].balanceMinor - amountMinor,
      );
    }

    await _commit(
      current.copyWith(
        obligations: obligations,
        payments: [payment, ...current.payments],
        expenses: [expense, ...current.expenses],
        accounts: accounts,
      ),
    );
  }

  Future<void> addSavingsGoal({
    required String name,
    required int targetMinor,
    int initialMinor = 0,
    int scheduledContributionMinor = 0,
    GoalPriority priority = GoalPriority.medium,
    bool isEmergencyFund = false,
    String? description,
  }) async {
    final current = state.value;
    if (current == null) return;

    final goal = SavingsGoal(
      id: _uuid.v4(),
      userId: current.profile.id,
      name: name.trim(),
      description: description?.trim().isEmpty == true ? null : description?.trim(),
      targetMinor: targetMinor,
      currentMinor: initialMinor,
      priority: priority,
      scheduledContributionMinor: scheduledContributionMinor,
      isEmergencyFund: isEmergencyFund,
    );

    await _commit(
      current.copyWith(
        savingsGoals: [...current.savingsGoals, goal],
      ),
    );
  }

  Future<void> recordSavingsTransaction({
    required String goalId,
    required SavingsTransactionType type,
    required int amountMinor,
    String? reason,
  }) async {
    final current = state.value;
    if (current == null || amountMinor <= 0) return;

    final idx = current.savingsGoals.indexWhere((g) => g.id == goalId);
    if (idx == -1) return;
    final goal = current.savingsGoals[idx];
    final nextAmount = type == SavingsTransactionType.deposit
        ? goal.currentMinor + amountMinor
        : (goal.currentMinor - amountMinor).clamp(0, goal.currentMinor);

    final goals = List<SavingsGoal>.from(current.savingsGoals);
    goals[idx] = goal.copyWith(currentMinor: nextAmount);

    final tx = SavingsTransaction(
      id: _uuid.v4(),
      userId: current.profile.id,
      goalId: goalId,
      type: type,
      amountMinor: amountMinor,
      date: DateTime.now(),
      reason: reason?.trim().isEmpty == true ? null : reason?.trim(),
    );

    await _commit(
      current.copyWith(
        savingsGoals: goals,
        savingsTransactions: [tx, ...current.savingsTransactions],
      ),
    );
  }

  Future<void> addAccount({
    required String name,
    required AccountType type,
    required int balanceMinor,
    bool includeInAvailable = true,
  }) async {
    final current = state.value;
    if (current == null || name.trim().isEmpty) return;
    final account = Account(
      id: _uuid.v4(),
      userId: current.profile.id,
      name: name.trim(),
      type: type,
      balanceMinor: balanceMinor,
      currency: current.profile.currency,
      includeInAvailable: includeInAvailable,
    );
    await _commit(current.copyWith(accounts: [...current.accounts, account]));
  }

  Future<void> toggleAccountInAvailable(String accountId) async {
    final current = state.value;
    if (current == null) return;
    final accounts = current.accounts.map((a) {
      if (a.id != accountId) return a;
      return a.copyWith(includeInAvailable: !a.includeInAvailable);
    }).toList();
    await _commit(current.copyWith(accounts: accounts));
  }

  Future<void> updateAccountBalance({
    required String accountId,
    required int newBalanceMinor,
  }) async {
    final current = state.value;
    if (current == null) return;
    final accounts = current.accounts.map((a) {
      if (a.id != accountId) return a;
      return a.copyWith(balanceMinor: newBalanceMinor);
    }).toList();
    await _commit(current.copyWith(accounts: accounts));
  }

  Future<void> markIncomeReceived(String incomeId, {int? actualAmountMinor}) async {
    final current = state.value;
    if (current == null) return;
    final idx = current.incomes.indexWhere((i) => i.id == incomeId);
    if (idx == -1) return;
    final inc = current.incomes[idx];
    if (inc.status == IncomeStatus.received) return;

    final receivedAmount = actualAmountMinor ?? inc.expectedAmountMinor;
    final incomes = List<Income>.from(current.incomes);
    incomes[idx] = inc.copyWith(
      status: IncomeStatus.received,
      actualAmountMinor: receivedAmount,
      receivedAt: DateTime.now(),
    );

    final accounts = List<Account>.from(current.accounts);
    final accIdx = inc.accountId != null
        ? accounts.indexWhere((a) => a.id == inc.accountId)
        : (accounts.isNotEmpty ? 0 : -1);
    if (accIdx != -1) {
      accounts[accIdx] = accounts[accIdx].copyWith(
        balanceMinor: accounts[accIdx].balanceMinor + receivedAmount,
      );
    }

    await _commit(current.copyWith(incomes: incomes, accounts: accounts));
  }

  Future<void> deleteIncome(String incomeId) async {
    final current = state.value;
    if (current == null) return;
    final inc = current.incomes.where((i) => i.id == incomeId).firstOrNull;
    if (inc == null) return;

    final accounts = List<Account>.from(current.accounts);
    if (inc.status == IncomeStatus.received) {
      final accIdx = inc.accountId != null
          ? accounts.indexWhere((a) => a.id == inc.accountId)
          : (accounts.isNotEmpty ? 0 : -1);
      if (accIdx != -1) {
        accounts[accIdx] = accounts[accIdx].copyWith(
          balanceMinor: accounts[accIdx].balanceMinor - inc.effectiveAmountMinor,
        );
      }
    }

    await _commit(
      current.copyWith(
        incomes: current.incomes.where((i) => i.id != incomeId).toList(),
        accounts: accounts,
      ),
    );
  }

  /// Deletes an expense, restores the linked account balance, and reopens any linked obligation.
  Future<void> deleteExpense(String expenseId) async {
    final current = state.value;
    if (current == null) return;
    final exp = current.expenses.where((e) => e.id == expenseId).firstOrNull;
    if (exp == null) return;

    final accounts = List<Account>.from(current.accounts);
    final accIdx = exp.accountId != null
        ? accounts.indexWhere((a) => a.id == exp.accountId)
        : (accounts.isNotEmpty ? 0 : -1);
    if (accIdx != -1) {
      accounts[accIdx] = accounts[accIdx].copyWith(
        balanceMinor: accounts[accIdx].balanceMinor + exp.amountMinor,
      );
    }

    final payments = current.payments
        .where((p) => p.linkedExpenseId != expenseId && p.id != exp.linkedPaymentId)
        .toList();

    final obligations = current.obligations.map((o) {
      if (exp.linkedObligationId != null && o.id == exp.linkedObligationId) {
        final reopened = o.copyWith(status: ObligationStatus.pending);
        return reopened.copyWith(
          status: ObligationStatusEngine.computeStatus(
            obligation: reopened,
            today: DateTime.now(),
          ),
        );
      }
      return o;
    }).toList();

    await _commit(
      current.copyWith(
        expenses: current.expenses.where((e) => e.id != expenseId).toList(),
        accounts: accounts,
        payments: payments,
        obligations: obligations,
      ),
    );
  }

  Future<void> deleteObligation(String obligationId) async {
    final current = state.value;
    if (current == null) return;
    await _commit(
      current.copyWith(
        obligations: current.obligations.where((o) => o.id != obligationId).toList(),
      ),
    );
  }

  Future<void> upsertBudget({
    required String categoryId,
    required int limitMinor,
    required BudgetPeriodType periodType,
  }) async {
    final current = state.value;
    if (current == null || limitMinor <= 0) return;

    final now = DateTime.now();
    final period = periodType == BudgetPeriodType.biweekly
        ? DatePeriods.biweeklyFor(now)
        : DatePeriods.monthFor(now);

    final existingIdx = current.budgets.indexWhere(
      (b) => b.categoryId == categoryId && b.periodType == periodType,
    );

    final budgets = List<Budget>.from(current.budgets);
    if (existingIdx != -1) {
      final old = budgets[existingIdx];
      budgets[existingIdx] = Budget(
        id: old.id,
        userId: old.userId,
        periodType: periodType,
        periodStart: period.start,
        periodEnd: period.end,
        categoryId: categoryId,
        limitMinor: limitMinor,
        recoveryAdjustmentMinor: old.recoveryAdjustmentMinor,
      );
    } else {
      budgets.add(
        Budget(
          id: _uuid.v4(),
          userId: current.profile.id,
          periodType: periodType,
          periodStart: period.start,
          periodEnd: period.end,
          categoryId: categoryId,
          limitMinor: limitMinor,
        ),
      );
    }

    await _commit(current.copyWith(budgets: budgets));
  }

  Future<void> deleteBudget(String budgetId) async {
    final current = state.value;
    if (current == null) return;
    await _commit(
      current.copyWith(
        budgets: current.budgets.where((b) => b.id != budgetId).toList(),
      ),
    );
  }

  Future<void> addCustomCategory({
    required String name,
    int colorValue = 0xFF00D69A,
  }) async {
    final current = state.value;
    if (current == null || name.trim().isEmpty) return;
    final category = FinanceCategory(
      id: _uuid.v4(),
      userId: current.profile.id,
      name: name.trim(),
      iconName: 'label',
      colorValue: colorValue,
      isDefault: false,
    );
    await _commit(current.copyWith(categories: [...current.categories, category]));
  }

  /// Returns `false` if the category is default or has associated movements.
  Future<bool> deleteCustomCategory(String categoryId) async {
    final current = state.value;
    if (current == null) return false;
    final cat = current.categories.where((c) => c.id == categoryId).firstOrNull;
    if (cat == null || cat.isDefault) return false;

    final hasMovements = current.expenses.any((e) => e.categoryId == categoryId) ||
        current.obligations.any((o) => o.categoryId == categoryId) ||
        current.budgets.any((b) => b.categoryId == categoryId);
    if (hasMovements) return false;

    await _commit(
      current.copyWith(
        categories: current.categories.where((c) => c.id != categoryId).toList(),
      ),
    );
    return true;
  }

  Future<void> addSubscription({
    required String name,
    required int amountMinor,
    required RecurrenceFrequency frequency,
    required DateTime nextRenewalDate,
    String categoryId = 'cat_entertainment',
    String paymentMethod = 'Tarjeta',
  }) async {
    final current = state.value;
    if (current == null || name.trim().isEmpty || amountMinor <= 0) return;

    final sub = Subscription(
      id: _uuid.v4(),
      userId: current.profile.id,
      name: name.trim(),
      amountMinor: amountMinor,
      frequency: frequency,
      nextRenewalDate: nextRenewalDate,
      categoryId: categoryId,
      paymentMethod: paymentMethod,
    );
    await _commit(current.copyWith(subscriptions: [...current.subscriptions, sub]));
  }

  Future<void> toggleSubscriptionActive(String subscriptionId) async {
    final current = state.value;
    if (current == null) return;
    final subs = current.subscriptions.map((s) {
      if (s.id != subscriptionId) return s;
      return s.copyWith(isActive: !s.isActive);
    }).toList();
    await _commit(current.copyWith(subscriptions: subs));
  }

  Future<void> deleteSubscription(String subscriptionId) async {
    final current = state.value;
    if (current == null) return;
    await _commit(
      current.copyWith(
        subscriptions:
            current.subscriptions.where((s) => s.id != subscriptionId).toList(),
      ),
    );
  }
}

final financeControllerProvider =
    AsyncNotifierProvider<FinanceController, FinanceSnapshot>(FinanceController.new);

final availableMoneyProvider = Provider<AvailableMoneyBreakdown?>((ref) {
  final snapshot = ref.watch(financeControllerProvider).value;
  if (snapshot == null) return null;
  return AvailableMoneyCalculator.calculate(
    accounts: snapshot.accounts,
    obligations: snapshot.obligations,
    payments: snapshot.payments,
    expenses: snapshot.expenses,
    savingsGoals: snapshot.savingsGoals,
    currency: snapshot.profile.currency,
  );
});

final currentDistributionProvider = Provider<IncomeDistributionPlan?>((ref) {
  final snapshot = ref.watch(financeControllerProvider).value;
  if (snapshot == null) return null;

  final now = DateTime.now();
  final currentBiweekly = DatePeriods.biweeklyFor(now);
  final nextBiweekly = DatePeriods.nextBiweekly(currentBiweekly);
  final currency = snapshot.profile.currency;

  final incomeInPeriodMinor = snapshot.incomes
      .where((i) => currentBiweekly.contains(i.dueDate) || (i.receivedAt != null && currentBiweekly.contains(i.receivedAt!)))
      .fold<int>(0, (sum, i) => sum + i.effectiveAmountMinor);

  final scheduledSavingsMinor = snapshot.savingsGoals
      .fold<int>(0, (sum, g) => sum + g.scheduledContributionMinor);

  final variableBudgets = <String, Money>{};
  for (final budget in snapshot.budgets) {
    final cat = snapshot.categories.where((c) => c.id == budget.categoryId).firstOrNull;
    if (cat != null) {
      variableBudgets[cat.name] = Money(budget.effectiveLimitMinor, currency);
    }
  }

  return IncomeDistributionEngine.distribute(
    incomeAmount: Money(incomeInPeriodMinor, currency),
    incomeDate: currentBiweekly.start,
    nextIncomeDate: nextBiweekly.start,
    obligations: snapshot.obligations,
    payments: snapshot.payments,
    expenses: snapshot.expenses,
    variableBudgets: variableBudgets,
    scheduledSavings: Money(scheduledSavingsMinor, currency),
    currency: currency,
  );
});

final liveAlertsProvider = Provider<List<ScheduledReminder>>((ref) {
  final snapshot = ref.watch(financeControllerProvider).value;
  if (snapshot == null) return const [];
  return ReminderPlanner.buildLiveAlerts(
    obligations: snapshot.obligations,
    subscriptions: snapshot.subscriptions,
    budgets: snapshot.budgets,
    expenses: snapshot.expenses,
    categories: snapshot.categories,
    preferences: snapshot.profile.notificationPreferences,
    today: DateTime.now(),
    currency: snapshot.profile.currency,
  );
});
