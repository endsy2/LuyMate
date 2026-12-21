import 'package:flutter_test/flutter_test.dart';
import 'package:luymate/core/dates/friendly_date.dart';

void main() {
  test('today, yesterday, then day and month; the year only when it differs', () {
    String km(String d) => friendlyDate(d, today: '2026-12-21', khmer: true);
    String en(String d) => friendlyDate(d, today: '2026-12-21', khmer: false);
    expect(km('2026-12-21'), 'ថ្ងៃនេះ');
    expect(km('2026-12-20'), 'ម្សិលមិញ');
    expect(km('2026-12-19'), '១៩ ធ្នូ');
    expect(km('2025-12-31'), '៣១ ធ្នូ ២០២៥');
    expect(en('2026-12-20'), 'Yesterday');
    expect(en('2026-03-01'), '1 Mar');
    expect(friendlyDate('2027-01-01', today: '2026-12-31', khmer: false), '1 Jan 2027');
    expect(friendlyDate('bad', today: '2026-12-21', khmer: true), 'bad');
  });
}
