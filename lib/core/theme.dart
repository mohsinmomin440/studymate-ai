import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'glass.dart';

/// "Ocean Glass" colours, taken from the reference design: dark slate-navy
/// background with sky-blue glow, smoky blue glass cards, mint-lime progress,
/// blue→lime and magenta→coral gradient buttons.
class AppColors {
  const AppColors._();

  static const primary = Color(0xFF3FA6D6); // sky blue
  static const primaryLight = Color(0xFF5BB8E3); // sky blue for dark mode
  static const primaryDeep = Color(0xFF1D6C97); // deep sea blue (light mode)
  static const lime = Color(0xFFB4FB95); // progress green
  static const limeDeep = Color(0xFF6FBF4E); // lime that reads on light backgrounds
  static const teal = Color(0xFF34A0A2);
  static const purple = Color(0xFF665A95);
  static const pink = Color(0xFFD9557C); // magenta-coral
  static const success = Color(0xFF56C95A);
  static const warning = Color(0xFFF5A524);
  static const danger = Color(0xFFF26B6B);

  /// Background (top → bottom): sky glow, slate navy, blue glow.
  static const darkBg = [
    Color(0xFF3F9DCB),
    Color(0xFF1F3550),
    Color(0xFF1C2B42),
    Color(0xFF1F3A55),
    Color(0xFF3A8DB8),
  ];
  static const lightBg = [
    Color(0xFF9FD4F1),
    Color(0xFFDDEEF8),
    Color(0xFFEFF5FA),
    Color(0xFFDDEEF8),
    Color(0xFFA9D8F1),
  ];

  /// Colours a student can pick for a subject.
  static const subjectPalette = <Color>[
    Color(0xFF3FA6D6),
    Color(0xFF34A0A2),
    Color(0xFF5A4EFC),
    Color(0xFF6FBF4E),
    Color(0xFFFA7671),
    Color(0xFFF5A524),
    Color(0xFFA63273),
    Color(0xFF665A95),
  ];

