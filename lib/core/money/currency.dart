/// Supported currency codes for MONEVA.
enum CurrencyCode {
  crc(code: 'CRC', symbol: '₡', locale: 'es_CR', decimals: 2, name: 'Colón costarricense'),
  usd(code: 'USD', symbol: '\$', locale: 'en_US', decimals: 2, name: 'Dólar estadounidense'),
  eur(code: 'EUR', symbol: '€', locale: 'es_ES', decimals: 2, name: 'Euro');

  const CurrencyCode({
    required this.code,
    required this.symbol,
    required this.locale,
    required this.decimals,
    required this.name,
  });

  final String code;
  final String symbol;
  final String locale;
  final int decimals;
  final String name;

  static CurrencyCode fromCode(String code) {
    return CurrencyCode.values.firstWhere(
      (c) => c.code.toUpperCase() == code.toUpperCase(),
      orElse: () => CurrencyCode.crc,
    );
  }
}
