/*
 *
 *  * Copyright (c) 2024 Mindful (https://github.com/akaMrNagar/Mindful)
 *  * Author : Pawan Nagar (https://github.com/akaMrNagar)
 *  *
 *  * This source code is licensed under the GPL-2.0 license license found in the
 *  * LICENSE file in the root directory of this source tree.
 *
 */

import 'package:flutter/material.dart';
import 'package:mindful/ui/transitions/default_page_transition_builder.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// Mindful "Aurora" design language.
///
/// A dark-first, glassy, high-contrast visual system with electric gradients,
/// generous radii and bold geometric type. Light mode is a softer, paper-like
/// mirror of the same language.
class AppTheme {
  AppTheme._();

  // ---------------------------------------------------------------------------
  // Core palette
  // ---------------------------------------------------------------------------

  static const Color violet = Color(0xFF8B5CF6);
  static const Color iris = Color(0xFF6366F1);
  static const Color cyan = Color(0xFF22D3EE);
  static const Color pink = Color(0xFFF472B6);
  static const Color lime = Color(0xFFBEF264);
  static const Color coral = Color(0xFFFF5C7A);

  static const Color ink = Color(0xFF07060D);
  static const Color inkSoft = Color(0xFF0D0B16);
  static const Color inkCard = Color(0xFF141120);
  static const Color paper = Color(0xFFF6F4FF);

  static const Color _white = Colors.white;

