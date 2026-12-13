import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

abstract final class AppSpace {
  static const xs = 4.0, sm = 8.0, md = 12.0, page = 16.0, lg = 24.0, xl = 32.0;
  static const radius = 14.0, touch = 48.0;
}

/// Matte titanium colours: white surfaces with restrained steel, bronze,
/// copper and green accents. Existing token names preserve component styling.
abstract final class AppColors {
  static const deep = Color(0xFF262C30);
  static const purple = Color(0xFF303A40);
  static const brand = Color(0xFF28546F);
  static const brandLight = Color(0xFF667C8B);
  static const gold = Color(0xFF28546F);
  static const teal = Color(0xFF4F665D);
  static const danger = Color(0xFF82565D);
  static const amber = Color(0xFF8D745B);

  static const background = Color(0xFFF5F7FB);
  static const surface = Colors.white;
  static const surfaceTint = Color(0xFFFFFFFF);
  static const ink = Color(0xFF262C30);
  static const body = Color(0xFF454E54);
  static const muted = Color(0xFF647078);
  static const border = Color(0xFFDFE3E5);
  static const outline = Color(0xFF758189);
  static const onDark = Colors.white;
  static const onDarkMuted = Color(0xB3FFFFFF);
  static const glass = Color(0x12FFFFFF);
  static const glassBorder = Color(0x1FFFFFFF);

  // Darker status foregrounds keep small labels readable on light surfaces.
  static const tealInk = Color(0xFF3E584E);
  static const amberInk = Color(0xFF6E543F);
  static const dangerInk = Color(0xFF744950);

  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [background, background, background],
    stops: [0, .55, 1],
  );

  static Color foreground(Color accent) {
    if (accent == amber) return amberInk;
    if (accent == teal) return tealInk;
    if (accent == danger) return dangerInk;
    if (accent == brandLight) return brand;
    return accent;
  }
}

abstract final class TeachVisionTheme {
  static const systemOverlay = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: AppColors.background,
    systemNavigationBarIconBrightness: Brightness.dark,
  );

  static ThemeData get light {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.brand,
          brightness: Brightness.light,
        ).copyWith(
          primary: AppColors.brand,
          onPrimary: AppColors.onDark,
          primaryContainer: AppColors.surfaceTint,
          onPrimaryContainer: AppColors.purple,
          secondary: AppColors.gold,
          onSecondary: AppColors.onDark,
          secondaryContainer: const Color(0xFFE9EEF1),
          onSecondaryContainer: AppColors.brand,
          tertiary: AppColors.teal,
          onTertiary: AppColors.onDark,
          surface: AppColors.surface,
          surfaceTint: Colors.transparent,
          surfaceDim: AppColors.surface,
          surfaceBright: AppColors.surface,
          surfaceContainerLowest: AppColors.surface,
          surfaceContainerLow: AppColors.surface,
          surfaceContainer: AppColors.surface,
          surfaceContainerHigh: AppColors.surface,
          surfaceContainerHighest: AppColors.surface,
          onSurface: AppColors.ink,
          onSurfaceVariant: AppColors.muted,
          outline: AppColors.outline,
          outlineVariant: AppColors.border,
          error: AppColors.dangerInk,
          onError: AppColors.onDark,
        );
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: 'Roboto',
      colorScheme: scheme,
    );
    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.outline),
    );

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.surface,
      textTheme: base.textTheme
          .apply(bodyColor: AppColors.ink, displayColor: AppColors.ink)
          .copyWith(
            headlineLarge: base.textTheme.headlineLarge!.copyWith(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
            headlineMedium: base.textTheme.headlineMedium!.copyWith(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
            headlineSmall: base.textTheme.headlineSmall!.copyWith(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
            titleLarge: base.textTheme.titleLarge!.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
      dividerColor: AppColors.border,
      cardTheme: const CardThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
      ),
      popupMenuTheme: const PopupMenuThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.ink,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: systemOverlay,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: const Color(0xFFE9EEF1),
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            color: states.contains(WidgetState.selected)
                ? AppColors.gold
                : AppColors.muted,
            fontSize: 11,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? AppColors.gold
                : AppColors.muted,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          backgroundColor: AppColors.gold,
          foregroundColor: AppColors.onDark,
          disabledBackgroundColor: AppColors.border,
          disabledForegroundColor: AppColors.muted,
          textStyle: const TextStyle(
            fontFamily: 'Roboto',
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: AppColors.brand,
          backgroundColor: AppColors.surfaceTint,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          side: const BorderSide(color: AppColors.brand),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: AppColors.brand,
          backgroundColor: AppColors.surfaceTint,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceTint,
        labelStyle: const TextStyle(color: AppColors.muted),
        hintStyle: const TextStyle(color: AppColors.muted),
        prefixIconColor: AppColors.brand,
        border: fieldBorder,
        enabledBorder: fieldBorder,
        focusedBorder: fieldBorder.copyWith(
          borderSide: const BorderSide(color: AppColors.brand, width: 1.5),
        ),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        modalBackgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppColors.purple,
        contentTextStyle: TextStyle(
          color: AppColors.onDark,
          fontFamily: 'Roboto',
        ),
        actionTextColor: AppColors.onDark,
        behavior: SnackBarBehavior.floating,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.brand,
        linearTrackColor: AppColors.surfaceTint,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: AppColors.brand,
        selectionColor: AppColors.brand.withValues(alpha: .18),
        selectionHandleColor: AppColors.brand,
      ),
    );
  }
}
