import 'package:flutter/material.dart';

import 'color_presets.dart';

/// Toàn bộ app lấy màu từ một seed color duy nhất.
///
/// Đổi preset ở Settings là cả app đổi theo — không cần CSS variables,
/// không cần class strategy, không cần theme runtime như bản RN.
class AppTheme {
  static ThemeData light(ColorPreset preset) => _base(
    ColorScheme.fromSeed(seedColor: preset.light, brightness: Brightness.light),
  );

  static ThemeData dark(ColorPreset preset) => _base(
    ColorScheme.fromSeed(seedColor: preset.dark, brightness: Brightness.dark),
  );

  static ThemeData _base(ColorScheme scheme) {
    final theme = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarThemeData(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        clipBehavior: Clip.antiAlias,
        elevation: 0,
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
      ),
      chipTheme: ChipThemeData(side: BorderSide(color: scheme.outlineVariant)),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
    // Nhịp chữ riêng: heading khít, thân dễ đọc, label đậm. copyWith từ
    // textTheme mặc định → giữ màu đúng cho cả sáng lẫn tối.
    // shortcut: font hệ thống, không bundle — shorebird patch không mang asset.
    final t = theme.textTheme;
    return theme.copyWith(
      textTheme: t.copyWith(
        headlineMedium: t.headlineMedium?.copyWith(
          fontSize: 30,
          height: 1.1,
          letterSpacing: -0.5,
          fontWeight: FontWeight.w800,
        ),
        titleLarge: t.titleLarge?.copyWith(
          fontSize: 20,
          height: 1.25,
          letterSpacing: -0.2,
          fontWeight: FontWeight.w700,
        ),
        titleMedium: t.titleMedium?.copyWith(
          fontSize: 16,
          height: 1.3,
          letterSpacing: -0.1,
          fontWeight: FontWeight.w700,
        ),
        bodyLarge: t.bodyLarge?.copyWith(fontSize: 16, height: 1.5),
        bodyMedium: t.bodyMedium?.copyWith(fontSize: 14, height: 1.5),
        bodySmall: t.bodySmall?.copyWith(fontSize: 12, height: 1.4),
        labelLarge: t.labelLarge?.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
        labelMedium: t.labelMedium?.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        labelSmall: t.labelSmall?.copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
