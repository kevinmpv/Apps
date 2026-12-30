import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/repositories/finance_repository.dart';
import 'data/repositories/firestore_finance_repository.dart';
import 'data/repositories/local_finance_repository.dart';
import 'data/services/firebase_bootstrap.dart';
import 'features/shared/finance_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final localRepo = LocalFinanceRepository(prefs);

  final firebaseReady = await FirebaseBootstrap.tryInitialize();
  final FinanceRepository repository = (firebaseReady && FirebaseBootstrap.firestore != null)
      ? FirestoreFinanceRepository(
          firestore: FirebaseBootstrap.firestore!,
          auth: FirebaseBootstrap.auth,
          fallback: localRepo,
        )
      : localRepo;

  runApp(
    ProviderScope(
      overrides: [
        financeRepositoryProvider.overrideWithValue(repository),
      ],
      child: const MonevaApp(),
    ),
  );
}
