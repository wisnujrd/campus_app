import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_tokens.dart';

abstract final class AppTheme {
  static ThemeData build(Brightness brightness, {TextTheme? textTheme}) {
    final light = brightness == Brightness.light;
    var scheme = ColorScheme.fromSeed(
      seedColor: AppColors.blue,
      brightness: brightness,
    );
    if (light) {
      scheme = scheme.copyWith(
        primary: AppColors.blue,
        primaryContainer: AppColors.pill,
        onPrimaryContainer: AppColors.blue,
        surface: Colors.white,
        onSurface: AppColors.ink,
        onSurfaceVariant: AppColors.muted,
        outlineVariant: AppColors.line,
      );
    }
    final base = ThemeData(colorScheme: scheme);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.control),
    );
    final field = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.control),
      borderSide: BorderSide(color: scheme.outlineVariant),
    );
    return base.copyWith(
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        border: field,
        enabledBorder: field,
        focusedBorder: field.copyWith(
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        prefixIconColor: scheme.primary,
        contentPadding: const EdgeInsets.all(16),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        linearTrackColor: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      chipTheme: base.chipTheme.copyWith(
        selectedColor: scheme.primaryContainer,
        shape: shape,
        showCheckmark: false,
      ),
      textTheme:
          textTheme ?? GoogleFonts.plusJakartaSansTextTheme(base.textTheme),
      scaffoldBackgroundColor: light ? AppColors.paper : AppColors.ink,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        scrolledUnderElevation: AppElevation.none,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primaryContainer,
        height: 68,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 21,
            color: states.contains(WidgetState.selected)
                ? scheme.primary
                : scheme.onSurfaceVariant,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: states.contains(WidgetState.selected)
                ? scheme.primary
                : scheme.onSurfaceVariant,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          elevation: 0,
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          shape: shape,
          minimumSize: const Size(48, 48),
        ),
      ),
    );
  }
}
