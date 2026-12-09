import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/color_presets.dart';
import '../shared/movie_card.dart'
    show
        kCardAnimDefault,
        kCardAnimMax,
        kCardAnimMin,
        kGridSpacingDefault,
        kGridSpacingMax,
        kGridSpacingMin;

/// SharedPreferences đã được nạp ở `main()`. Override trong ProviderScope.
final prefsProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Phải override prefsProvider ở main()'),
);

class SettingsState {
  const SettingsState({
    this.themeMode = ThemeMode.system,
    this.colorIndex = defaultColorIndex,
    this.enabledSources = AppConfig.defaultSources,
    this.gridSpacing = kGridSpacingDefault,
    this.cardAnimMs = kCardAnimDefault,
  });

  final ThemeMode themeMode;
  final int colorIndex;
  final Set<String> enabledSources;

  /// Khoảng cách giữa các poster trong lưới (dp).
  final double gridSpacing;

  /// Thời lượng hiệu ứng card phim xuất hiện (ms). 0 = tắt.
  final int cardAnimMs;

  ColorPreset get preset =>
      colorPresets[colorIndex.clamp(0, colorPresets.length - 1)];

  SettingsState copyWith({
    ThemeMode? themeMode,
    int? colorIndex,
    Set<String>? enabledSources,
    double? gridSpacing,
    int? cardAnimMs,
  }) {
    return SettingsState(
      themeMode: themeMode ?? this.themeMode,
      colorIndex: colorIndex ?? this.colorIndex,
      enabledSources: enabledSources ?? this.enabledSources,
      gridSpacing: gridSpacing ?? this.gridSpacing,
      cardAnimMs: cardAnimMs ?? this.cardAnimMs,
    );
  }
}

class SettingsController extends Notifier<SettingsState> {
  static const _kThemeMode = 'theme_mode';
  static const _kColorIndex = 'color_index';
  static const _kEnabledSources = 'enabled_sources';
  static const _kGridSpacing = 'grid_spacing';
  static const _kCardAnimMs = 'card_anim_ms';

  @override
  SettingsState build() {
    final prefs = ref.watch(prefsProvider);
    final savedMode = prefs.getString(_kThemeMode);
    final savedIndex = prefs.getInt(_kColorIndex);
    final savedSources = prefs.getStringList(_kEnabledSources);
    final savedSpacing = prefs.getInt(_kGridSpacing);
    final savedCardAnim = prefs.getInt(_kCardAnimMs);

    return SettingsState(
      themeMode: ThemeMode.values.asNameMap()[savedMode] ?? ThemeMode.system,
      colorIndex: (savedIndex ?? defaultColorIndex).clamp(
        0,
        colorPresets.length - 1,
      ),
      enabledSources: savedSources?.toSet() ?? AppConfig.defaultSources,
      gridSpacing: (savedSpacing ?? kGridSpacingDefault.round())
          .toDouble()
          .clamp(kGridSpacingMin, kGridSpacingMax),
      cardAnimMs: (savedCardAnim ?? kCardAnimDefault).clamp(
        kCardAnimMin,
        kCardAnimMax,
      ),
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await ref.read(prefsProvider).setString(_kThemeMode, mode.name);
  }

  Future<void> setColorIndex(int index) async {
    state = state.copyWith(colorIndex: index);
    await ref.read(prefsProvider).setInt(_kColorIndex, index);
  }

  Future<void> setGridSpacing(double spacing) async {
    final value = spacing.clamp(kGridSpacingMin, kGridSpacingMax);
    state = state.copyWith(gridSpacing: value);
    await ref.read(prefsProvider).setInt(_kGridSpacing, value.round());
  }

  Future<void> setCardAnimMs(int ms) async {
    final value = ms.clamp(kCardAnimMin, kCardAnimMax);
    state = state.copyWith(cardAnimMs: value);
    await ref.read(prefsProvider).setInt(_kCardAnimMs, value);
  }

  Future<void> toggleSource(String id) async {
    final next = {...state.enabledSources};
    if (next.contains(id)) {
      // Không cho tắt hết — app không còn dữ liệu gì để hiển thị.
      if (next.length <= 1) return;
      next.remove(id);
    } else {
      next.add(id);
    }
    state = state.copyWith(enabledSources: next);
    await ref
        .read(prefsProvider)
        .setStringList(_kEnabledSources, next.toList());
  }
}

final settingsProvider = NotifierProvider<SettingsController, SettingsState>(
  SettingsController.new,
);
