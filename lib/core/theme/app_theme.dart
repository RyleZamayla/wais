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

/// Colours that are not part of Material's ColorScheme.
@immutable
class MoneyColors extends ThemeExtension<MoneyColors> {
  const MoneyColors({required this.income, required this.expense, required this.muted});
  final Color income, expense, muted;

  @override
  MoneyColors copyWith({Color? income, Color? expense, Color? muted}) =>
      MoneyColors(income: income ?? this.income, expense: expense ?? this.expense, muted: muted ?? this.muted);

  @override
  MoneyColors lerp(MoneyColors? other, double t) => this;
}

/// The accent colours offered in Style settings. The first is the default.
const List<({String name, Color color})> kAccentChoices = [
  (name: 'Teal', color: Color(0xFF2EC4B6)),
  (name: 'Indigo', color: Color(0xFF6C7BFF)),
  (name: 'Violet', color: Color(0xFFB78CFF)),
  (name: 'Pink', color: Color(0xFFF783AC)),
  (name: 'Amber', color: Color(0xFFFFB454)),
  (name: 'Sky', color: Color(0xFF4FC3F7)),
];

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
      extensions: const [
        MoneyColors(income: AppColors.incomeBlue, expense: AppColors.expenseRed, muted: AppColors.muted),
      ],
    );
  }

  /// Placeholder so a light theme can be added later without restructuring.
  static ThemeData light({Color accent = AppColors.accent}) => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: accent),
        extensions: const [
          MoneyColors(income: Color(0xFF1E6FD9), expense: Color(0xFFD9382B), muted: Color(0xFF6B6E76)),
        ],
      );
}
