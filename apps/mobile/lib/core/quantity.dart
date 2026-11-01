int? parseQuantity(String input, int scale) {
  if (input.trim().isEmpty) return null;
  final m = RegExp(r'^(\d+)(?:[.,](\d+))?$').firstMatch(input.trim());
  if (m == null) throw const FormatException('Invalid quantity');
  final whole = m[1]!;
  final f = m[2] ?? '';
  if (whole.length > 18 || f.length > 18) {
    throw const FormatException('Quantity too large');
  }
  final denominator = BigInt.from(10).pow(f.length);
  final numerator =
      BigInt.parse(whole) * denominator + BigInt.parse(f.isEmpty ? '0' : f);
  final rounded =
      (numerator * BigInt.from(scale) * BigInt.two + denominator) ~/
      (denominator * BigInt.two);
  if (rounded > BigInt.from(9007199254740991)) {
    throw const FormatException('Quantity too large');
  }
  return rounded.toInt();
}

String quantityText(int? v, int scale) {
  if (v == null) return '';
  final negative = v < 0;
  final abs = v.abs();
  final f = (abs % scale)
      .toString()
      .padLeft(scale.toString().length - 1, '0')
      .replaceFirst(RegExp(r'0+$'), '');
  final sign = negative && abs != 0 ? '-' : '';
  return '$sign${abs ~/ scale}${f.isEmpty ? '' : '.$f'}';
}
