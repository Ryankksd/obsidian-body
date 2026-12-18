import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

abstract final class AppTheme {
  static const String displayFont = 'Sora';
  static const String bodyFont = 'Inter';

  static TextTheme _textTheme(Color primary, Color secondary) {
    TextStyle display(double size, FontWeight w, {double ls = -0.5}) => TextStyle(
          fontFamily: displayFont,
          fontSize: size,
          fontWeight: w,
          letterSpacing: ls,
          color: primary,
          height: 1.1,
        );
    TextStyle body(double size, FontWeight w, {Color? c, double ls = 0}) => TextStyle(
          fontFamily: bodyFont,
          fontSize: size,
          fontWeight: w,
          letterSpacing: ls,
          color: c ?? primary,
          height: 1.4,
        );
    return TextTheme(
      displayLarge: display(52, FontWeight.w800, ls: -1.5),
      displayMedium: display(40, FontWeight.w800, ls: -1.2),
      displaySmall: display(32, FontWeight.w700, ls: -0.8),
      headlineLarge: display(28, FontWeight.w700),
      headlineMedium: display(24, FontWeight.w700),
      headlineSmall: display(20, FontWeight.w700, ls: -0.3),
      titleLarge: display(18, FontWeight.w600, ls: -0.2),
      titleMedium: body(16, FontWeight.w600),
      titleSmall: body(14, FontWeight.w600),
      bodyLarge: body(16, FontWeight.w400),
      bodyMedium: body(14, FontWeight.w400),
      bodySmall: body(12, FontWeight.w400, c: secondary),
      labelLarge: body(14, FontWeight.w600, ls: 0.2),
      labelMedium: body(12, FontWeight.w600, c: secondary, ls: 0.4),
      labelSmall: body(11, FontWeight.w600, c: secondary, ls: 0.8),
    );
  }

  /// Tipografia um pouco mais enxuta para celular: títulos e números menores,
  /// texto corrido igual (continua fácil de ler). Cabe mais na tela sem
  /// precisar rolar tanto.
  static TextTheme compact(TextTheme t) {
    TextStyle? k(TextStyle? s, double size) => s?.copyWith(fontSize: size);
    return t.copyWith(
      displayLarge: k(t.displayLarge, 44),
      displayMedium: k(t.displayMedium, 34),
      displaySmall: k(t.displaySmall, 28),
      headlineLarge: k(t.headlineLarge, 24),
      headlineMedium: k(t.headlineMedium, 21),
      headlineSmall: k(t.headlineSmall, 18),
      titleLarge: k(t.titleLarge, 17),
      titleMedium: k(t.titleMedium, 15),
    );
  }

