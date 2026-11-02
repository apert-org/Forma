import 'food_product.dart';

/// Empty input is unknown. User-entered grams/kcal use three decimal places in
/// storage; excess digits are rounded once without a floating-point conversion.
int? parseFoodValue(String input) {
  final text = input.trim();
  if (text.isEmpty) return null;
  if (text.length > 64) throw const FormatException('Food value too long');
  final match = RegExp(r'^(\d+)(?:[.,](\d+))?$').firstMatch(text);
  if (match == null) throw const FormatException('Invalid food value');
  final fraction = match[2] ?? '';
  final denominator = BigInt.from(10).pow(fraction.length);
  final numerator =
      BigInt.parse(match[1]!) * denominator +
      BigInt.parse(fraction.isEmpty ? '0' : fraction);
  try {
    return roundFoodRatio(numerator * BigInt.from(1000), denominator);
  } on ArgumentError {
    throw const FormatException('Food value too large');
  }
}
