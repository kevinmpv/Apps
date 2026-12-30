import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moneva/app.dart';
import 'package:moneva/data/repositories/finance_repository.dart';
import 'package:moneva/features/shared/finance_controller.dart';

class _InMemoryFinanceRepository implements FinanceRepository {
  FinanceSnapshot? _store;

  @override
  Future<FinanceSnapshot> load(String userId) async {
    return _store ?? FinanceSnapshot.initial(userId);
  }

  @override
  Future<void> save(FinanceSnapshot snapshot) async {
    _store = snapshot;
  }

  @override
  Future<void> clear(String userId) async {
    _store = null;
  }
}

void main() {
  testWidgets('MONEVA 5-step guided onboarding persists incomes, obligations, and shows live Dashboard', (tester) async {
    final repo = _InMemoryFinanceRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [financeRepositoryProvider.overrideWithValue(repo)],
        child: const MonevaApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Step 1: Profile & currency
    expect(find.text('MONEVA'), findsOneWidget);
    expect(find.text('Paso 1 de 5'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Kevin');
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    // Step 2: Balance
    expect(find.text('Paso 2 de 5'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '300000');
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    // Step 3: Incomes
    expect(find.text('Paso 3 de 5'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(1), '250000');
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    // Step 4: Obligations (using quick template "Electricidad")
    expect(find.text('Paso 4 de 5'), findsOneWidget);
    await tester.tap(find.text('Electricidad'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(1), '25000');
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    // Step 5: Summary & finish
    expect(find.text('Paso 5 de 5'), findsOneWidget);
    expect(find.text('Vista previa de tu plan'), findsOneWidget);
    expect(find.text('₡275.000'), findsOneWidget); // 300k - 25k obligation
    await tester.tap(find.text('Finalizar y ver mi plan'));
    await tester.pumpAndSettle();

    // Lands on Dashboard with live personalized data
    expect(find.text('Hola, Kevin'), findsOneWidget);
    expect(find.text('Dinero realmente disponible'), findsOneWidget);
    expect(find.text('Electricidad'), findsOneWidget);
    expect(find.text('Inicio'), findsOneWidget);
    expect(find.text('Plan'), findsOneWidget);
    expect(find.text('Registrar'), findsOneWidget);
    expect(find.text('Ahorro'), findsOneWidget);
    expect(find.text('Análisis'), findsOneWidget);
  });
}