  static ThemeData dark() {
    const scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: AppColors.lava,
      onPrimary: Color(0xFF1A0A02),
      primaryContainer: Color(0xFF3A1606),
      onPrimaryContainer: AppColors.ember,
      secondary: AppColors.sheen,
      onSecondary: AppColors.obsidian0,
      secondaryContainer: Color(0xFF26223A),
      onSecondaryContainer: Color(0xFFD9D3FF),
      tertiary: AppColors.ember,
      onTertiary: AppColors.obsidian0,
      error: AppColors.danger,
      onError: AppColors.obsidian0,
      surface: AppColors.obsidian1,
      onSurface: AppColors.textPrimary,
      onSurfaceVariant: AppColors.textSecondary,
      surfaceContainerLowest: AppColors.obsidian0,
      surfaceContainerLow: Color(0xFF0F0F12),
      surfaceContainer: AppColors.obsidian1,
      surfaceContainerHigh: AppColors.obsidian2,
      surfaceContainerHighest: AppColors.obsidian3,
      outline: AppColors.obsidian4,
      outlineVariant: AppColors.obsidian3,
      shadow: Colors.black,
      inverseSurface: AppColors.textPrimary,
      onInverseSurface: AppColors.obsidian0,
      inversePrimary: AppColors.magma,
    );
    return _build(scheme, _textTheme(AppColors.textPrimary, AppColors.textSecondary));
  }

  static ThemeData light() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.magma,
      onPrimary: Colors.white,
      primaryContainer: Color(0xFFFFDCCB),
      onPrimaryContainer: Color(0xFF3A1606),
      secondary: Color(0xFF5B4FA8),
      onSecondary: Colors.white,
      secondaryContainer: Color(0xFFE5E0FF),
      onSecondaryContainer: Color(0xFF1C1640),
      tertiary: Color(0xFFB36A00),
      onTertiary: Colors.white,
      error: Color(0xFFBA1A1A),
      onError: Colors.white,
      surface: AppColors.basalt1,
      onSurface: AppColors.ink,
      onSurfaceVariant: Color(0xFF55535E),
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: AppColors.basalt0,
      surfaceContainer: AppColors.basalt0,
      surfaceContainerHigh: AppColors.basalt2,
      surfaceContainerHighest: Color(0xFFDCD8D2),
      outline: Color(0xFFB9B5AE),
      outlineVariant: Color(0xFFDCD8D2),
      shadow: Colors.black,
      inverseSurface: AppColors.obsidian1,
      onInverseSurface: AppColors.textPrimary,
      inversePrimary: AppColors.ember,
    );
    return _build(scheme, _textTheme(AppColors.ink, const Color(0xFF55535E)));
  }

  static ThemeData _build(ColorScheme scheme, TextTheme text) {
    final isDark = scheme.brightness == Brightness.dark;
    final radius = BorderRadius.circular(16);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: scheme.brightness,
      scaffoldBackgroundColor: isDark ? AppColors.obsidian0 : AppColors.basalt0,
      fontFamily: bodyFont,
      textTheme: text,
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.headlineSmall,
        systemOverlayStyle: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.7)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          minimumSize: const Size(64, 52),
          textStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: 0.3),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.onSurface,
          minimumSize: const Size(64, 52),
          side: BorderSide(color: scheme.outline),
          textStyle: text.labelLarge,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: isDark ? AppColors.ember : scheme.primary,
          textStyle: text.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? AppColors.obsidian2 : Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.error),
        ),
        labelStyle: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        hintStyle: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant.withValues(alpha: 0.7)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
        selectedColor: scheme.primaryContainer,
        side: BorderSide(color: scheme.outlineVariant),
        labelStyle: text.labelMedium?.copyWith(color: scheme.onSurface),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        showCheckmark: false,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark ? AppColors.obsidian1 : Colors.white,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => text.labelSmall?.copyWith(
            color: s.contains(WidgetState.selected) ? scheme.primary : scheme.onSurfaceVariant,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            color: s.contains(WidgetState.selected) ? scheme.primary : scheme.onSurfaceVariant,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        selectedIconTheme: IconThemeData(color: scheme.primary),
        unselectedIconTheme: IconThemeData(color: scheme.onSurfaceVariant),
        selectedLabelTextStyle: text.labelMedium?.copyWith(color: scheme.primary),
        unselectedLabelTextStyle: text.labelMedium,
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, thickness: 1, space: 1),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: isDark ? AppColors.obsidian1 : Colors.white,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: isDark ? AppColors.obsidian2 : Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titleTextStyle: text.headlineSmall,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? AppColors.obsidian3 : AppColors.ink,
        contentTextStyle: text.bodyMedium?.copyWith(color: AppColors.textPrimary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? scheme.onPrimary : scheme.onSurfaceVariant,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? scheme.primary : scheme.surfaceContainerHighest,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? scheme.primary : Colors.transparent,
        ),
        side: BorderSide(color: scheme.outline, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.surfaceContainerHighest,
        circularTrackColor: scheme.surfaceContainerHighest,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: scheme.primary,
        thumbColor: scheme.primary,
        inactiveTrackColor: scheme.surfaceContainerHighest,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(color: AppColors.obsidian3, borderRadius: BorderRadius.circular(8)),
        textStyle: text.bodySmall?.copyWith(color: AppColors.textPrimary),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
        },
      ),
    );
  }
}
