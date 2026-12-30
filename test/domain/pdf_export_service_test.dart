import 'package:flutter_test/flutter_test.dart';
import 'package:moneva/data/repositories/finance_repository.dart';
import 'package:moneva/domain/entities/entities.dart';
import 'package:moneva/domain/services/pdf_export_service.dart';

void main() {
  test('PdfExportService generates valid non-empty PDF bytes', () async {
    final snapshot = FinanceSnapshot.initial('u1').copyWith(
      accounts: const [
        Account(
          id: 'acc_1',
          userId: 'u1',
          name: 'Principal',
          type: AccountType.bank,
          balanceMinor: 25000000,
        ),
      ],
      expenses: [
        Expense(
          id: 'e1',
          userId: 'u1',
          title: 'Supermercado',
          amountMinor: 3500000,
          date: DateTime(2026, 12, 20),
          categoryId: 'cat_food',
        ),
      ],
    );

    final bytes = await PdfExportService.buildFinancialReport(snapshot);
    expect(bytes.length, greaterThan(500));
    // Standard PDF header "%PDF"
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });
}
