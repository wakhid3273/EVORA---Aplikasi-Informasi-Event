import 'package:flutter/material.dart';

/// Palet warna resmi Evora – Minimalist Elegant.
abstract final class EvoraColors {
  static const primaryNavy = Color(0xFF243B70);
  static const primaryBlue = Color(0xFF4169E1);
  static const softBlue = Color(0xFFDCE7FF);
  static const lightBackground = Color(0xFFF8F9FF);
  static const white = Color(0xFFFFFFFF);
  static const mainText = Color(0xFF1E293B);
  static const secondaryText = Color(0xFF64748B);
  static const border = Color(0xFFE2E8F0);

  static const success = Color(0xFF15803D);
  static const successSoft = Color(0xFFDCFCE7);
  static const warning = Color(0xFFB45309);
  static const warningSoft = Color(0xFFFEF3C7);
  static const danger = Color(0xFFDC2626);
  static const dangerSoft = Color(0xFFFEE2E2);
  static const purple = Color(0xFF6D28D9);
  static const teal = Color(0xFF0F766E);
}

/// Tema global aplikasi Evora.
ThemeData buildEvoraTheme() {
  const colorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: EvoraColors.primaryNavy,
    onPrimary: EvoraColors.white,
    primaryContainer: EvoraColors.softBlue,
    onPrimaryContainer: EvoraColors.primaryNavy,
    secondary: EvoraColors.primaryBlue,
    onSecondary: EvoraColors.white,
    secondaryContainer: EvoraColors.softBlue,
    onSecondaryContainer: EvoraColors.primaryNavy,
    tertiary: EvoraColors.teal,
    onTertiary: EvoraColors.white,
    error: EvoraColors.danger,
    onError: EvoraColors.white,
    surface: EvoraColors.white,
    onSurface: EvoraColors.mainText,
    onSurfaceVariant: EvoraColors.secondaryText,
    outline: EvoraColors.border,
    outlineVariant: EvoraColors.border,
    surfaceContainerHighest: EvoraColors.lightBackground,
  );

  final borderShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(12),
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: EvoraColors.lightBackground,
    textTheme: const TextTheme(
      displaySmall: TextStyle(
        fontSize: 30,
        fontWeight: FontWeight.w700,
        color: EvoraColors.primaryNavy,
        letterSpacing: -0.5,
      ),
      headlineSmall: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: EvoraColors.mainText,
        letterSpacing: -0.3,
      ),
      titleLarge: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: EvoraColors.mainText,
        letterSpacing: -0.2,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: EvoraColors.mainText,
      ),
      titleSmall: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: EvoraColors.mainText,
      ),
      bodyLarge: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        color: EvoraColors.mainText,
        height: 1.5,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: EvoraColors.mainText,
        height: 1.45,
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: EvoraColors.secondaryText,
        height: 1.4,
      ),
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: EvoraColors.white,
      foregroundColor: EvoraColors.mainText,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: EvoraColors.mainText,
        letterSpacing: -0.2,
      ),
      iconTheme: IconThemeData(color: EvoraColors.mainText, size: 22),
      shape: Border(bottom: BorderSide(color: EvoraColors.border, width: 1)),
    ),
    cardTheme: CardThemeData(
      color: EvoraColors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: EvoraColors.border, width: 1),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: EvoraColors.border,
      thickness: 1,
      space: 1,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: EvoraColors.white,
      isDense: false,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      labelStyle: WidgetStateTextStyle.resolveWith(
        (states) => TextStyle(
          color: states.contains(WidgetState.error) ? EvoraColors.danger : EvoraColors.secondaryText,
          fontSize: 14,
        ),
      ),
      floatingLabelStyle: WidgetStateTextStyle.resolveWith(
        (states) => TextStyle(
          color: states.contains(WidgetState.error) ? EvoraColors.danger : EvoraColors.primaryBlue,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
      ),
      hintStyle: const TextStyle(color: EvoraColors.secondaryText, fontSize: 14),
      errorStyle: const TextStyle(color: EvoraColors.danger, fontSize: 12, fontWeight: FontWeight.w500),
      prefixIconColor: EvoraColors.secondaryText,
      suffixIconColor: EvoraColors.secondaryText,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: EvoraColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: EvoraColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: EvoraColors.primaryBlue, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: EvoraColors.danger, width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: EvoraColors.danger, width: 1.6),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: EvoraColors.primaryNavy,
        foregroundColor: EvoraColors.white,
        disabledBackgroundColor: EvoraColors.border,
        disabledForegroundColor: EvoraColors.secondaryText,
        elevation: 0,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: borderShape,
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: EvoraColors.primaryNavy,
        backgroundColor: EvoraColors.white,
        side: const BorderSide(color: EvoraColors.border),
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        shape: borderShape,
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: EvoraColors.primaryBlue,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: EvoraColors.white,
      selectedColor: EvoraColors.softBlue,
      disabledColor: EvoraColors.lightBackground,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      side: const BorderSide(color: EvoraColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      labelStyle: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: EvoraColors.secondaryText,
      ),
      secondaryLabelStyle: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: EvoraColors.primaryNavy,
      ),
      checkmarkColor: EvoraColors.primaryNavy,
      showCheckmark: false,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: EvoraColors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 68,
      indicatorColor: EvoraColors.softBlue,
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          size: 22,
          color: selected ? EvoraColors.primaryNavy : EvoraColors.secondaryText,
        );
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          color: selected ? EvoraColors.primaryNavy : EvoraColors.secondaryText,
        );
      }),
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: EvoraColors.primaryNavy,
      unselectedLabelColor: EvoraColors.secondaryText,
      indicatorColor: EvoraColors.primaryBlue,
      indicatorSize: TabBarIndicatorSize.label,
      dividerColor: EvoraColors.border,
      labelStyle: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      unselectedLabelStyle: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: EvoraColors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: EvoraColors.border),
      ),
      titleTextStyle: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: EvoraColors.mainText,
      ),
      contentTextStyle: const TextStyle(
        fontSize: 14,
        color: EvoraColors.secondaryText,
        height: 1.5,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: EvoraColors.primaryNavy,
      contentTextStyle: const TextStyle(color: EvoraColors.white, fontSize: 14),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: EvoraColors.primaryNavy,
      foregroundColor: EvoraColors.white,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? EvoraColors.white : EvoraColors.secondaryText,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? EvoraColors.primaryBlue : EvoraColors.border,
      ),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? EvoraColors.primaryNavy : Colors.transparent,
      ),
      side: const BorderSide(color: EvoraColors.secondaryText, width: 1.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: EvoraColors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: EvoraColors.border),
      ),
    ),
  );
}
