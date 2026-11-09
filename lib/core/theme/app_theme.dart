import 'package:flutter/material.dart';

class AppColors {
  // Original CashCompass palette: deep navy + teal. Do not mimic other apps' schemes.
  static const accent = Color(0xFF2EC4B6); // teal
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

class AppTheme {
  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.accent,
      brightness: Brightness.dark,
    ).copyWith(
      primary: AppColors.accent,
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
            color: s.contains(WidgetState.selected) ? AppColors.accent : AppColors.muted)),
        iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
            color: s.contains(WidgetState.selected) ? AppColors.accent : AppColors.muted)),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.accent,
        foregroundColor: Colors.white,
        shape: CircleBorder(),
      ),
      extensions: const [
        MoneyColors(income: AppColors.incomeBlue, expense: AppColors.expenseRed, muted: AppColors.muted),
      ],
    );
  }

  /// Placeholder so a light theme can be added later without restructuring.
  static ThemeData light() => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.accent),
        extensions: const [
          MoneyColors(income: Color(0xFF1E6FD9), expense: Color(0xFFD9382B), muted: Color(0xFF6B6E76)),
        ],
      );
}
