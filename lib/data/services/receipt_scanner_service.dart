import 'package:equatable/equatable.dart';

import '../../core/money/currency.dart';
import '../../core/money/money.dart';
import '../../core/utils/date_periods.dart';

final class ParsedReceipt extends Equatable {
  const ParsedReceipt({
    this.merchant,
    this.total,
    this.date,
    required this.rawText,
  });

  final String? merchant;
  final Money? total;
  final DateTime? date;
  final String rawText;

  @override
  List<Object?> get props => [merchant, total, date, rawText];
}

/// Contract for extracting text from photos, screenshots, or PDFs.
///
/// On Android/iOS, back this with `google_mlkit_text_recognition`.
abstract interface class ReceiptScannerService {
  Future<ParsedReceipt> scanImagePath(String filePath, {CurrencyCode currency = CurrencyCode.crc});
}

/// Pure Dart parser that extracts merchant, total amount, and date from OCR text.
abstract final class ReceiptTextParser {
  static const int _maxInputLength = 50000;

  static final RegExp _amountRegex = RegExp(
    r'(?:total|monto|pagado|pagar)?[^\d₡\$]{0,8}[₡\$]?\s*(\d{1,3}(?:[.,]\d{3})+(?:[.,]\d{2})?|\d+(?:[.,]\d{2})?)(?!\d)',
    caseSensitive: false,
  );
  static final RegExp _dateRegex = RegExp(r'(\d{1,2})[/-](\d{1,2})[/-](\d{2,4})');

  static ParsedReceipt parse(String rawText, {CurrencyCode currency = CurrencyCode.crc}) {
    final bounded = rawText.length > _maxInputLength
        ? rawText.substring(0, _maxInputLength)
        : rawText;

    final lines = bounded
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    final merchant = lines.isNotEmpty ? lines.first : null;

    Money? total;
    // Prefer lines containing "total"
    for (final line in lines.reversed) {
      if (line.toLowerCase().contains('total')) {
        final match = _amountRegex.firstMatch(line);
        if (match != null) {
          total = Money.tryParse(match.group(1)!, currency);
          if (total != null && total.isPositive) break;
        }
      }
    }
    if (total == null) {
      for (final match in _amountRegex.allMatches(bounded)) {
        final candidate = Money.tryParse(match.group(1)!, currency);
        if (candidate != null && (total == null || candidate.minorUnits > total.minorUnits)) {
          total = candidate;
        }
      }
    }

    DateTime? date;
    final dateMatch = _dateRegex.firstMatch(bounded);
    if (dateMatch != null) {
      final d = int.tryParse(dateMatch.group(1)!);
      final m = int.tryParse(dateMatch.group(2)!);
      var y = int.tryParse(dateMatch.group(3)!);
      if (d != null && m != null && y != null) {
        if (y < 100) y += 2000;
        if (m >= 1 && m <= 12 && d >= 1 && d <= DatePeriods.daysInMonth(y, m)) {
          date = DateTime(y, m, d);
        }
      }
    }

    return ParsedReceipt(
      merchant: merchant,
      total: total,
      date: date,
      rawText: bounded,
    );
  }
}
