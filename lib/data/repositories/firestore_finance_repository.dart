import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../domain/entities/entities.dart';
import 'finance_repository.dart';

/// Structured error metadata surfaced on Firestore permission failures.
final class FirestoreErrorInfo {
  const FirestoreErrorInfo({
    required this.error,
    required this.operationType,
    required this.path,
    this.userId,
    this.email,
  });

  final String error;
  final String operationType;
  final String path;
  final String? userId;
  final String? email;

  Map<String, dynamic> toJson() => {
        'error': error,
        'operationType': operationType,
        'path': path,
        'authInfo': {
          'userId': userId,
          'email': email,
        },
      };

  @override
  String toString() => jsonEncode(toJson());
}

/// Cloud Firestore implementation targeting MONEVA's named database (`moneva-db`).
///
/// Strictly isolates all documents under `users/{userId}` and keeps `id`/`userId`
/// consistent with `firestore.rules`.
class FirestoreFinanceRepository implements FinanceRepository {
  FirestoreFinanceRepository({
    required FirebaseFirestore firestore,
    FirebaseAuth? auth,
    this.fallback,
  })  : _firestore = firestore,
        _auth = auth;

  final FirebaseFirestore _firestore;
  final FirebaseAuth? _auth;
  final FinanceRepository? fallback;

  DocumentReference<Map<String, dynamic>> _userDoc(String userId) =>
      _firestore.collection('users').doc(userId);

  CollectionReference<Map<String, dynamic>> _col(String userId, String name) =>
      _userDoc(userId).collection(name);

  void _logError(Object error, String op, String path) {
    final user = _auth?.currentUser;
    final info = FirestoreErrorInfo(
      error: error.toString(),
      operationType: op,
      path: path,
      userId: user?.uid,
      email: user?.email,
    );
    debugPrint('FirestoreErrorInfo: $info');
  }

  @override
  Future<FinanceSnapshot> load(String userId) async {
    try {
      final profileSnap = await _userDoc(userId).get();
      if (!profileSnap.exists || profileSnap.data() == null) {
        final local = fallback != null
            ? await fallback!.load(userId)
            : FinanceSnapshot.initial(userId);
        return local.copyWith(
          profile: UserProfile.fromJson({
            ...local.profile.toJson(),
            'id': userId,
          }),
        );
      }

      final profile = UserProfile.fromJson({
        ...profileSnap.data()!,
        'id': userId,
      });

      final results = await Future.wait([
        _col(userId, 'accounts').get(),
        _col(userId, 'categories').get(),
        _col(userId, 'incomes').get(),
        _col(userId, 'expenses').get(),
        _col(userId, 'obligations').get(),
        _col(userId, 'payments').get(),
        _col(userId, 'budgets').get(),
        _col(userId, 'allocations').get(),
        _col(userId, 'savingsGoals').get(),
        _col(userId, 'savingsTransactions').get(),
        _col(userId, 'subscriptions').get(),
      ]);

      return FinanceSnapshot(
        profile: profile,
        accounts: results[0].docs.map((d) => Account.fromJson(d.data())).toList(),
        categories: results[1].docs.isEmpty
            ? FinanceCategory.defaultExpenseCategories(userId)
            : results[1].docs.map((d) => FinanceCategory.fromJson(d.data())).toList(),
        incomes: results[2].docs.map((d) => Income.fromJson(d.data())).toList(),
        expenses: results[3].docs.map((d) => Expense.fromJson(d.data())).toList(),
        obligations: results[4].docs.map((d) => Obligation.fromJson(d.data())).toList(),
        payments: results[5].docs.map((d) => Payment.fromJson(d.data())).toList(),
        budgets: results[6].docs.map((d) => Budget.fromJson(d.data())).toList(),
        allocations: results[7].docs.map((d) => BudgetAllocation.fromJson(d.data())).toList(),
        savingsGoals: results[8].docs.map((d) => SavingsGoal.fromJson(d.data())).toList(),
        savingsTransactions:
            results[9].docs.map((d) => SavingsTransaction.fromJson(d.data())).toList(),
        subscriptions: results[10].docs.map((d) => Subscription.fromJson(d.data())).toList(),
      );
    } catch (e) {
      _logError(e, 'get', 'users/$userId');
      if (fallback != null) return fallback!.load(userId);
      rethrow;
    }
  }

  @override
  Future<void> save(FinanceSnapshot snapshot) async {
    final userId = snapshot.profile.id;
    // Always keep local cache updated immediately for offline resilience.
    if (fallback != null) {
      await fallback!.save(snapshot);
    }

    try {
      final batch = _firestore.batch();
      batch.set(_userDoc(userId), {
        ...snapshot.profile.toJson(),
        'id': userId,
      });

      void writeAll(String colName, List<Map<String, dynamic>> items) {
        final col = _col(userId, colName);
        for (final item in items) {
          final id = item['id'] as String?;
          if (id == null || id.isEmpty) continue;
          batch.set(col.doc(id), {
            ...item,
            'userId': userId,
          });
        }
      }

      writeAll('accounts', snapshot.accounts.map((e) => e.toJson()).toList());
      writeAll('categories', snapshot.categories.map((e) => e.toJson()).toList());
      writeAll('incomes', snapshot.incomes.map((e) => e.toJson()).toList());
      writeAll('expenses', snapshot.expenses.map((e) => e.toJson()).toList());
      writeAll('obligations', snapshot.obligations.map((e) => e.toJson()).toList());
      writeAll('payments', snapshot.payments.map((e) => e.toJson()).toList());
      writeAll('budgets', snapshot.budgets.map((e) => e.toJson()).toList());
      writeAll('allocations', snapshot.allocations.map((e) => e.toJson()).toList());
      writeAll('savingsGoals', snapshot.savingsGoals.map((e) => e.toJson()).toList());
      writeAll('savingsTransactions',
          snapshot.savingsTransactions.map((e) => e.toJson()).toList());
      writeAll('subscriptions', snapshot.subscriptions.map((e) => e.toJson()).toList());

      await batch.commit();
    } catch (e) {
      _logError(e, 'write', 'users/$userId');
    }
  }

  @override
  Future<void> clear(String userId) async {
    if (fallback != null) {
      await fallback!.clear(userId);
    }
    try {
      await _userDoc(userId).delete();
    } catch (e) {
      _logError(e, 'delete', 'users/$userId');
    }
  }
}
