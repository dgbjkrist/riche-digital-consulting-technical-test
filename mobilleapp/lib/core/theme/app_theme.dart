import 'package:flutter/material.dart';

/// Visual tokens inspired by the iBank / FinPay Figma kit.
abstract final class WalletColors {
  static const navy = Color(0xFF1C1C7A);
  static const navySoft = Color(0xFF2A2A9A);
  static const primary = Color(0xFF3629B7);
  static const accent = Color(0xFF3629B7);
  static const accentPink = Color(0xFFFF4267);
  static const link = Color(0xFF4A6CF7);
  static const background = Color(0xFFF5F6FA);
  static const card = Color(0xFFFFFFFF);
  static const muted = Color(0xFF8A90A2);
  static const success = Color(0xFF22C55E);
  static const warning = Color(0xFFF59E0B);
  static const danger = Color(0xFFEF4444);
  static const border = Color(0xFFE6E8F0);
  static const softGrey = Color(0xFFEEF0F6);
}

abstract final class AppTheme {
  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: 'Roboto',
      colorScheme: ColorScheme.fromSeed(
        seedColor: WalletColors.primary,
        primary: WalletColors.primary,
        secondary: WalletColors.accentPink,
        surface: WalletColors.card,
        error: WalletColors.danger,
      ),
      scaffoldBackgroundColor: WalletColors.background,
    );

    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: WalletColors.card,
        foregroundColor: WalletColors.navy,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: Color(0xFF1E1E2D),
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: WalletColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: WalletColors.primary,
          minimumSize: const Size.fromHeight(52),
          side: const BorderSide(color: WalletColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: WalletColors.card,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: WalletColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: WalletColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: WalletColors.primary, width: 1.5),
        ),
        hintStyle: const TextStyle(color: WalletColors.muted),
      ),
      cardTheme: CardThemeData(
        color: WalletColors.card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: WalletColors.border),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: WalletColors.card,
        selectedItemColor: WalletColors.primary,
        unselectedItemColor: WalletColors.muted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        showSelectedLabels: true,
        showUnselectedLabels: false,
      ),
    );
  }
}
