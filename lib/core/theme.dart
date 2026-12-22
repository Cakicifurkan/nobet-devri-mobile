// P-7.1 – docs/05-ui-ux-guidelines.md, bölüm 8
import 'package:flutter/material.dart';

import '../domain/models/enums.dart';

/// Material renklerinin karşılamadığı anlam renkleri.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.low,
    required this.medium,
    required this.high,
    required this.critical,
    required this.muted,
  });

  final Color low;
  final Color medium;
  final Color high;
  final Color critical;
  final Color muted;

  static const light = AppColors(
    low: Color(0xFF2E6B4F),
    medium: Color(0xFF7A5B00),
    high: Color(0xFFA8430A),
    critical: Color(0xFFA3142B),
    muted: Color(0xFF52606D),
  );
  static const dark = AppColors(
    low: Color(0xFF8FD3B0),
    medium: Color(0xFFE6C35C),
    high: Color(0xFFF5A470),
    critical: Color(0xFFFF9AA5),
    muted: Color(0xFFA9B4BE),
  );

  Color of(Severity severity) => switch (severity) {
        Severity.low => low,
        Severity.medium => medium,
        Severity.high => high,
        Severity.critical => critical,
      };

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

abstract final class Gap {
  static const xs = 4.0, s = 8.0, m = 12.0, l = 16.0, xl = 24.0, xxl = 32.0;
}

abstract final class AppTheme {
  /// Bu genişlikten sonra alt menü yan menüye döner.
  static const railWidth = 600.0;

  /// Bu genişlikten sonra liste ile detay yan yana görünür.
  static const twoPaneWidth = 840.0;

  static const onPrimaryDark = Color(0xFF062A32);

  static ThemeData light() => _build(
        Brightness.light,
        primary: const Color(0xFF0B5563),
        container: const Color(0xFFD6E8EC),
        onContainer: const Color(0xFF08333C),
        background: const Color(0xFFFAFBFC),
        colors: AppColors.light,
      );

  static ThemeData dark() => _build(
        Brightness.dark,
        primary: const Color(0xFF7FD0E0),
        container: const Color(0xFF17414B),
        onContainer: const Color(0xFFCDEBF1),
        background: const Color(0xFF101518),
        colors: AppColors.dark,
      );

  static ThemeData _build(
    Brightness brightness, {
    required Color primary,
    required Color container,
    required Color onContainer,
    required Color background,
    required AppColors colors,
  }) {
    final base = ColorScheme.fromSeed(
        seedColor: const Color(0xFF0B5563), brightness: brightness);
    final scheme = base.copyWith(
      primary: primary,
      onPrimary: brightness == Brightness.light ? Colors.white : onPrimaryDark,
      primaryContainer: container,
      onPrimaryContainer: onContainer,
      secondaryContainer: container,
      onSecondaryContainer: onContainer,
      surface: background,
      error: colors.critical,
      onSurfaceVariant: colors.muted,
    );
    final field = OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: scheme.outline),
    );
    const buttonSize = Size(64, 48);
    final buttonShape =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      extensions: [colors],
      materialTapTargetSize: MaterialTapTargetSize.padded,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        scrolledUnderElevation: 1,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: field,
        enabledBorder: field,
        errorMaxLines: 3,
        helperMaxLines: 3,
      ),
      filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
              minimumSize: buttonSize, shape: buttonShape)),
      outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
              minimumSize: buttonSize, shape: buttonShape)),
      textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
              minimumSize: buttonSize, shape: buttonShape)),
      snackBarTheme:
          const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }
}

extension AppThemeContext on BuildContext {
  ThemeData get theme => Theme.of(this);
  TextTheme get text => theme.textTheme;
  ColorScheme get scheme => theme.colorScheme;
  AppColors get colors => theme.extension<AppColors>()!;
}
