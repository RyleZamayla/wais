import 'package:flutter/material.dart';

class AppColors {
  // Original WAIS palette: deep navy + teal. Do not mimic other apps' schemes.
  static const accent = Color(0xFF2EC4B6); // teal
  // The four colours of the WAIS mark: Wallet (cash, amber), Accounts (teal), Income (mint), Spending (rose).
  static const wallet = Color(0xFFFFB454);
  static const incomeBlue = Color(0xFF3DDC97); // name kept for compatibility; income = mint green
  static const expenseRed = Color(0xFFF0647E); // rose
  static const bg = Color(0xFF0F1A24);
  static const surface = Color(0xFF16242F);
  static const surfaceHigh = Color(0xFF1E3140);
  static const divider = Color(0xFF2A3E4E);
  static const muted = Color(0xFF8197A8);
  static const saturday = Color(0xFF8B9CFF);
  static const sunday = Color(0xFFF0647E);

  /// Chart palette: teal, indigo, violet, amber, sky, mint, pink, lime, slate.
  static const chart = [
    Color(0xFF2EC4B6), Color(0xFF6C7BFF), Color(0xFFB78CFF),
    Color(0xFFFFB454), Color(0xFF4FC3F7), Color(0xFF3DDC97),
    Color(0xFFF783AC), Color(0xFFB5D957), Color(0xFF90A4AE),
  ];
}

/// Colours that are not part of Material's ColorScheme. They differ between dark and light.
@immutable
class MoneyColors extends ThemeExtension<MoneyColors> {
  const MoneyColors({
    required this.income,
    required this.expense,
    required this.muted,
    required this.surfaceHigh,
    required this.divider,
    required this.warn,
    required this.row,
    required this.header,
  });
  final Color income, expense, muted, surfaceHigh, divider, warn;

  /// Background of a list row, and of the heading above a group of rows. Dark mode lifts the heading
  /// off the page; light mode does the reverse (white rows under a tinted heading).
  final Color row, header;

  @override
  MoneyColors copyWith({Color? income, Color? expense, Color? muted, Color? surfaceHigh, Color? divider, Color? warn, Color? row, Color? header}) => MoneyColors(
        income: income ?? this.income,
        expense: expense ?? this.expense,
        muted: muted ?? this.muted,
        surfaceHigh: surfaceHigh ?? this.surfaceHigh,
        divider: divider ?? this.divider,
        warn: warn ?? this.warn,
        row: row ?? this.row,
        header: header ?? this.header,
      );

  @override
  MoneyColors lerp(MoneyColors? other, double t) => this;

  static const dark = MoneyColors(
    income: AppColors.incomeBlue,
    expense: AppColors.expenseRed,
    muted: AppColors.muted,
    surfaceHigh: AppColors.surfaceHigh,
    divider: AppColors.divider,
    warn: AppColors.wallet,
    row: Colors.transparent,
    header: AppColors.surface,
  );

  /// Deeper tones so text keeps its contrast on a white background.
  static const light = MoneyColors(
    income: Color(0xFF16875A),
    expense: Color(0xFFD03A57),
    muted: Color(0xFF5B7080),
    surfaceHigh: Color(0xFFE3EBF1),
    divider: Color(0xFFD3DEE6),
    warn: Color(0xFFB36B00),
    row: Colors.white,
    header: Color(0xFFEBF0F4),
  );
}

extension MoneyColorsContext on BuildContext {
  MoneyColors get mc => Theme.of(this).extension<MoneyColors>()!;
}

/// How the app picks light or dark: 'system', 'light' or 'dark' (dark until chosen).
ThemeMode themeModeFor(String? saved) => switch (saved) {
      'system' => ThemeMode.system,
      'light' => ThemeMode.light,
      _ => ThemeMode.dark,
    };

/// The accent colours offered in Style settings. The first is the default. [color] is the dark-mode
/// accent (bright on navy); [light] is a deeper tone of the same hue that holds contrast on white.
const List<({String name, Color color, Color light})> kAccentChoices = [
  (name: 'Teal', color: Color(0xFF2EC4B6), light: Color(0xFF0E7C74)),
  (name: 'Indigo', color: Color(0xFF6C7BFF), light: Color(0xFF4152D6)),
  (name: 'Violet', color: Color(0xFFB78CFF), light: Color(0xFF7A4CD0)),
  (name: 'Pink', color: Color(0xFFF783AC), light: Color(0xFFC0306F)),
  (name: 'Amber', color: Color(0xFFFFB454), light: Color(0xFFA85F00)),
  (name: 'Sky', color: Color(0xFF4FC3F7), light: Color(0xFF0A6FB0)),
];

/// The light-mode tone for a dark-mode accent (a deepened version when it is not one of the choices).
Color lightAccentFor(Color accent) {
  for (final c in kAccentChoices) {
    if (c.color == accent) return c.light;
  }
  final hsl = HSLColor.fromColor(accent);
  return hsl.withLightness(hsl.lightness.clamp(0.0, 0.32)).toColor();
}

