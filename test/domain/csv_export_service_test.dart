import 'package:flutter_test/flutter_test.dart';
import 'package:moneva/data/repositories/finance_repository.dart';
import 'package:moneva/domain/entities/entities.dart';
import 'package:moneva/domain/services/csv_export_service.dart';

void main() {
  test('exportAllMovements emits RFC 4180 CSV with escaped commas and quotes', () {
    final snapshot = FinanceSnapshot.initial('u1').copyWith(
      expenses: [
        Expense(
          id: 'e1',
          userId: 'u1',
          title: 'Super, "Oferta"',
          amountMinor: 1500000,
          date: DateTime(2026, 12, 20),
          categoryId: 'cat_food',
          description: 'Compra semanal',
        ),
      ],
      subscriptions: [
        Subscription(
          id: 's1',
          userId: 'u1',
          name: 'Streaming',
          amountMinor: 500000,
          frequency: RecurrenceFrequency.monthly,
          nextRenewalDate: DateTime(2027, 1, 15),
          categoryId: 'cat_entertainment',
        ),
      ],
    );

    final csv = CsvExportService.exportAllMovements(snapshot);
    final lines = csv.trim().split('\n');
    expect(lines.first, 'Tipo,Fecha,Concepto,Categoría,Estado,Monto,Detalle');
    expect(lines[1], contains('"Super, ""Oferta"""'));
    expect(lines[1], contains('Alimentación'));
    expect(lines[1], contains('-₡15.000'));
    expect(lines[2], contains('Suscripción'));
    expect(lines[2], contains('Activa'));
  });
}
