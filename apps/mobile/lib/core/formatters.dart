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
