import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

abstract final class AppSpace {
  static const xs = 4.0, sm = 8.0, md = 12.0, page = 16.0, lg = 24.0, xl = 32.0;
  static const radius = 14.0, touch = 48.0;
}

abstract final class AppType {
  static const page = TextStyle(
    fontFamily: 'Roboto',
    fontSize: 22,
    height: 1.2,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
  );
  static const section = TextStyle(
    fontFamily: 'Roboto',
    fontSize: 16,
    height: 1.3,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
  );
  static const action = TextStyle(
    fontFamily: 'Roboto',
    fontSize: 14,
    height: 1.3,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
  );
  static const supporting = TextStyle(
    fontFamily: 'Roboto',
    fontSize: 13,
    height: 1.35,
    color: AppColors.muted,
    letterSpacing: 0,
  );
}

/// Forest actions, sage navigation and mint surfaces share one green palette.
abstract final class AppColors {
  static const deep = Color(0xFF24372D);
  static const purple = Color(0xFF193E2E);
  static const brand = Color(0xFF176449);
  static const brandLight = Color(0xFF50745E);
  static const gold = Color(0xFF176449);
  static const teal = Color(0xFF377653);
  static const danger = Color(0xFF82565D);
  static const amber = Color(0xFF8D745B);

  static const background = Color(0xFFF1F7F3);
  static const surface = Colors.white;
  static const navigation = Color(0xFFE3EFE7);
  static const section = Color(0xFFD7EBDD);
  static const selected = Color(0xFFBADDC7);
  static const mint = Color(0xFFEBF6EE);
  static const surfaceTint = Color(0xFFF8FCF9);
  static const ink = Color(0xFF24372D);
  static const body = Color(0xFF42594B);
  static const muted = Color(0xFF526559);
  static const border = Color(0xFFCFDED3);
  static const outline = Color(0xFF6A8172);
  static const onDark = Colors.white;
  static const onDarkMuted = Color(0xB3FFFFFF);
  static const glass = Color(0x12FFFFFF);
  static const glassBorder = Color(0x1FFFFFFF);

  // Darker status foregrounds keep small labels readable on light surfaces.
  static const tealInk = Color(0xFF27613F);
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
          primaryContainer: AppColors.section,
          onPrimaryContainer: AppColors.purple,
          secondary: AppColors.gold,
          onSecondary: AppColors.onDark,
          secondaryContainer: AppColors.selected,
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
            headlineLarge: AppType.page.copyWith(color: AppColors.ink),
            headlineMedium: AppType.page.copyWith(color: AppColors.ink),
            headlineSmall: AppType.page.copyWith(color: AppColors.ink),
            titleLarge: AppType.page.copyWith(color: AppColors.ink),
            titleMedium: AppType.section.copyWith(color: AppColors.ink),
            labelLarge: AppType.action,
            bodySmall: AppType.supporting,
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
        backgroundColor: AppColors.navigation,
        foregroundColor: AppColors.ink,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: systemOverlay,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.navigation,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.selected,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            color: states.contains(WidgetState.selected)
                ? AppColors.gold
                : AppColors.muted,
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w600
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
      navigationRailTheme: const NavigationRailThemeData(
        backgroundColor: AppColors.navigation,
        indicatorColor: AppColors.selected,
        selectedIconTheme: IconThemeData(color: AppColors.brand),
        unselectedIconTheme: IconThemeData(color: AppColors.muted),
        selectedLabelTextStyle: TextStyle(
          fontFamily: 'Roboto',
          color: AppColors.brand,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelTextStyle: TextStyle(
          fontFamily: 'Roboto',
          color: AppColors.muted,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surface,
        selectedColor: AppColors.selected,
        checkmarkColor: AppColors.brand,
        labelStyle: AppType.action.copyWith(color: AppColors.brand),
        side: const BorderSide(color: AppColors.outline),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(44, 44),
          backgroundColor: AppColors.gold,
          foregroundColor: AppColors.onDark,
          disabledBackgroundColor: AppColors.border,
          disabledForegroundColor: AppColors.muted,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          textStyle: AppType.action,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(44, 44),
          foregroundColor: AppColors.brand,
          backgroundColor: AppColors.surfaceTint,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          side: const BorderSide(color: AppColors.brand),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(44, 44),
          foregroundColor: AppColors.brand,
          backgroundColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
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
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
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
        linearTrackColor: AppColors.section,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: AppColors.brand,
        selectionColor: AppColors.brand.withValues(alpha: .18),
        selectionHandleColor: AppColors.brand,
      ),
    );
  }
}
