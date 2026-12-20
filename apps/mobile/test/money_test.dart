import 'package:flutter_test/flutter_test.dart';
import 'package:luymate/core/money/money.dart';

void main() {
  test('formats minor units without floating point', () {
    expect(const Money(123456, Currency.usd).format(), r'$1,234.56');
    expect(const Money(5, Currency.usd).format(), r'$0.05');
    expect(const Money(12000, Currency.khr).format(), '12,000 ៛');
    expect(const Money(12000, Currency.khr).format(khmerDigits: true), '១២,០០០ ៛');
  });

  test('refuses to add different currencies', () {
    expect(const Money(200, Currency.usd) + const Money(50, Currency.usd), const Money(250, Currency.usd));
    expect(() => const Money(200, Currency.usd) + const Money(8000, Currency.khr), throwsArgumentError);
  });
}
