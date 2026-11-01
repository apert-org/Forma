import 'dart:ui';

import 'package:flutter/material.dart';

export '../core/formatters.dart';

abstract final class FormaText {
  static const height = TextHeightBehavior(
    applyHeightToFirstAscent: false,
    applyHeightToLastDescent: false,
    leadingDistribution: TextLeadingDistribution.even,
  );
  static const figures = [FontFeature.tabularFigures()];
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
