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
  testWidgets('MONEVA shows onboarding on first launch and enters main shell', (tester) async {
    final repo = _InMemoryFinanceRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [financeRepositoryProvider.overrideWithValue(repo)],
        child: const MonevaApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('MONEVA'), findsOneWidget);
    expect(find.text('Continuar'), findsOneWidget);

    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(find.text('Comenzar'), findsOneWidget);

    await tester.tap(find.text('Comenzar'));
    await tester.pumpAndSettle();

    expect(find.text('Dinero realmente disponible'), findsOneWidget);
    expect(find.text('Inicio'), findsOneWidget);
    expect(find.text('Plan'), findsOneWidget);
    expect(find.text('Registrar'), findsOneWidget);
    expect(find.text('Ahorro'), findsOneWidget);
    expect(find.text('Análisis'), findsOneWidget);
  });
}
