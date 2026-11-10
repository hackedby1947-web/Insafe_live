import 'package:intl/intl.dart';

/// Date labels for the conversation screen (formatting only; all values
/// come from the message's existing `createdAt`, shown in local time).

bool isSameDay(DateTime a, DateTime b) {
  final x = a.toLocal(), y = b.toLocal();
  return x.year == y.year && x.month == y.month && x.day == y.day;
}

bool _isYesterday(DateTime d, DateTime now) =>
    isSameDay(d, now.subtract(const Duration(days: 1)));

final _clock    = DateFormat('h:mm a');
final _dayMonth = DateFormat('d MMM');
final _full     = DateFormat('d MMM yyyy');

/// Inside a bubble:
///   today → "9:38 PM", yesterday → "Yesterday, 9:38 PM",
///   this year → "9 Nov, 9:38 PM", older → "9 Nov 2025, 9:38 PM".
String formatMessageTime(DateTime dt, {DateTime? now}) {
  final d = dt.toLocal();
  final n = (now ?? DateTime.now()).toLocal();
  final t = _clock.format(d);
  if (isSameDay(d, n))   return t;
  if (_isYesterday(d, n)) return 'Yesterday, $t';
  if (d.year == n.year)  return '${_dayMonth.format(d)}, $t';
  return '${_full.format(d)}, $t';
}

/// Day separator pill: "Today", "Yesterday", "9 Nov" or "9 Nov 2025".
String formatDateSeparator(DateTime dt, {DateTime? now}) {
  final d = dt.toLocal();
  final n = (now ?? DateTime.now()).toLocal();
  if (isSameDay(d, n))    return 'Today';
  if (_isYesterday(d, n)) return 'Yesterday';
  if (d.year == n.year)   return _dayMonth.format(d);
  return _full.format(d);
}
