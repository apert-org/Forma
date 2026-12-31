String formaNumber(num? value, {int decimals = 1, bool trimFraction = true}) {
  if (value == null || !value.isFinite) return '—';
  var fixed = value.toStringAsFixed(decimals);
  if (fixed.startsWith('-') && RegExp(r'^-0(?:\.0+)?$').hasMatch(fixed)) {
    fixed = fixed.substring(1);
  }
  final parts = fixed.split('.');
  final whole = parts.first.replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'),
    (match) => '${match[1]},',
  );
  final fraction = parts.length > 1
      ? trimFraction
            ? parts.last.replaceFirst(RegExp(r'0+$'), '')
            : parts.last
      : '';
  return '$whole${fraction.isEmpty ? '' : '.$fraction'}';
}

String formaTime(int milliseconds) {
  final seconds = (milliseconds.clamp(0, 1 << 53) / 1000).ceil();
  return '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
}

String formaPlural(int count, String singular, [String? plural]) {
  return count == 1 ? singular : (plural ?? '${singular}s');
}

String formaCount(int count, String singular, [String? plural]) {
  return '${formaNumber(count, decimals: 0)} ${formaPlural(count, singular, plural)}';
}

const formaShortWeekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const formaWeekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

const formaShortMonths = [
  '',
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

const formaMonths = [
  '',
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

String formaDateLabel(
  String isoDate,
  DateTime nowLocal, {
  bool withRelative = true,
}) {
  final parsed = DateTime.tryParse(isoDate);
  if (parsed == null) return isoDate;
  final date = isoDate.contains('T') ? parsed.toLocal() : parsed;
  final target = DateTime(date.year, date.month, date.day);
  final today = DateTime(nowLocal.year, nowLocal.month, nowLocal.day);
  final yesterday = DateTime(nowLocal.year, nowLocal.month, nowLocal.day - 1);
  final tomorrow = DateTime(nowLocal.year, nowLocal.month, nowLocal.day + 1);
  final short = target.year == today.year
      ? '${formaShortMonths[target.month]} ${target.day}'
      : '${formaShortMonths[target.month]} ${target.day}, ${target.year}';
  if (!withRelative) return short;
  if (target == today) return 'Today · $short';
  if (target == yesterday) return 'Yesterday · $short';
  if (target == tomorrow) return 'Tomorrow · $short';
  return short;
}
