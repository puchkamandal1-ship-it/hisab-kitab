/// ₹ amount ko Indian style me likhta hai — jaise ₹1,00,000.
/// (intl package ki zaroorat nahi, taaki tool/check.dart bhi chal jaye.)
String money(num value) {
  final negative = value < 0;
  final rounded = value.abs().round();
  final digits = rounded.toString();
  if (digits.length <= 3) {
    return '${negative ? '−' : ''}₹$digits';
  }
  final last3 = digits.substring(digits.length - 3);
  var rest = digits.substring(0, digits.length - 3);
  final parts = <String>[];
  while (rest.length > 2) {
    parts.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) parts.insert(0, rest);
  return '${negative ? '−' : ''}₹${parts.join(',')},$last3';
}

/// Decimal wala paisa (jaise ₹45.50) — bill lines ke liye.
String moneyDec(num value) {
  final r = value.toDouble();
  if (r == r.roundToDouble()) return money(r);
  final fixed = r.abs().toStringAsFixed(2);
  return '${r < 0 ? '−' : ''}₹$fixed';
}

/// App ka version. Naya release banate waqt pubspec.yaml ke
/// `version:` aur `lib/format.dart` ka kAppVersion dono badal dein.
const String kAppVersion = '1.0.0';

/// "12 Aug" jaisa chhota din naam, report chart ke liye.
String dayShort(DateTime d) => '${d.day} ${_months[d.month - 1]}';

const List<String> _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

const List<String> _weekdays = [
  'Som',
  'Mangal',
  'Budh',
  'Guru',
  'Shukra',
  'Shani',
  'Ravi',
];

String formatDate(DateTime d) =>
    '${_weekdays[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]} ${d.year}';

String formatDateShort(DateTime d) =>
    '${d.day} ${_months[d.month - 1]} ${d.year}';

String formatTime(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

String humanDate(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final date = DateTime(d.year, d.month, d.day);
  final diff = date.difference(today).inDays;
  if (diff == 0) return 'Aaj';
  if (diff == -1) return 'Kal';
  return formatDateShort(d);
}

/// User ne jo likha use number banao (comma bhi chalega: "1,500").
double parseMoney(String s) {
  final cleaned = s.replaceAll(',', '').replaceAll('₹', '').trim();
  return double.tryParse(cleaned) ?? 0;
}

double parseQty(String s) => parseMoney(s);

String qtyText(double q) {
  if (q == q.roundToDouble()) return q.toInt().toString();
  return q.toStringAsFixed(1);
}

/// Naam ke pehle akshar (avatar ke liye).
String initialsOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty);
  if (parts.isEmpty) return '?';
  final first = parts.first[0].toUpperCase();
  if (parts.length == 1) return first;
  return first + parts.elementAt(1)[0].toUpperCase();
}
