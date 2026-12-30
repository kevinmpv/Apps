import 'package:flutter_test/flutter_test.dart';
import 'package:moneva/core/money/money.dart';
import 'package:moneva/data/services/receipt_scanner_service.dart';

void main() {
  test('ReceiptTextParser extracts merchant, total, and date from Costa Rica receipt text', () {
    const raw = '''
SUPERMERCADO CENTRAL S.A.
Cedula: 3-101-123456
Fecha: 20/12/2026
Leche           ₡1.200
Arroz           ₡2.500
Subtotal        ₡3.700
IVA             ₡481
TOTAL           ₡4.181,00
''';

    final parsed = ReceiptTextParser.parse(raw);
    expect(parsed.merchant, 'SUPERMERCADO CENTRAL S.A.');
    expect(parsed.total, const Money(418100));
    expect(parsed.date, DateTime(2026, 12, 20));
  });
}
