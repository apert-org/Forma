import 'package:flutter/material.dart';

import 'page_motion.dart';
import 'tokens.dart';

abstract final class FormaTheme {
  static ThemeData get dark => _build(true);
  static ThemeData get light => _build(false);

  static ThemeData _build(bool dark) {
    final p = FormaPalette(dark: dark);
    TextStyle style(
      double size,
      double height,
      FontWeight weight, [
      double spacing = 0,
    ]) => TextStyle(
      fontFamily: 'Onest',
      fontSize: size,
      height: height,
      fontWeight: weight,
      fontVariations: [FontVariation('wght', weight.value.toDouble())],
      letterSpacing: spacing,
      color: p.text,
      leadingDistribution: TextLeadingDistribution.even,
    );
    final text = TextTheme(
      displayLarge: style(44, 1.05, FontWeight.w700, -1.32),
      displaySmall: style(40, 1.05, FontWeight.w700, -1.2),
      headlineSmall: style(20, 1.3, FontWeight.w600, -.3),
      headlineMedium: style(27, 1.22, FontWeight.w600, -.54),
      headlineLarge: style(27, 1.22, FontWeight.w600, -.54),
      titleLarge: style(20, 1.3, FontWeight.w600, -.3),
      titleMedium: style(20, 1.1, FontWeight.w700, -.4),
      titleSmall: style(16, 1.35, FontWeight.w600),
      bodyLarge: style(15, 1.5, FontWeight.w400),
      bodyMedium: style(14, 1.5, FontWeight.w400),
      bodySmall: style(13, 1.5, FontWeight.w400).copyWith(color: p.secondary),
      labelLarge: style(15, 1.35, FontWeight.w600),
      labelMedium: style(12, 1.5, FontWeight.w500),
      labelSmall: style(11, 1.4, FontWeight.w600, .88),
    );
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(FormaTokens.fieldRadius),
      borderSide: BorderSide(color: p.hairline, width: 0.5),
    );
    final focusedBorder = border.copyWith(
      borderSide: BorderSide(
        color: FormaTokens.accent.withValues(alpha: .55),
        width: 1.5,
        strokeAlign: BorderSide.strokeAlignInside,
      ),
    );
    final errorBorder = border.copyWith(
      borderSide: BorderSide(
        color: p.errorText.withValues(alpha: .55),
        width: 0.75,
      ),
    );
    final focusedErrorBorder = border.copyWith(
      borderSide: BorderSide(
        color: p.errorText,
        width: 1.5,
        strokeAlign: BorderSide.strokeAlignInside,
      ),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: dark ? Brightness.dark : Brightness.light,
      fontFamily: 'Onest',
      textTheme: text,
      extensions: [p],
      scaffoldBackgroundColor: p.background,
      colorScheme:
          ColorScheme.fromSeed(
            seedColor: FormaTokens.accent,
            brightness: dark ? Brightness.dark : Brightness.light,
          ).copyWith(
            primary: FormaTokens.accent,
            onPrimary: FormaTokens.onAccent,
            secondary: p.accentText,
            secondaryContainer: p.inset,
            onSecondaryContainer: p.text,
            surface: p.surface,
            surfaceTint: Colors.transparent,
            surfaceContainerLowest: p.background,
            surfaceContainerLow: p.surface,
            surfaceContainer: p.surface,
            surfaceContainerHigh: p.inset,
            surfaceContainerHighest: p.inset,
            onSurface: p.text,
            onSurfaceVariant: p.secondary,
            error: FormaTokens.error,
            onError: p.background,
          ),
      // Material defaults must use the same neutral surfaces as Forma widgets.
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.accentText,
          backgroundColor: Colors.transparent,
          minimumSize: const Size(44, 44),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          shape: const StadiumBorder(),
          textStyle: text.labelLarge,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.surface,
        contentTextStyle: text.bodyMedium!.copyWith(color: p.text),
        actionTextColor: p.accentText,
        elevation: 0,
        insetPadding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(FormaTokens.fieldRadius),
          side: BorderSide(color: p.overlayHairline, width: 0.75),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(FormaTokens.islandRadius),
          side: BorderSide(color: p.overlayHairline, width: 0.75),
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: p.inset,
        headerForegroundColor: p.text,
        dayForegroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? FormaTokens.onAccent
              : states.contains(WidgetState.disabled)
              ? p.tertiary
              : p.text,
        ),
        todayForegroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? FormaTokens.onAccent
              : p.accentText,
        ),
        todayBorder: const BorderSide(color: FormaTokens.accent),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(FormaTokens.islandRadius),
          side: BorderSide(color: p.overlayHairline, width: 0.75),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.inset,
        selectedColor: p.tint,
        side: BorderSide(color: p.overlayHairline, width: 0.75),
        labelStyle: text.bodySmall,
        checkmarkColor: p.accentText,
        shape: const StadiumBorder(),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(FormaTokens.checkboxRadius),
        ),
        checkColor: const WidgetStatePropertyAll(FormaTokens.onAccent),
        side: BorderSide.none,
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? FormaTokens.accent
              : p.inset,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.inset,
        border: border,
        enabledBorder: border,
        disabledBorder: border,
        errorBorder: errorBorder,
        focusedErrorBorder: focusedErrorBorder,
        focusedBorder: focusedBorder,
        contentPadding: const EdgeInsets.all(16),
        labelStyle: text.bodySmall,
        hintStyle: text.bodySmall,
        errorStyle: text.bodySmall!.copyWith(color: p.errorText),
        errorMaxLines: 4,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        modalBackgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(FormaTokens.islandRadius),
          ),
        ),
        showDragHandle: true,
        dragHandleColor: p.dragHandle,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: p.accentText,
        selectionColor: p.tint,
        selectionHandleColor: p.accentText,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.accentText,
        linearTrackColor: p.track,
      ),
      splashColor: Colors.transparent,
      highlightColor: p.tint.withValues(alpha: 0.12),
      hoverColor: p.tint.withValues(alpha: 0.08),
      focusColor: p.tint.withValues(alpha: 0.16),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FormaPageTransitionsBuilder(),
          TargetPlatform.iOS: FormaPageTransitionsBuilder(),
          TargetPlatform.linux: FormaPageTransitionsBuilder(),
          TargetPlatform.macOS: FormaPageTransitionsBuilder(),
          TargetPlatform.windows: FormaPageTransitionsBuilder(),
          TargetPlatform.fuchsia: FormaPageTransitionsBuilder(),
        },
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shadowColor: Colors.black.withValues(alpha: dark ? 0.45 : 0.12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(FormaTokens.fieldRadius),
          side: BorderSide(color: p.overlayHairline, width: 0.75),
        ),
        textStyle: text.bodyMedium,
      ),
    );
  }
}
