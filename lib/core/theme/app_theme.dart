import 'package:flutter/material.dart';

class AppColors {
  static const coral = Color(0xFFFF6B5E);
  static const incomeBlue = Color(0xFF4A9BFF);
  static const expenseRed = Color(0xFFFF6B5E);
  static const bg = Color(0xFF212328);
  static const surface = Color(0xFF282A30);
  static const surfaceHigh = Color(0xFF2F323A);
  static const divider = Color(0xFF3A3D45);
  static const muted = Color(0xFF8D9098);
  static const saturday = Color(0xFF4A9BFF);
  static const sunday = Color(0xFFFF6B5E);

  /// Chart palette, coral through to green.
  static const chart = [
    Color(0xFFFF6B5E), Color(0xFFFF9A52), Color(0xFFFFD04A),
    Color(0xFFFFE600), Color(0xFFC3E84A), Color(0xFF6BD36B),
    Color(0xFF4AC7B8), Color(0xFF4A9BFF), Color(0xFF9B7BFF),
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
      seedColor: AppColors.coral,
      brightness: Brightness.dark,
    ).copyWith(
      primary: AppColors.coral,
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
            color: s.contains(WidgetState.selected) ? AppColors.coral : AppColors.muted)),
        iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
            color: s.contains(WidgetState.selected) ? AppColors.coral : AppColors.muted)),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.coral,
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
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.coral),
        extensions: const [
          MoneyColors(income: Color(0xFF1E6FD9), expense: Color(0xFFD9382B), muted: Color(0xFF6B6E76)),
        ],
      );
}
