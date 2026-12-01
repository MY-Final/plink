import 'package:flutter/material.dart';

/// Curated Material You preset seed colors.
enum AppSeedTheme {
  seaSaltIndigo(
    name: '海盐蓝',
    subtitle: 'Sea Salt Blue',
    seedColor: Color(0xFF0B57D0),
  ),
  sageGreen(
    name: '鼠尾草绿',
    subtitle: 'Sage Green',
    seedColor: Color(0xFF146C2E),
  ),
  terracottaOrange(
    name: '赤陶橘',
    subtitle: 'Terracotta',
    seedColor: Color(0xFFC04A00),
  ),
  lilacPurple(
    name: '丁香紫',
    subtitle: 'Lilac Purple',
    seedColor: Color(0xFF6B5778),
  ),
  graphiteGray(
    name: '石墨灰',
    subtitle: 'Graphite',
    seedColor: Color(0xFF45474A),
  );

  const AppSeedTheme({
    required this.name,
    required this.subtitle,
    required this.seedColor,
  });

  final String name;
  final String subtitle;
  final Color seedColor;

  static AppSeedTheme? matchColor(Color color) {
    final argb = color.toARGB32();
    for (final preset in AppSeedTheme.values) {
      if (preset.seedColor.toARGB32() == argb) return preset;
    }
    return null;
  }

  static Color nextPresetColor(Color current) {
    final matched = matchColor(current);
    if (matched == null) return AppSeedTheme.seaSaltIndigo.seedColor;
    const values = AppSeedTheme.values;
    return values[(matched.index + 1) % values.length].seedColor;
  }
}

/// A Material You tonal color pair (soft container + high-contrast foreground).
class CategoryColorSwatch {
  const CategoryColorSwatch({
    required this.name,
    required this.containerColor,
    required this.iconColor,
  });

  final String name;
  final Color containerColor;
  final Color iconColor;
}

class AppTheme {
  AppTheme._();

  /// 16 Material You soft tonal container palettes (2 rows x 8 columns).
  static const List<CategoryColorSwatch> categorySwatches = <CategoryColorSwatch>[
    CategoryColorSwatch(
      name: '琥珀黄',
      containerColor: Color(0xFFFFF0C7),
      iconColor: Color(0xFFB06000),
    ),
    CategoryColorSwatch(
      name: '海盐蓝',
      containerColor: Color(0xFFDDF0FF),
      iconColor: Color(0xFF00639B),
    ),
    CategoryColorSwatch(
      name: '丁香紫',
      containerColor: Color(0xFFEDE2FF),
      iconColor: Color(0xFF6833C6),
    ),
    CategoryColorSwatch(
      name: '樱花粉',
      containerColor: Color(0xFFFFE2E8),
      iconColor: Color(0xFFC2185B),
    ),
    CategoryColorSwatch(
      name: '鼠尾草绿',
      containerColor: Color(0xFFD3F5E3),
      iconColor: Color(0xFF146C2E),
    ),
    CategoryColorSwatch(
      name: '赤陶橘',
      containerColor: Color(0xFFFFE6D6),
      iconColor: Color(0xFFC04A00),
    ),
    CategoryColorSwatch(
      name: '薄荷青',
      containerColor: Color(0xFFD5F3F5),
      iconColor: Color(0xFF006A70),
    ),
    CategoryColorSwatch(
      name: '暮色靛',
      containerColor: Color(0xFFE0E5F9),
      iconColor: Color(0xFF3949AB),
    ),
    CategoryColorSwatch(
      name: '柠檬黄',
      containerColor: Color(0xFFFAF3C0),
      iconColor: Color(0xFF7D6B00),
    ),
    CategoryColorSwatch(
      name: '雾霾蓝',
      containerColor: Color(0xFFE2EBF4),
      iconColor: Color(0xFF3B5B7D),
    ),
    CategoryColorSwatch(
      name: '梅子紫',
      containerColor: Color(0xFFF6E2F5),
      iconColor: Color(0xFF8E24AA),
    ),
    CategoryColorSwatch(
      name: '珊瑚红',
      containerColor: Color(0xFFFFDAD6),
      iconColor: Color(0xFFBA1A1A),
    ),
    CategoryColorSwatch(
      name: '苔藓绿',
      containerColor: Color(0xFFE1EBD3),
      iconColor: Color(0xFF3F5F1A),
    ),
    CategoryColorSwatch(
      name: '焦糖棕',
      containerColor: Color(0xFFF3E5D8),
      iconColor: Color(0xFF794E28),
    ),
    CategoryColorSwatch(
      name: '松石绿',
      containerColor: Color(0xFFCFF3EA),
      iconColor: Color(0xFF00685B),
    ),
    CategoryColorSwatch(
      name: '石墨灰',
      containerColor: Color(0xFFE8EAED),
      iconColor: Color(0xFF45474A),
    ),
  ];

  static String seedThemeName(Color color) {
    final preset = AppSeedTheme.matchColor(color);
    return preset?.name ?? '自定义色';
  }

  static ThemeData build(
    Color seedColor, {
    Brightness brightness = Brightness.light,
  }) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: brightness,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colorScheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        indicatorColor: colorScheme.secondaryContainer,
        height: 72,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w500 : FontWeight.w400,
            color: isSelected
                ? colorScheme.onSurface
                : colorScheme.onSurfaceVariant,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        modalElevation: 0,
      ),
    );
  }

  /// Standard Material 3 card decoration using surfaceContainerLowest and 1px subtle border.
  static BoxDecoration cardDecoration(
    ColorScheme colorScheme, {
    double radius = 24,
    Color? backgroundColor,
  }) {
    return BoxDecoration(
      color: backgroundColor ?? colorScheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: colorScheme.outlineVariant.withValues(alpha: 0.45),
        width: 1,
      ),
    );
  }

  static const TextStyle tabularStyle = TextStyle(
    fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
  );
}
