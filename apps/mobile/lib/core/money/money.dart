/// Money is an integer number of minor units: USD cents, KHR whole riel.
/// Never use double for money, and never add different currencies.
enum Currency {
  usd(minorDigits: 2, symbol: r'$'),
  khr(minorDigits: 0, symbol: '៛');

  const Currency({required this.minorDigits, required this.symbol});
  final int minorDigits;
  final String symbol;

  static Currency fromCode(String code) => switch (code) {
    'USD' => Currency.usd,
    'KHR' => Currency.khr,
    _ => throw ArgumentError.value(code, 'code', 'Unsupported currency'),
  };

  String get code => name.toUpperCase();
}

class Money {
  const Money(this.minor, this.currency);
  final int minor;
  final Currency currency;

  Money operator +(Money other) {
    if (other.currency != currency) {
      throw ArgumentError('Cannot add ${other.currency.code} to ${currency.code}');
    }
    return Money(minor + other.minor, currency);
  }

  /// "$1,234.56" or "12,000 ៛"; `khmerDigits` renders ០-៩.
  String format({bool khmerDigits = false}) {
    final digits = currency.minorDigits;
    final abs = minor.abs().toString().padLeft(digits + 1, '0');
    final whole = digits == 0 ? abs : abs.substring(0, abs.length - digits);
    final grouped = whole.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
    final sign = minor < 0 ? '-' : '';
    final text = currency == Currency.usd
        ? '$sign\$$grouped.${abs.substring(abs.length - digits)}'
        : '$sign$grouped ${currency.symbol}';
    return khmerDigits ? toKhmerDigits(text) : text;
  }

  /// Parses user input ("12000", "១២,០០០", "2.5") into minor units; null if invalid, zero/negative or too precise.
  /// Integer arithmetic only: "2.50" USD -> 250.
  static int? parseMinor(String input, Currency currency) {
    final s = fromKhmerDigits(input).replaceAll(RegExp(r'[,\s]'), '');
    final m = RegExp(r'^(\d{1,13})(?:\.(\d+))?$').firstMatch(s);
    if (m == null) return null;
    final frac = m[2] ?? '';
    if (frac.length > currency.minorDigits) return null;
    final minor = int.parse(m[1]! + frac.padRight(currency.minorDigits, '0'));
    return minor > 0 ? minor : null;
  }

  @override
  bool operator ==(Object other) => other is Money && other.minor == minor && other.currency == currency;

  @override
  int get hashCode => Object.hash(minor, currency);
}

const _khmerDigits = '០១២៣៤៥៦៧៨៩';

String toKhmerDigits(String input) => input.replaceAllMapped(RegExp(r'[0-9]'), (m) => _khmerDigits[int.parse(m[0]!)]);

String fromKhmerDigits(String input) =>
    input.replaceAllMapped(RegExp('[០-៩]'), (m) => '${_khmerDigits.indexOf(m[0]!)}');
