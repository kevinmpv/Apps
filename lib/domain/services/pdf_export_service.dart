import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/money/money.dart';
import '../../data/repositories/finance_repository.dart';
import '../../domain/services/available_money_calculator.dart';

/// Generates real PDF financial summary reports from a [FinanceSnapshot].
abstract final class PdfExportService {
  static Future<Uint8List> buildFinancialReport(FinanceSnapshot snapshot) async {
    final doc = pw.Document();
    final currency = snapshot.profile.currency;
    final available = AvailableMoneyCalculator.calculate(
      accounts: snapshot.accounts,
      obligations: snapshot.obligations,
      payments: snapshot.payments,
      expenses: snapshot.expenses,
      savingsGoals: snapshot.savingsGoals,
      currency: currency,
    );

    final categoryNames = {
      for (final c in snapshot.categories) c.id: c.name,
    };

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('MONEVA — Informe Financiero',
                    style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
                pw.Text(snapshot.profile.displayName, style: const pw.TextStyle(fontSize: 12)),
              ],
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text('Resumen de disponibilidad',
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          pw.Bullet(text: 'Saldo total en cuentas: ${available.totalAccountsBalance.format()}'),
          pw.Bullet(text: 'Reservas para obligaciones: ${available.reservedObligations.format()}'),
          pw.Bullet(text: 'Metas de ahorro: ${available.savingsGoalsTotal.format()}'),
          pw.Bullet(text: 'Fondo de emergencias: ${available.emergencyFundTotal.format()}'),
          pw.Bullet(text: 'Dinero realmente disponible: ${available.availableToSpend.format()}'),
          pw.SizedBox(height: 16),
          if (snapshot.expenses.isNotEmpty) ...[
            pw.Text('Gastos registrados (${snapshot.expenses.length})',
                style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              headers: const ['Fecha', 'Concepto', 'Categoría', 'Tipo', 'Monto'],
              data: snapshot.expenses
                  .map((e) => [
                        '${e.date.day}/${e.date.month}/${e.date.year}',
                        e.title,
                        categoryNames[e.categoryId] ?? 'Otros',
                        e.expenseType.label,
                        Money(-e.amountMinor, currency).format(),
                      ])
                  .toList(),
            ),
            pw.SizedBox(height: 16),
          ],
          if (snapshot.obligations.isNotEmpty) ...[
            pw.Text('Obligaciones (${snapshot.obligations.length})',
                style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              headers: const ['Vence', 'Servicio', 'Estado', 'Monto'],
              data: snapshot.obligations
                  .map((o) => [
                        '${o.dueDate.day}/${o.dueDate.month}/${o.dueDate.year}',
                        o.name,
                        o.status.label,
                        Money(o.effectiveAmountMinor, currency).format(),
                      ])
                  .toList(),
            ),
          ],
        ],
      ),
    );

    return doc.save();
  }
}