  // ---------------------------------------------------------------------------
  // Gradients
  // ---------------------------------------------------------------------------

  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF7C3AED), Color(0xFF6366F1), Color(0xFF22D3EE)],
  );

  static const LinearGradient hotGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF472B6), Color(0xFFA855F7)],
  );

  static const LinearGradient mintGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFBEF264), Color(0xFF22D3EE)],
  );

  static const LinearGradient sunsetGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF8A5B), Color(0xFFF472B6)],
  );

  static const LinearGradient glassGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0x14FFFFFF), Color(0x05FFFFFF)],
  );

  // ---------------------------------------------------------------------------
  // Shape & motion tokens
  // ---------------------------------------------------------------------------

  static const double radiusSm = 14;
  static const double radiusMd = 20;
  static const double radiusLg = 28;
  static const double radiusXl = 36;

  static BorderRadius get cardRadius => BorderRadius.circular(radiusLg);

  static List<BoxShadow> glow(Color color, {double opacity = 0.28}) => [
        BoxShadow(
          color: color.withValues(alpha: opacity),
          blurRadius: 32,
          spreadRadius: -6,
          offset: const Offset(0, 14),
        ),
      ];

  static final ShimmerEffect _kShimmerEffect = ShimmerEffect(
    highlightColor: _white.withValues(alpha: 0.16),
    baseColor: _white.withValues(alpha: 0.05),
  );

  /// Custom transition for page routes
  static const _kPageTransitionTheme = PageTransitionsTheme(
    builders: {TargetPlatform.android: DefaultPageTransitionsBuilder()},
  );

  static final materialColors = <String, MaterialColor>{
    'Amber': Colors.amber,
    'Blue': Colors.blue,
    'Blue Grey': Colors.blueGrey,
    'Brown': Colors.brown,
    'Cyan': Colors.cyan,
    'Deep Orange': Colors.deepOrange,
    'Deep Purple': Colors.deepPurple,
    'Green': Colors.green,
    'Grey': Colors.grey,
    'Indigo': Colors.indigo,
    'Light Blue': Colors.lightBlue,
    'Light Green': Colors.lightGreen,
    'Lime': Colors.lime,
    'Orange': Colors.orange,
    'Pink': Colors.pink,
    'Purple': Colors.purple,
    'Red': Colors.red,
    'Teal': Colors.teal,
    'Yellow': Colors.yellow,
  };

  // ---------------------------------------------------------------------------
  // Themes
  // ---------------------------------------------------------------------------

  static ThemeData darkTheme({Color? seedColor, required bool isAmoled}) {
    final accent = seedColor ?? violet;
    final surface = isAmoled ? Colors.black : ink;
    final surfaceLow = isAmoled ? const Color(0xFF050508) : inkSoft;
    final surfaceCard = isAmoled ? const Color(0xFF0B0B10) : inkCard;
    final surfaceHigh = isAmoled ? const Color(0xFF111117) : const Color(0xFF1A1528);
    final surfaceHighest =
        isAmoled ? const Color(0xFF18181F) : const Color(0xFF221B36);

    final scheme = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: Brightness.dark,
    ).copyWith(
      primary: accent,
      onPrimary: _white,
      primaryContainer: accent.withValues(alpha: 0.20),
      onPrimaryContainer: const Color(0xFFF5F3FF),
      secondary: cyan,
      onSecondary: ink,
      secondaryContainer: const Color(0xFF12313A),
      onSecondaryContainer: const Color(0xFFCFFAFE),
      tertiary: pink,
      onTertiary: ink,
      tertiaryContainer: const Color(0xFF3A1728),
      onTertiaryContainer: const Color(0xFFFCE7F3),
      error: coral,
      onError: _white,
      surface: surface,
      onSurface: const Color(0xFFF5F3FF),
      onSurfaceVariant: const Color(0xFFA9A3C2),
      surfaceContainerLowest: isAmoled ? Colors.black : const Color(0xFF08070F),
      surfaceContainerLow: surfaceLow,
      surfaceContainer: surfaceCard,
      surfaceContainerHigh: surfaceHigh,
      surfaceContainerHighest: surfaceHighest,
      outline: const Color(0xFF3B3452),
      outlineVariant: const Color(0xFF272136),
      inverseSurface: const Color(0xFFF5F3FF),
      onInverseSurface: ink,
      inversePrimary: const Color(0xFF6D28D9),
      shadow: Colors.black,
      scrim: Colors.black,
    );

    return _build(
      scheme: scheme,
      isDark: true,
      skeleton: SkeletonizerConfigData.dark(effect: _kShimmerEffect),
    );
  }

  static ThemeData lightTheme({Color? seedColor}) {
    final accent = seedColor ?? violet;
    final scheme = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: Brightness.light,
    ).copyWith(
      primary: accent,
      onPrimary: _white,
      primaryContainer: const Color(0xFFEDE9FE),
      onPrimaryContainer: const Color(0xFF3B1D74),
      secondary: const Color(0xFF0891B2),
      onSecondary: _white,
      secondaryContainer: const Color(0xFFCFFAFE),
      onSecondaryContainer: const Color(0xFF083344),
      tertiary: const Color(0xFFDB2777),
      onTertiary: _white,
      tertiaryContainer: const Color(0xFFFCE7F3),
      onTertiaryContainer: const Color(0xFF500724),
      error: const Color(0xFFE11D48),
      onError: _white,
      surface: paper,
      onSurface: const Color(0xFF151221),
      onSurfaceVariant: const Color(0xFF6B647F),
      surfaceContainerLowest: _white,
      surfaceContainerLow: const Color(0xFFFBF9FF),
      surfaceContainer: _white,
      surfaceContainerHigh: const Color(0xFFF1EDFB),
      surfaceContainerHighest: const Color(0xFFE9E3F7),
      outline: const Color(0xFFCBC3DD),
      outlineVariant: const Color(0xFFE4DEF0),
      inverseSurface: const Color(0xFF151221),
      onInverseSurface: _white,
      inversePrimary: const Color(0xFFC4B5FD),
      shadow: const Color(0xFF2E1065),
      scrim: Colors.black,
    );

    return _build(
      scheme: scheme,
      isDark: false,
      skeleton: SkeletonizerConfigData(effect: _kShimmerEffect),
    );
  }

  static ThemeData _build({
    required ColorScheme scheme,
    required bool isDark,
    required SkeletonizerConfigData skeleton,
  }) {
    final borderColor = isDark
        ? _white.withValues(alpha: 0.08)
        : scheme.outlineVariant.withValues(alpha: 0.7);
    final base = ThemeData(
      useMaterial3: true,
      brightness: scheme.brightness,
      colorScheme: scheme,
    );

    final text = base.textTheme
        .apply(
          fontFamily: 'SpaceGrotesk',
          fontFamilyFallback: const ['Inter'],
          bodyColor: scheme.onSurface,
          displayColor: scheme.onSurface,
        )
        .copyWith(
          displayLarge: base.textTheme.displayLarge?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -2.4,
            height: 1.02,
          ),
          displayMedium: base.textTheme.displayMedium?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -1.8,
            height: 1.04,
          ),
          displaySmall: base.textTheme.displaySmall?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -1.2,
            height: 1.08,
          ),
          headlineLarge: base.textTheme.headlineLarge?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.8,
          ),
          headlineMedium: base.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.6,
          ),
          headlineSmall: base.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: -0.4,
          ),
          titleLarge: base.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
          ),
          titleMedium: base.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
          ),
          bodyLarge: base.textTheme.bodyLarge?.copyWith(
            fontFamily: 'Inter',
            height: 1.45,
            letterSpacing: -0.1,
          ),
          bodyMedium: base.textTheme.bodyMedium?.copyWith(
            fontFamily: 'Inter',
            height: 1.45,
            letterSpacing: -0.1,
          ),
          bodySmall: base.textTheme.bodySmall?.copyWith(
            fontFamily: 'Inter',
            height: 1.4,
          ),
          labelLarge: base.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
          labelMedium: base.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
          ),
        );

    return base.copyWith(
      textTheme: text,
      scaffoldBackgroundColor: scheme.surface,
      canvasColor: scheme.surface,
      pageTransitionsTheme: _kPageTransitionTheme,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarThemeData(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge,
        iconTheme: IconThemeData(color: scheme.onSurface),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLg),
          side: BorderSide(color: borderColor),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 66,
        indicatorColor: scheme.primary.withValues(alpha: isDark ? 0.18 : 0.12),
        indicatorShape: const StadiumBorder(),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 24,
            color: states.contains(WidgetState.selected)
                ? scheme.primary
                : scheme.onSurfaceVariant,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => text.labelSmall?.copyWith(
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? scheme.primary
                : scheme.onSurfaceVariant,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
          textStyle: text.labelLarge,
          shape: const StadiumBorder(),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.onSurface,
          side: BorderSide(color: borderColor),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
          textStyle: text.labelLarge,
          shape: const StadiumBorder(),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          textStyle: text.labelLarge,
          shape: const StadiumBorder(),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: scheme.onSurface,
          highlightColor: scheme.primary.withValues(alpha: 0.12),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 0,
        highlightElevation: 0,
        shape: const StadiumBorder(),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: scheme.surfaceContainerHigh,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        hintStyle: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: BorderSide(color: scheme.error),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLg),
          side: BorderSide(color: borderColor),
        ),
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyMedium,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        modalBackgroundColor: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        showDragHandle: true,
        dragHandleColor: scheme.outlineVariant,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(radiusXl)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.surfaceContainerHighest,
        contentTextStyle: text.bodyMedium,
        elevation: 0,
        insetPadding: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          side: BorderSide(color: borderColor),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
        selectedColor: scheme.primary.withValues(alpha: isDark ? 0.22 : 0.14),
        disabledColor: scheme.surfaceContainer,
        side: BorderSide(color: borderColor),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        labelStyle: text.labelMedium,
        secondaryLabelStyle: text.labelMedium,
        brightness: scheme.brightness,
      ),
      dividerTheme: DividerThemeData(
        color: borderColor,
        thickness: 1,
        space: 1,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? _white
              : scheme.onSurfaceVariant,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.surfaceContainerHighest,
        ),
        trackOutlineColor: WidgetStatePropertyAll(borderColor),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? scheme.primary
              : Colors.transparent,
        ),
        checkColor: const WidgetStatePropertyAll(_white),
        side: BorderSide(color: scheme.outline),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
        ),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.onSurfaceVariant,
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: scheme.primary,
        inactiveTrackColor: scheme.surfaceContainerHighest,
        thumbColor: _white,
        overlayColor: scheme.primary.withValues(alpha: 0.16),
        trackHeight: 6,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.surfaceContainerHighest,
        circularTrackColor: scheme.surfaceContainerHighest,
        refreshBackgroundColor: scheme.surfaceContainerHigh,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: scheme.onSurfaceVariant,
        textColor: scheme.onSurface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMd),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor),
        ),
        textStyle: text.bodySmall,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: scheme.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          side: BorderSide(color: borderColor),
        ),
        textStyle: text.bodyMedium,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: scheme.primary,
        selectionColor: scheme.primary.withValues(alpha: 0.28),
        selectionHandleColor: scheme.primary,
      ),
      extensions: [skeleton],
    );
  }
}
