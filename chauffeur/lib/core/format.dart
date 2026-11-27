import 'strings.dart';

/// 12450 -> « 12 450 FCFA » (espace insécable fine entre milliers).
String formatFcfa(int amount) {
  final digits = amount.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write(' ');
    buf.write(digits[i]);
  }
  return '${amount < 0 ? '-' : ''}$buf ${S.currency}';
}

const _months = [
  'janvier',
  'février',
  'mars',
  'avril',
  'mai',
  'juin',
  'juillet',
  'août',
  'septembre',
  'octobre',
  'novembre',
  'décembre',
];

String _hm(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

/// « Aujourd'hui, 09:42 » ou « 12 juin, 17:20 ».
String formatRideDate(DateTime d, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final today = d.year == n.year && d.month == n.month && d.day == n.day;
  return today
      ? "${S.today}, ${_hm(d)}"
      : '${d.day} ${_months[d.month - 1]}, ${_hm(d)}';
}