  /// Main button gradient ("AI Study Plan", "Generate Schedule").
  static const gradient = LinearGradient(
    colors: [Color(0xFF1D6C97), Color(0xFF4F8E95), Color(0xFF8FBCA2), Color(0xFFC6E3AE)],
    stops: [0, 0.45, 0.75, 1],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  /// Second button gradient ("Study Now").
  static const hotGradient = LinearGradient(
    colors: [Color(0xFFA63273), Color(0xFFCB4F7E), Color(0xFFFA7671)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  /// Teal-blue card ("AI Study Tip") used for hero cards.
  static const tipGradient = LinearGradient(
    colors: [Color(0xFF115174), Color(0xFF21839E), Color(0xFF3E9DB9)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Mint-lime progress bar fill.
  static const progressGradient = LinearGradient(
    colors: [Color(0xFFA8E587), Color(0xFFB4FB95)],
  );
}

/// Icons a student can pick for a subject, stored by name in the database.
const subjectIcons = <String, IconData>{
  'book': Icons.menu_book_rounded,
  'code': Icons.code_rounded,
  'math': Icons.calculate_rounded,
  'science': Icons.science_rounded,
  'database': Icons.storage_rounded,
  'network': Icons.lan_rounded,
  'language': Icons.translate_rounded,
  'business': Icons.business_center_rounded,
  'design': Icons.brush_rounded,
  'globe': Icons.public_rounded,
};

IconData subjectIcon(String name) =>
    subjectIcons[name] ?? Icons.menu_book_rounded;

/// Glass colours for the current brightness.
class Glass {
  const Glass._();

  /// Flat glass fill (cards, chips, inputs).
  static Color fill(bool dark) =>
      dark ? const Color(0xFF7FA3C4).withValues(alpha: 0.16) : Colors.white.withValues(alpha: 0.55);

  /// Top / bottom colours of the glass gradient used by GlassCard.
  static List<Color> gradient(bool dark) => dark
      ? [const Color(0xFF6E9CC0).withValues(alpha: 0.30), const Color(0xFF8A9BB3).withValues(alpha: 0.12)]
      : [Colors.white.withValues(alpha: 0.80), Colors.white.withValues(alpha: 0.45)];

  static Color border(bool dark) => Colors.white.withValues(alpha: dark ? 0.10 : 0.85);
  static Color sheet(bool dark) =>
      dark ? const Color(0xFF1E3048).withValues(alpha: 0.94) : const Color(0xFFF3F8FC).withValues(alpha: 0.94);
  static Color solid(bool dark) => dark ? const Color(0xFF22344C) : Colors.white;

  /// Empty part of progress bars.
  static Color track(bool dark) => dark ? const Color(0xFF2F455A) : const Color(0xFFCADCE9);
}

class AppTheme {
  const AppTheme._();

  // Built once and reused (building a theme every frame is wasteful).
  static final ThemeData _light = _build(Brightness.light);
  static final ThemeData _dark = _build(Brightness.dark);
  static ThemeData light() => _light;
  static ThemeData dark() => _dark;

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final text = isDark ? const Color(0xFFEEF4F8) : const Color(0xFF12263A);
    final muted = isDark ? const Color(0xFF93ABBD) : const Color(0xFF587085);
    final primary = isDark ? AppColors.primaryLight : AppColors.primaryDeep;
    final fill = Glass.fill(isDark);
    final border = Glass.border(isDark);
    final solid = Glass.solid(isDark);

    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primaryDeep,
      brightness: brightness,
    ).copyWith(
      primary: primary,
      onPrimary: isDark ? const Color(0xFF06243A) : Colors.white,
      secondary: AppColors.teal,
      tertiary: AppColors.lime,
      surface: solid,
      onSurface: text,
      onSurfaceVariant: muted,
      surfaceContainerLowest: solid,
      surfaceContainerLow: solid,
      surfaceContainer: solid,
      surfaceContainerHigh: isDark ? const Color(0xFF2A3E57) : const Color(0xFFE6F0F7),
      surfaceContainerHighest: isDark ? const Color(0xFF324862) : const Color(0xFFDCE8F2),
      outlineVariant: text.withValues(alpha: 0.10),
      error: AppColors.danger,
    );

    final base = ThemeData(brightness: brightness, useMaterial3: true, fontFamily: 'Urbanist');
    TextStyle u(double size, FontWeight w) => TextStyle(fontFamily: 'Urbanist', fontSize: size, fontWeight: w);
    final textTheme = base.textTheme
        .apply(fontFamily: 'Urbanist')
        .copyWith(
          displaySmall: u(56, FontWeight.w700),
          headlineMedium: u(28, FontWeight.w700),
          headlineSmall: u(24, FontWeight.w700),
          titleLarge: u(20, FontWeight.w700),
          titleMedium: u(17, FontWeight.w700),
          bodyLarge: u(16, FontWeight.w500),
          bodyMedium: u(14.5, FontWeight.w500),
          bodySmall: u(13, FontWeight.w500),
          labelLarge: u(15, FontWeight.w600),
        )
        .apply(bodyColor: text, displayColor: text);

    final radius = BorderRadius.circular(18);
    OutlineInputBorder outline(Color c, [double w = 1]) =>
        OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: c, width: w));

    return base.copyWith(
      colorScheme: scheme,
      // Screens are transparent; AppBackground (in main.dart) paints behind them.
      scaffoldBackgroundColor: Colors.transparent,
      canvasColor: solid,
      textTheme: textTheme,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: GlassPageTransitions(),
          TargetPlatform.iOS: GlassPageTransitions(),
          TargetPlatform.windows: GlassPageTransitions(),
          TargetPlatform.macOS: GlassPageTransitions(),
          TargetPlatform.linux: GlassPageTransitions(),
        },
      ),
      // Round glass back button, like the reference.
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (_) => const GlassCircleIcon(Icons.arrow_back_ios_new_rounded),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: WidgetStateColor.resolveWith((s) => s.contains(WidgetState.scrolledUnder) ? (isDark ? const Color(0xF21C2B42) : const Color(0xF2E4F1FA)) : Colors.transparent),
        foregroundColor: text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: fill,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: border),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: muted,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(24))),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? const Color(0xFF7FA3C4).withValues(alpha: 0.14) : Colors.white.withValues(alpha: 0.7),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        border: outline(Colors.transparent),
        enabledBorder: outline(isDark ? Colors.transparent : border),
        focusedBorder: outline(primary, 1.4),
        errorBorder: outline(AppColors.danger),
        focusedErrorBorder: outline(AppColors.danger, 1.4),
        hintStyle: TextStyle(color: muted),
        labelStyle: TextStyle(color: muted),
        prefixIconColor: muted,
        suffixIconColor: muted,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primaryDeep,
          foregroundColor: Colors.white,
          minimumSize: const Size(64, 54),
          shape: const StadiumBorder(),
          textStyle: u(16, FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: text,
          minimumSize: const Size(64, 54),
          shape: const StadiumBorder(),
          backgroundColor: fill,
          side: BorderSide(color: text.withValues(alpha: 0.18)),
          textStyle: u(16, FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: text,
          textStyle: u(15, FontWeight.w600),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: fill,
          foregroundColor: text,
          selectedBackgroundColor: isDark ? Colors.white.withValues(alpha: 0.22) : AppColors.primaryDeep,
          selectedForegroundColor: Colors.white,
          side: BorderSide(color: text.withValues(alpha: 0.18)),
        ),
      ),
      // Outlined pill chips; the selected one is a lighter filled pill.
      chipTheme: ChipThemeData(
        backgroundColor: Colors.transparent,
        selectedColor: isDark ? Colors.white.withValues(alpha: 0.22) : AppColors.primaryDeep.withValues(alpha: 0.15),
        checkmarkColor: AppColors.success,
        labelStyle: TextStyle(fontFamily: 'Urbanist', fontSize: 15, fontWeight: FontWeight.w600, color: text),
        shape: const StadiumBorder(),
        side: BorderSide(color: text.withValues(alpha: 0.22)),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primaryDeep,
        foregroundColor: Colors.white,
        elevation: 6,
        shape: StadiumBorder(),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.transparent,
        indicatorColor: isDark ? Colors.white.withValues(alpha: 0.16) : AppColors.primaryDeep.withValues(alpha: 0.14),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 68,
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(color: s.contains(WidgetState.selected) ? (isDark ? AppColors.lime : AppColors.primaryDeep) : muted),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => TextStyle(fontFamily: 'Urbanist', 
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: s.contains(WidgetState.selected) ? text : muted,
          ),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        // showAppSheet draws its own frosted glass panel.
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Glass.sheet(isDark),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: BorderSide(color: border),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: solid,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      datePickerTheme: DatePickerThemeData(backgroundColor: solid, surfaceTintColor: Colors.transparent),
      timePickerTheme: TimePickerThemeData(backgroundColor: solid),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? const Color(0xFF2A4058) : const Color(0xFF12263A),
        contentTextStyle: const TextStyle(fontFamily: 'Urbanist', color: Colors.white, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.success : Colors.transparent,
        ),
        side: BorderSide(color: muted, width: 1.6),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: isDark ? AppColors.lime : AppColors.limeDeep,
        thumbColor: isDark ? AppColors.lime : AppColors.limeDeep,
        inactiveTrackColor: Glass.track(isDark),
        valueIndicatorColor: AppColors.primaryDeep,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: primary),
      tabBarTheme: TabBarThemeData(labelColor: text, unselectedLabelColor: muted),
      dividerTheme: DividerThemeData(color: text.withValues(alpha: 0.08), space: 1),
    );
  }
}

/// SharedPreferences instance, provided in main().
final prefsProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('prefsProvider must be overridden'),
);

/// Light / dark / system mode, remembered between launches.
class ThemeModeNotifier extends Notifier<ThemeMode> {
  static const _key = 'theme_mode';

  @override
  ThemeMode build() {
    final saved = ref.watch(prefsProvider).getString(_key);
    return ThemeMode.values.firstWhere(
      (m) => m.name == saved,
      orElse: () => ThemeMode.system,
    );
  }

  void set(ThemeMode mode) {
    state = mode;
    ref.read(prefsProvider).setString(_key, mode.name);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);