/// The accent for a saved choice (an index into [kAccentChoices]); the default if it is missing or invalid.
Color accentFor(String? saved) {
  final i = int.tryParse(saved ?? '');
  return (i != null && i >= 0 && i < kAccentChoices.length) ? kAccentChoices[i].color : kAccentChoices.first.color;
}

class AppTheme {
  static ThemeData dark({Color accent = AppColors.accent}) {
    // Text and icons on the accent: black on light accents (amber, sky), white on dark ones.
    final onAccent = ThemeData.estimateBrightnessForColor(accent) == Brightness.dark ? Colors.white : Colors.black87;
    final scheme = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: Brightness.dark,
    ).copyWith(
      primary: accent,
      onPrimary: onAccent,
      surface: AppColors.bg,
      surfaceContainer: AppColors.surface,
      surfaceContainerHigh: AppColors.surfaceHigh,
      outlineVariant: AppColors.divider,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.bg,
      dividerColor: AppColors.divider,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.bg,
        elevation: 0,
        centerTitle: true,
        scrolledUnderElevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.bg,
        indicatorColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
            fontSize: 12,
            color: s.contains(WidgetState.selected) ? accent : AppColors.muted)),
        iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
            color: s.contains(WidgetState.selected) ? accent : AppColors.muted)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: accent,
        foregroundColor: onAccent,
        shape: const CircleBorder(),
      ),
      extensions: const [MoneyColors.dark],
    );
  }

  /// Light mode is its own design, not an inverted dark one: a cool paper-grey background with white
  /// cards (the separation dark mode gets from tone), deeper accent and money colours, and soft
  /// shadows on floating things instead of tinted surfaces.
  static ThemeData light({Color accent = AppColors.accent}) {
    final a = lightAccentFor(accent);
    final onAccent = ThemeData.estimateBrightnessForColor(a) == Brightness.dark ? Colors.white : Colors.black87;
    const bg = Color(0xFFEBF0F4);
    const card = Colors.white;
    const ink = Color(0xFF13222D);
    final mc = MoneyColors.light;
    final tint = Color.alphaBlend(a.withValues(alpha: 0.13), Colors.white); // selected chips, segments
    final scheme = ColorScheme.fromSeed(seedColor: a, brightness: Brightness.light).copyWith(
      primary: a,
      onPrimary: onAccent,
      primaryContainer: tint,
      onPrimaryContainer: a,
      secondaryContainer: tint,
      onSecondaryContainer: a,
      surface: bg,
      onSurface: ink,
      onSurfaceVariant: mc.muted,
      surfaceTint: Colors.transparent,
      surfaceContainerLowest: card,
      surfaceContainerLow: card,
      surfaceContainer: card,
      surfaceContainerHigh: mc.surfaceHigh,
      surfaceContainerHighest: mc.surfaceHigh,
      outline: const Color(0xFF8CA0AE),
      outlineVariant: mc.divider,
      error: mc.expense,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      dividerColor: mc.divider,
      shadowColor: const Color(0x66132B3C),
      appBarTheme: const AppBarTheme(backgroundColor: bg, foregroundColor: ink, elevation: 0, centerTitle: true, scrolledUnderElevation: 0, surfaceTintColor: Colors.transparent),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        elevation: 3,
        shadowColor: const Color(0x33132B3C),
        indicatorColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(fontSize: 12, fontWeight: s.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w400, color: s.contains(WidgetState.selected) ? a : mc.muted)),
        iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(color: s.contains(WidgetState.selected) ? a : mc.muted)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(backgroundColor: a, foregroundColor: onAccent, elevation: 4, shape: const CircleBorder()),
      cardTheme: CardThemeData(color: card, surfaceTintColor: Colors.transparent, elevation: 0, margin: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
      dialogTheme: DialogThemeData(backgroundColor: card, surfaceTintColor: Colors.transparent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
      bottomSheetTheme: const BottomSheetThemeData(backgroundColor: card, surfaceTintColor: Colors.transparent, showDragHandle: false),
      popupMenuTheme: PopupMenuThemeData(color: card, surfaceTintColor: Colors.transparent, elevation: 6, shadowColor: const Color(0x33132B3C)),
      listTileTheme: ListTileThemeData(iconColor: mc.muted, textColor: ink, tileColor: card),
      snackBarTheme: const SnackBarThemeData(backgroundColor: ink, contentTextStyle: TextStyle(color: Colors.white), behavior: SnackBarBehavior.floating),
      inputDecorationTheme: InputDecorationTheme(
        labelStyle: TextStyle(color: mc.muted),
        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: mc.divider)),
        focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: a, width: 2)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : const Color(0xFF8CA0AE)),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? a : mc.surfaceHigh),
        trackOutlineColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.transparent : const Color(0xFF8CA0AE)),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          side: WidgetStatePropertyAll(BorderSide(color: mc.divider)),
          backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? tint : card),
          foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? a : mc.muted),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(side: BorderSide(color: mc.divider))),
      extensions: [mc],
    );
  }
}
