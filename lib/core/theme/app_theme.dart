import 'package:flutter/material.dart';

const brandGreen = Color(0xFF15803D);
const brandLime = Color(0xFFD9F36A);
const brandLimeSoft = Color(0xFFEAF7BF);
const brandInk = Color(0xFF14251A);

/// Deep green gradient used behind white hero text (cards, splash, media).
const brandGradient = LinearGradient(
  colors: [Color(0xFF14532D), Color(0xFF1E7A3C)],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

class AppTheme {
  static const seed = Color(0xFF16A34A);
  static const darkBackground = Color(0xFF07130D);

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(seedColor: seed, brightness: brightness).copyWith(
      primary: isDark ? const Color(0xFFA9E36B) : brandGreen,
      onPrimary: isDark ? const Color(0xFF0B1F0B) : Colors.white,
      primaryContainer: isDark ? const Color(0xFF28451A) : const Color(0xFFDCF3D2),
      onPrimaryContainer: isDark ? const Color(0xFFE4F8CB) : const Color(0xFF14532D),
      secondary: isDark ? brandLime : const Color(0xFF4D7C0F),
      onSecondary: isDark ? const Color(0xFF1B2A05) : Colors.white,
      secondaryContainer: isDark ? const Color(0xFF3A4F12) : const Color(0xFFDDF28A),
      onSecondaryContainer: isDark ? const Color(0xFFEDF9C4) : const Color(0xFF1B2A05),
      surface: isDark ? const Color(0xFF0B1A11) : const Color(0xFFF6FAEC),
      onSurface: isDark ? const Color(0xFFE6F2DD) : brandInk,
      onSurfaceVariant: isDark ? const Color(0xFFA9BFA6) : const Color(0xFF4E6352),
      outlineVariant: isDark ? const Color(0xFF2A3B2D) : const Color(0xFFD9E5CB),
      outline: isDark ? const Color(0xFF6F856F) : const Color(0xFF7B907F),
    );
    final fieldFill = isDark ? const Color(0xFF0F2116) : Colors.white;
    final borderColor = isDark ? Colors.white12 : const Color(0xFFD9E5CB);

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: 'PlusJakartaSans',
      scaffoldBackgroundColor: isDark ? darkBackground : const Color(0xFFF6FAEC),
    );

    const buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16)));

    return base.copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        foregroundColor: scheme.onSurface,
        titleTextStyle: TextStyle(
          fontFamily: 'PlusJakartaSans',
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: isDark ? const Color(0xFF0F2116) : Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: isDark ? Colors.white.withValues(alpha: 0.06) : const Color(0xFFE0ECC9)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: fieldFill,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(50),
          shape: buttonShape,
          textStyle: const TextStyle(fontFamily: 'PlusJakartaSans', fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(50),
          shape: buttonShape,
          side: BorderSide(color: borderColor),
          textStyle: const TextStyle(fontFamily: 'PlusJakartaSans', fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: brandLime,
        foregroundColor: Color(0xFF17380E),
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(18))),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: BorderSide(color: borderColor),
        backgroundColor: isDark ? const Color(0xFF132A1B) : Colors.white,
        selectedColor: isDark ? const Color(0xFF4A6416) : brandLime,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark ? const Color(0xFF0B1A11) : Colors.white,
        indicatorColor: isDark ? brandLime.withValues(alpha: 0.2) : brandLime,
        elevation: 0,
        height: 68,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? (isDark ? brandLime : const Color(0xFF14532D))
                : scheme.onSurfaceVariant,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontSize: 11,
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? (isDark ? brandLime : const Color(0xFF14532D))
                : scheme.onSurfaceVariant,
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: isDark ? const Color(0xFF0F2116) : Colors.white,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: isDark ? const Color(0xFF0B1A11) : Colors.white,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        showDragHandle: true,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        backgroundColor: isDark ? const Color(0xFF2F4A17) : const Color(0xFF17380E),
        contentTextStyle: const TextStyle(
          fontFamily: 'PlusJakartaSans',
          color: Color(0xFFF1F9E3),
          fontWeight: FontWeight.w600,
        ),
      ),
      dividerTheme: DividerThemeData(color: isDark ? Colors.white10 : const Color(0xFFE4EED6), space: 1, thickness: 1),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.primary.withValues(alpha: 0.14),
      ),
    );
  }
}
