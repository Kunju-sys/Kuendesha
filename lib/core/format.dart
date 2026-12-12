import 'package:intl/intl.dart';

const _swDays = ['Jumatatu', 'Jumanne', 'Jumatano', 'Alhamisi', 'Ijumaa', 'Jumamosi', 'Jumapili'];
const _enDays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const _swMonths = ['Jan', 'Feb', 'Mac', 'Apr', 'Mei', 'Jun', 'Jul', 'Ago', 'Sep', 'Okt', 'Nov', 'Des'];

/// Weekday name, 1 = Monday.
String dayName(int weekday, String lang) => (lang == 'en' ? _enDays : _swDays)[weekday - 1];

String shortDay(int weekday, String lang) => dayName(weekday, lang).substring(0, 3);

String fmtDate(DateTime d, String lang) {
  if (lang == 'en') return DateFormat('EEE d MMM yyyy').format(d);
  return '${shortDay(d.weekday, lang)} ${d.day} ${_swMonths[d.month - 1]} ${d.year}';
}

String fmtTime(DateTime d) => DateFormat('HH:mm').format(d);

String fmtDateTime(DateTime d, String lang) => '${fmtDate(d, lang)}, ${fmtTime(d)}';

String fmtDuration(Duration d) {
  final h = d.inHours, m = d.inMinutes % 60, s = d.inSeconds % 60;
  String two(int n) => n.toString().padLeft(2, '0');
  return h > 0 ? '$h:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
}

DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);
