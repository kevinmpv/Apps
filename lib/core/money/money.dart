import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';

import 'currency.dart';

/// Immutable exact monetary value backed by integer minor units (céntimos/cents).
///
/// Prevents floating-point rounding errors across all MONEVA calculations.
final class Money extends Equatable implements Comparable<Money> {
  const Money(this.minorUnits, [this.currency = CurrencyCode.crc]);

  /// Zero amount in the given currency.
  const Money.zero([this.currency = CurrencyCode.crc]) : minorUnits = 0;

  /// Creates [Money] from major units (e.g. `Money.fromMajor(250000)` -> `₡250.000,00`).
  factory Money.fromMajor(int major, [CurrencyCode currency = CurrencyCode.crc]) {
    return Money(major * 100, currency);
  }

  static const int _maxSafeMajorUnits = 9000000000000; // 9 trillion major units

  /// Parses a user-entered string (handles `250000`, `250.000`, `250,000.50`, `250.000,50`).
  static Money? tryParse(String raw, [CurrencyCode currency = CurrencyCode.crc]) {
    if (raw.length > 32) return null;
    final cleaned = raw.trim().replaceAll(RegExp(r'[^\d.,-]'), '');
    if (cleaned.isEmpty || cleaned == '-') return null;

    final isNegative = cleaned.startsWith('-');
    final unsigned = isNegative ? cleaned.substring(1) : cleaned;
    if (unsigned.isEmpty || unsigned.contains('-')) return null;

    final lastComma = unsigned.lastIndexOf(',');
    final lastDot = unsigned.lastIndexOf('.');
    String normalized;

    if (lastComma != -1 && lastDot != -1) {
      // Both separators present: the rightmost one is the decimal separator.
      if (lastComma > lastDot) {
        normalized = unsigned.replaceAll('.', '').replaceAll(',', '.');
      } else {
        normalized = unsigned.replaceAll(',', '');
      }
    } else if (lastComma != -1) {
      final afterComma = unsigned.length - lastComma - 1;
      if (afterComma == 3 && unsigned.indexOf(',') == lastComma) {
        normalized = unsigned.replaceAll(',', '');
      } else {
        normalized = unsigned.replaceAll(',', '.');
      }
    } else if (lastDot != -1) {
      final afterDot = unsigned.length - lastDot - 1;
      if (afterDot == 3 && unsigned.indexOf('.') == lastDot) {
        normalized = unsigned.replaceAll('.', '');
      } else {
        normalized = unsigned;
      }
    } else {
      normalized = unsigned;
    }

    final parts = normalized.split('.');
    if (parts.length > 2) return null;
    final wholeStr = parts[0].isEmpty ? '0' : parts[0];
    final whole = int.tryParse(wholeStr);
    if (whole == null || whole > _maxSafeMajorUnits) return null;

    int frac = 0;
    if (parts.length == 2) {
      final rawFrac = parts[1];
      if (rawFrac.length == 1) {
        frac = (int.tryParse(rawFrac) ?? 0) * 10;
      } else if (rawFrac.length >= 2) {
        frac = int.tryParse(rawFrac.substring(0, 2)) ?? 0;
      }
    }

    final total = whole * 100 + frac;
    return Money(isNegative ? -total : total, currency);
  }

  final int minorUnits;
  final CurrencyCode currency;

  bool get isZero => minorUnits == 0;
  bool get isPositive => minorUnits > 0;
  bool get isNegative => minorUnits < 0;

  Money abs() => Money(minorUnits.abs(), currency);
  Money negated() => Money(-minorUnits, currency);

  Money operator +(Money other) {
    _assertSameCurrency(other);
    return Money(minorUnits + other.minorUnits, currency);
  }

  Money operator -(Money other) {
    _assertSameCurrency(other);
    return Money(minorUnits - other.minorUnits, currency);
  }

  Money operator *(int factor) => Money(minorUnits * factor, currency);

  /// Multiplies by a ratio expressed as numerator/denominator with half-away-from-zero rounding.
  Money scaleRatio(int numerator, int denominator) {
    assert(denominator != 0, 'Denominator cannot be zero');
    final product = minorUnits * numerator;
    final sign = product.isNegative ? -1 : 1;
    final absProduct = product.abs();
    final absDen = denominator.abs();
    final quotient = (absProduct + (absDen ~/ 2)) ~/ absDen;
    return Money(sign * quotient, currency);
  }

  /// Splits this amount into [parts] equal portions, distributing any remainder céntimos
  /// to the earliest portions so the sum always equals `this`.
  List<Money> splitEqually(int parts) {
    if (parts <= 0) {
      throw ArgumentError.value(parts, 'parts', 'Must be greater than zero');
    }
    final sign = minorUnits.isNegative ? -1 : 1;
    final absTotal = minorUnits.abs();
    final base = absTotal ~/ parts;
    final remainder = absTotal % parts;
    return List<Money>.generate(parts, (index) {
      final extra = index < remainder ? 1 : 0;
      return Money(sign * (base + extra), currency);
    });
  }

  /// Formats the amount using the currency's symbol and locale grouping.
  /// Omits decimals when `minorUnits % 100 == 0` unless [alwaysShowDecimals] is true.
  String format({bool alwaysShowDecimals = false, bool showSign = false}) {
    final absMinor = minorUnits.abs();
    final hasDecimals = alwaysShowDecimals || (absMinor % 100 != 0);
    final whole = absMinor ~/ 100;
    final frac = absMinor % 100;

    final groupingSep = currency == CurrencyCode.usd ? ',' : '.';
    final decimalSep = currency == CurrencyCode.usd ? '.' : ',';
    final wholeFormatted = _groupDigits(whole.toString(), groupingSep);
    final prefix = isNegative
        ? '-'
        : (showSign && isPositive ? '+' : '');

    if (hasDecimals) {
      final fracFormatted = frac.toString().padLeft(2, '0');
      return '$prefix${currency.symbol}$wholeFormatted$decimalSep$fracFormatted';
    }
    return '$prefix${currency.symbol}$wholeFormatted';
  }

  /// Formats a short readable string for chart axes (e.g. `₡250k`).
  String formatCompact() {
    final absMajor = minorUnits.abs() / 100;
    final prefix = isNegative ? '-' : '';
    if (absMajor >= 1000000) {
      return '$prefix${currency.symbol}${NumberFormat('0.#').format(absMajor / 1000000)}M';
    }
    if (absMajor >= 1000) {
      return '$prefix${currency.symbol}${NumberFormat('0.#').format(absMajor / 1000)}k';
    }
    return format();
  }

  static String _groupDigits(String digits, String separator) {
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      buffer.write(digits[i]);
      if (remaining > 1 && remaining % 3 == 1) {
        buffer.write(separator);
      }
    }
    return buffer.toString();
  }

  void _assertSameCurrency(Money other) {
    if (currency != other.currency) {
      throw ArgumentError(
        'Cannot operate on different currencies: ${currency.code} vs ${other.currency.code}',
      );
    }
  }

  @override
  int compareTo(Money other) {
    _assertSameCurrency(other);
    return minorUnits.compareTo(other.minorUnits);
  }

  @override
  List<Object?> get props => [minorUnits, currency];

  @override
  String toString() => format();
}
