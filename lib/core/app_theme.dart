import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

class AppColors {
  static const primary = Color(0xFF4A788E);
  static const primaryDark = Color(0xFF2F5565);
  static const accent = Color(0xFF26B4B5);
  static const background = Color(0xFFF2F4F5);
  static const surface = Colors.white;
  static const light = Color(0xFFE3EEF1);
  static const text = Color(0xFF1F3440);
  static const subText = Color(0xFF6B7F89);
  static const warm = Color(0xFFFCCC77);
  static const coral = Color(0xFFE5614F);

  // Dark mode colours
  static const darkBackground = Color(0xFF0F1B21);
  static const darkSurface = Color(0xFF1A2A32);
  static const darkLight = Color(0xFF24404B);
  static const darkText = Color(0xFFE6EEF1);
  static const darkSubText = Color(0xFF9DB1BA);
}

class AppTheme {
  static ThemeData get light {
    final rounded = BorderRadius.circular(16);
    final inputRadius = BorderRadius.circular(12);

    OutlineInputBorder inputBorder(Color color, [double width = 1.4]) {
      return OutlineInputBorder(
        borderRadius: inputRadius,
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        onPrimary: Colors.white,
        primaryContainer: AppColors.light,
        onPrimaryContainer: AppColors.primaryDark,
        secondary: AppColors.accent,
        onSecondary: Colors.white,
        tertiary: AppColors.warm,
        error: AppColors.coral,
        surface: AppColors.surface,
        onSurface: AppColors.text,
      ),
      iconTheme: const IconThemeData(color: AppColors.primary),

      // Smooth fade + slide when opening a new screen
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
        },
      ),

      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.accent.withValues(alpha: 0.18),
        elevation: 8,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.accent : AppColors.subText,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? AppColors.accent : AppColors.subText,
          );
        }),
      ),

      appBarTheme: const AppBarThemeData(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.primaryDark,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          color: AppColors.primaryDark,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),

      cardTheme: CardThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 3,
        shadowColor: AppColors.primaryDark.withValues(alpha: 0.12),
        shape: RoundedRectangleBorder(borderRadius: rounded),
        margin: const EdgeInsets.symmetric(vertical: 6),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: Colors.white,
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.accent,
          side: const BorderSide(color: AppColors.accent, width: 1.4),
          shape: const StadiumBorder(),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.accent),
      ),

      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: AppColors.surface,
        labelStyle: const TextStyle(color: AppColors.subText),
        // Light grey, so an example hint does not look like typed text
        hintStyle: TextStyle(color: AppColors.subText.withValues(alpha: 0.55)),
        border: inputBorder(AppColors.light),
        enabledBorder: inputBorder(AppColors.light),
        focusedBorder: inputBorder(AppColors.accent, 1.8),
        errorBorder: inputBorder(AppColors.coral),
        focusedErrorBorder: inputBorder(AppColors.coral, 1.8),
      ),

      chipTheme: const ChipThemeData(
        backgroundColor: AppColors.light,
        selectedColor: AppColors.accent,
        labelStyle: TextStyle(color: AppColors.primaryDark),
        side: BorderSide.none,
        shape: StadiumBorder(),
      ),

      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.surface,
        selectedItemColor: AppColors.accent,
        unselectedItemColor: AppColors.subText,
        type: BottomNavigationBarType.fixed,
        elevation: 10,
      ),

      listTileTheme: const ListTileThemeData(
        iconColor: AppColors.primary,
        titleTextStyle: TextStyle(
          color: AppColors.text,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        subtitleTextStyle: TextStyle(color: AppColors.subText, fontSize: 13),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: rounded),
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.primaryDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: inputRadius),
      ),

      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.accent,
        linearTrackColor: AppColors.light,
      ),
    );
  }

  // Used when the phone is in dark mode
  static ThemeData get dark {
    final rounded = BorderRadius.circular(16);
    final inputRadius = BorderRadius.circular(12);

    OutlineInputBorder inputBorder(Color color, [double width = 1.4]) {
      return OutlineInputBorder(
        borderRadius: inputRadius,
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.darkBackground,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        brightness: Brightness.dark,
        primary: const Color(0xFF7FB3C8),
        onPrimary: AppColors.darkBackground,
        primaryContainer: AppColors.darkLight,
        onPrimaryContainer: AppColors.darkText,
        secondary: AppColors.accent,
        onSecondary: Colors.white,
        tertiary: AppColors.warm,
        error: AppColors.coral,
        surface: AppColors.darkSurface,
        onSurface: AppColors.darkText,
      ),
      iconTheme: const IconThemeData(color: Color(0xFF7FB3C8)),
      pageTransitionsTheme: light.pageTransitionsTheme,

      appBarTheme: const AppBarThemeData(
        backgroundColor: AppColors.darkBackground,
        foregroundColor: AppColors.darkText,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          color: AppColors.darkText,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),

      cardTheme: CardThemeData(
        color: AppColors.darkSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 2,
        shadowColor: Colors.black54,
        shape: RoundedRectangleBorder(borderRadius: rounded),
        margin: const EdgeInsets.symmetric(vertical: 6),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: Colors.white,
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.accent,
          side: const BorderSide(color: AppColors.accent, width: 1.4),
          shape: const StadiumBorder(),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.accent),
      ),

      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: AppColors.darkSurface,
        labelStyle: const TextStyle(color: AppColors.darkSubText),
        border: inputBorder(AppColors.darkLight),
        enabledBorder: inputBorder(AppColors.darkLight),
        focusedBorder: inputBorder(AppColors.accent, 1.8),
        errorBorder: inputBorder(AppColors.coral),
        focusedErrorBorder: inputBorder(AppColors.coral, 1.8),
      ),

      chipTheme: const ChipThemeData(
        backgroundColor: AppColors.darkLight,
        selectedColor: AppColors.accent,
        labelStyle: TextStyle(color: AppColors.darkText),
        side: BorderSide.none,
        shape: StadiumBorder(),
      ),

      navigationBarTheme: light.navigationBarTheme.copyWith(
        backgroundColor: AppColors.darkSurface,
      ),

      listTileTheme: const ListTileThemeData(
        iconColor: Color(0xFF7FB3C8),
        titleTextStyle: TextStyle(
          color: AppColors.darkText,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        subtitleTextStyle: TextStyle(
          color: AppColors.darkSubText,
          fontSize: 13,
        ),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.darkSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: rounded),
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.darkLight,
        contentTextStyle: const TextStyle(color: AppColors.darkText),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: inputRadius),
      ),

      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.accent,
        linearTrackColor: AppColors.darkLight,
      ),
    );
  }
}
