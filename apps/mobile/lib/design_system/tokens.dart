import 'package:flutter/material.dart';

abstract final class FormaTokens {
  static const mediaSurface = Color(0xFF1C1C1F);
  static const onMedia = Color(0xFFF2F2F4);
  static const accent = Color(0xFF5EA58C);
  static const accentPressed = Color(0xFF4C9276);
  static const onAccent = Color(0xFF17171B);
  static const protein = accent;
  static const carbs = Color(0xFFA9B47E);
  static const fat = Color(0xFFD8BC8E);
  static const water = Color(0xFF6C99C6);
  static const warning = Color(0xFFD99B65);
  static const error = Color(0xFFCF6679);
  static const screenPadding = 20.0;
  static const islandPadding = 22.0;
  static const tilePadding = 16.0;
  static const islandGap = 14.0;
  static const tileGap = 12.0;
  static const rowGap = 11.0;
  static const groupGap = 32.0;
  static const dockClearance = 96.0;
  static const islandRadius = 36.0;
  static const tileRadius = 30.0;
  static const rowRadius = 28.0;
  static const fieldRadius = 22.0;
  static const chipRadius = 999.0;
  static const checkboxRadius = 6.0;
  static const minTouch = 44.0;
}

abstract final class FormaMotion {
  static const curve = Cubic(0.22, 1, 0.36, 1);
  static const depthCurve = Cubic(0.2, 0.9, 0.25, 1.0);
  static const press = Duration(milliseconds: 140);
  static const screen = Duration(milliseconds: 240);
  static const screenBack = Duration(milliseconds: 200);
  static const entry = Duration(milliseconds: 420);
  static const tabScreen = Duration(milliseconds: 220);
  static const outgoing = Duration(milliseconds: 180);
  static const block = Duration(milliseconds: 280);
  static const stagger = Duration(milliseconds: 30);
  static const tab = Duration(milliseconds: 320);
  static const sheet = Duration(milliseconds: 320);
  static const sheetBack = Duration(milliseconds: 260);
  static const message = Duration(milliseconds: 380);
  static const bar = Duration(milliseconds: 1100);
  static const ring = Duration(milliseconds: 1200);
  static const theme = Duration(milliseconds: 450);

  static AnimationStyle overlayStyle(
    BuildContext context, {
    Duration duration = sheet,
    Duration? reverseDuration,
  }) => MediaQuery.disableAnimationsOf(context)
      ? AnimationStyle.noAnimation
      : AnimationStyle(
          duration: duration,
          reverseDuration:
              reverseDuration ?? (duration == sheet ? sheetBack : duration),
          curve: curve,
          reverseCurve: curve.flipped,
        );

  static Duration duration(BuildContext context, Duration value) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : value;
}

@immutable
class FormaPalette extends ThemeExtension<FormaPalette> {
  const FormaPalette({required bool dark}) : _lightness = dark ? 0 : 1;
  const FormaPalette._(this._lightness);
  final double _lightness;
  Color _tone(int dark, int light) =>
      Color.lerp(Color(dark), Color(light), _lightness)!;
  Color get background => _tone(0xFF0B0B0C, 0xFFF7F7F8);
  Color get surface => _tone(0xFF141416, 0xFFFFFFFF);
  Color get inset => _tone(0xFF1A1A1E, 0xFFEEEEF1);
  Color get text => _tone(0xFFF5F5F7, 0xFF17171B);
  Color get secondary => readableText(_tone(0xFFA2A2AB, 0xFF6E6E77), inset);
  Color get tertiary => readableText(_tone(0xFF7A7A86, 0xFF767680), surface);
  Color get hairline => _tone(0x0BFFFFFF, 0x09000000);
  Color get overlayHairline => _tone(0x12FFFFFF, 0x0E000000);
  Color get segmentActive => _tone(0xFF232328, 0xFFFFFFFF);
  Color get dragHandle => _tone(0x2EFFFFFF, 0x24000000);
  Color get glass => _tone(0xD1141417, 0xD9FFFFFF);
  Color get track => text.withValues(alpha: .08);
  Color get tint => FormaTokens.accent.withValues(alpha: .12);
  Color get wash =>
      Color.alphaBlend(FormaTokens.accent.withValues(alpha: .08), surface);
  Color get accentText =>
      readableText(Color.lerp(text, FormaTokens.accent, .72)!, inset);
  Color get errorText => readableText(FormaTokens.error, inset);

  // Keep the source hue; mix toward primary text only as far as contrast needs.
  Color readableText(Color foreground, Color background) {
    double contrast(Color color) {
      final a = color.computeLuminance(), b = background.computeLuminance();
      return (a > b ? a + .05 : b + .05) / (a > b ? b + .05 : a + .05);
    }

    if (contrast(foreground) >= 4.5) return foreground;
    var low = 0.0, high = 1.0;
    for (var i = 0; i < 20; i++) {
      final middle = (low + high) / 2;
      if (contrast(Color.lerp(foreground, text, middle)!) >= 4.5) {
        high = middle;
      } else {
        low = middle;
      }
    }
    return Color.lerp(foreground, text, high)!;
  }

  List<BoxShadow> get islandShadow => [
    BoxShadow(
      color: const Color(0xFF17171B).withValues(alpha: .05 * _lightness),
      offset: const Offset(0, 12),
      blurRadius: 34,
    ),
  ];
  List<BoxShadow> get floatingShadow => [
    BoxShadow(
      color: Colors.black.withValues(alpha: .42 - .30 * _lightness),
      offset: const Offset(0, 18),
      blurRadius: 40,
    ),
  ];
  static FormaPalette of(BuildContext context) =>
      Theme.of(context).extension<FormaPalette>()!;
  @override
  FormaPalette copyWith({bool? dark}) =>
      dark == null ? FormaPalette._(_lightness) : FormaPalette(dark: dark);
  @override
  FormaPalette lerp(covariant FormaPalette? other, double t) => other == null
      ? this
      : FormaPalette._(_lightness + (other._lightness - _lightness) * t);
}
