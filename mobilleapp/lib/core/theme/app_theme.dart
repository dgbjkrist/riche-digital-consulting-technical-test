import 'package:flutter/material.dart';

/// Visual tokens inspired by the iBank / FinPay Figma kit (dark navy primary).
abstract final class WalletColors {
  static const navy = Color(0xFF1A1F36);
  static const navySoft = Color(0xFF2A314F);
  static const accent = Color(0xFF3D5AFE);
  static const background = Color(0xFFF5F6FA);
  static const card = Color(0xFFFFFFFF);
  static const muted = Color(0xFF8A90A2);
  static const success = Color(0xFF22C55E);
  static const warning = Color(0xFFF59E0B);
  static const danger = Color(0xFFEF4444);
  static const border = Color(0xFFE6E8F0);
}

abstract final class AppTheme {
  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: 'Roboto',
      colorScheme: ColorScheme.fromSeed(
        seedColor: WalletColors.navy,
        primary: WalletColors.navy,
        secondary: WalletColors.accent,
        surface: WalletColors.card,
        error: WalletColors.danger,
      ),
      scaffoldBackgroundColor: WalletColors.background,
    );

    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: WalletColors.background,
        foregroundColor: WalletColors.navy,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: WalletColors.navy,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: WalletColors.navy,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: WalletColors.navy,
          minimumSize: const Size.fromHeight(48),
          side: const BorderSide(color: WalletColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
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
          borderSide: const BorderSide(color: WalletColors.accent, width: 1.5),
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
        selectedItemColor: WalletColors.navy,
        unselectedItemColor: WalletColors.muted,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
    );
  }
}
