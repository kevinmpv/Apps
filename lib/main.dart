import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/repositories/local_finance_repository.dart';
import 'features/shared/finance_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final repository = LocalFinanceRepository(prefs);

  runApp(
    ProviderScope(
      overrides: [
        financeRepositoryProvider.overrideWithValue(repository),
      ],
      child: const MonevaApp(),
    ),
  );
}
