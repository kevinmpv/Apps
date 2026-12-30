import '../../core/money/money.dart';
import '../../data/repositories/finance_repository.dart';

/// Generates RFC 4180 CSV reports from a [FinanceSnapshot] without external native dependencies.
abstract final class CsvExportService {
  static String exportAllMovements(FinanceSnapshot snapshot) {
    final currency = snapshot.profile.currency;
    final categoryNames = {
      for (final c in snapshot.categories) c.id: c.name,
    };

    final buffer = StringBuffer();
    buffer.writeln('Tipo,Fecha,Concepto,Categoría,Estado,Monto,Detalle');

    for (final inc in snapshot.incomes) {
      final date = inc.receivedAt ?? inc.dueDate;
      buffer.writeln(_row([
        'Ingreso',
        _fmtDate(date),
        inc.sourceName,
        'Ingresos',
        inc.status.label,
        Money(inc.effectiveAmountMinor, currency).format(),
        inc.frequency.label,
      ], rawAmountIndex: 5));
    }

    for (final exp in snapshot.expenses) {
      buffer.writeln(_row([
        'Gasto',
        _fmtDate(exp.date),
        exp.title,
        categoryNames[exp.categoryId] ?? 'Otros',
        exp.expenseType.label,
        Money(-exp.amountMinor, currency).format(),
        exp.description ?? '',
      ], rawAmountIndex: 5));
    }

    for (final ob in snapshot.obligations) {
      buffer.writeln(_row([
        'Obligación',
        _fmtDate(ob.dueDate),
        ob.name,
        categoryNames[ob.categoryId] ?? 'Servicios',
        ob.status.label,
        Money(ob.effectiveAmountMinor, currency).format(),
        ob.frequency.label,
      ], rawAmountIndex: 5));
    }

    for (final sub in snapshot.subscriptions) {
      buffer.writeln(_row([
        'Suscripción',
        _fmtDate(sub.nextRenewalDate),
        sub.name,
        categoryNames[sub.categoryId] ?? 'Entretenimiento',
        sub.isActive ? 'Activa' : 'Pausada',
        Money(sub.amountMinor, currency).format(),
        sub.frequency.label,
      ], rawAmountIndex: 5));
    }

    return buffer.toString();
  }

  static String _fmtDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static String _row(List<String> fields, {int? rawAmountIndex}) {
    return List<String>.generate(fields.length, (i) {
      final sanitizeFormula = i != rawAmountIndex;
      return _escape(fields[i], sanitizeFormula: sanitizeFormula);
    }).join(',');
  }

  static String _escape(String value, {bool sanitizeFormula = true}) {
    var safe = value;
    if (sanitizeFormula && safe.isNotEmpty) {
      final first = safe[0];
      if (first == '=' ||
          first == '+' ||
          first == '-' ||
          first == '@' ||
          first == '\t' ||
          first == '\r') {
        safe = "'$safe";
      }
    }
    if (safe.contains(',') ||
        safe.contains('"') ||
        safe.contains('\n') ||
        safe.contains('\r')) {
      return '"${safe.replaceAll('"', '""')}"';
    }
    return safe;
  }
}
