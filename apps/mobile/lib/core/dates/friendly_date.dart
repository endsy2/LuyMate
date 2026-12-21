import '../money/money.dart';

const _monthsKm = [
  'មករា',
  'កុម្ភៈ',
  'មីនា',
  'មេសា',
  'ឧសភា',
  'មិថុនា',
  'កក្កដា',
  'សីហា',
  'កញ្ញា',
  'តុលា',
  'វិច្ឆិកា',
  'ធ្នូ',
];
const _monthsEn = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// "ថ្ងៃនេះ" / "ម្សិលមិញ" / "១៩ ធ្នូ" (or "Today" / "Yesterday" / "19 Dec"), with the year only when it differs.
/// [localDate] and [today] are Asia/Phnom_Penh calendar days (YYYY-MM-DD); compared as dates, no time zones involved.
String friendlyDate(String localDate, {required String today, required bool khmer}) {
  final d = DateTime.tryParse(localDate);
  final t = DateTime.tryParse(today);
  if (d == null || t == null) return khmer ? toKhmerDigits(localDate) : localDate;
  final days = DateTime.utc(t.year, t.month, t.day).difference(DateTime.utc(d.year, d.month, d.day)).inDays;
  if (days == 0) return khmer ? 'ថ្ងៃនេះ' : 'Today';
  if (days == 1) return khmer ? 'ម្សិលមិញ' : 'Yesterday';
  final month = (khmer ? _monthsKm : _monthsEn)[d.month - 1];
  final year = d.year == t.year ? '' : ' ${d.year}';
  final text = '${d.day} $month$year';
  return khmer ? toKhmerDigits(text) : text;
}
