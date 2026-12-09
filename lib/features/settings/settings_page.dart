import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_info.dart';
import '../../core/theme/color_presets.dart';
import '../../sources/movie_repository.dart';
import '../history/watch_history.dart';
import '../history/watch_stats.dart';
import '../search/search_history.dart';
import '../shared/app_scaffold.dart';
import '../shared/movie_card.dart'
    show kCardAnimMax, kCardAnimMin, kGridSpacingMax, kGridSpacingMin;
import 'settings_controller.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final stats = ref.watch(watchStatsProvider);
    final historyCount = ref.watch(watchHistoryProvider).length;
    final searchCount = ref.watch(searchHistoryProvider).length;
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    // Còn đúng 1 nguồn thì không cho tắt nữa — controller cũ nuốt im lặng
    // khiến switch bật lại mà không giải thích.
    final lastSourceLocked = settings.enabledSources.length <= 1;

    return AppScaffold(
      title: 'Cài đặt',
      body: ListView(
        // topInset: item đầu không nằm dưới header trong suốt.
        // đáy 90 để item cuối không nằm dưới pill kính (extendBody).
        padding: EdgeInsets.fromLTRB(
          16,
          AppScaffold.topInset(context) + 4,
          16,
          90,
        ),
        children: [
          const _SectionTitle('Giao diện'),
          _Panel(
            child: Column(
              children: [
                _ThemeModeRow(
                  mode: settings.themeMode,
                  onChanged: (mode) =>
                      ref.read(settingsProvider.notifier).setThemeMode(mode),
                ),
                const _PanelDivider(),
                _ColorRow(
                  selected: settings.colorIndex,
                  onSelected: (i) =>
                      ref.read(settingsProvider.notifier).setColorIndex(i),
                ),
                const _PanelDivider(),
                _SpacingRow(
                  value: settings.gridSpacing,
                  onChanged: (v) =>
                      ref.read(settingsProvider.notifier).setGridSpacing(v),
                ),
                const _PanelDivider(),
                _AnimRow(
                  value: settings.cardAnimMs,
                  onChanged: (v) =>
                      ref.read(settingsProvider.notifier).setCardAnimMs(v),
                ),
              ],
            ),
          ),
          const _SectionTitle('Nguồn phim'),
          Text(
            'Trang chủ và tìm kiếm gộp kết quả của các nguồn đang bật.',
            style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          _Panel(
            child: Column(
              children: [
                for (var i = 0; i < sourceRegistry.length; i++) ...[
                  if (i > 0) const _PanelDivider(),
                  SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    title: Text(sourceRegistry[i].label),
                    subtitle:
                        lastSourceLocked &&
                            settings.enabledSources.contains(
                              sourceRegistry[i].id,
                            )
                        ? const Text('Cần ít nhất 1 nguồn')
                        : null,
                    value: settings.enabledSources.contains(
                      sourceRegistry[i].id,
                    ),
                    onChanged:
                        lastSourceLocked &&
                            settings.enabledSources.contains(
                              sourceRegistry[i].id,
                            )
                        ? null
                        : (_) => ref
                              .read(settingsProvider.notifier)
                              .toggleSource(sourceRegistry[i].id),
                  ),
                ],
              ],
            ),
          ),
          const _SectionTitle('Dữ liệu'),
          _Panel(
            child: Column(
              children: [
                _ActionTile(
                  icon: Icons.history,
                  title: 'Xoá lịch sử xem',
                  subtitle: historyCount == 0
                      ? 'Chưa có lượt xem nào'
                      : '$historyCount phim gần đây',
                  onTap: historyCount == 0
                      ? null
                      : () async {
                          if (!await _confirm(
                            context,
                            title: 'Xoá lịch sử xem?',
                            message:
                                'Toàn bộ "Tiếp tục xem" trên trang chủ sẽ mất.',
                          )) {
                            return;
                          }
                          if (!context.mounted) return;
                          ref.read(watchHistoryProvider.notifier).clear();
                          _toast(context, 'Đã xoá lịch sử xem');
                        },
                ),
                const _PanelDivider(),
                _ActionTile(
                  icon: Icons.search,
                  title: 'Xoá lịch sử tìm kiếm',
                  subtitle: searchCount == 0
                      ? 'Chưa có từ khoá nào'
                      : '$searchCount từ khoá',
                  onTap: searchCount == 0
                      ? null
                      : () async {
                          ref.read(searchHistoryProvider.notifier).clear();
                          _toast(context, 'Đã xoá lịch sử tìm kiếm');
                        },
                ),
                const _PanelDivider(),
                _ActionTile(
                  icon: Icons.delete_outline,
                  title: 'Xoá ảnh đã tải',
                  subtitle: 'Poster lưu tạm, tải lại khi cần',
                  onTap: () async {
                    // Cache lỗi (quyền, đĩa) không nên làm sập Cài đặt.
                    try {
                      await DefaultCacheManager().emptyCache();
                      if (context.mounted) _toast(context, 'Đã xoá ảnh đã tải');
                    } catch (_) {
                      if (context.mounted) {
                        _toast(context, 'Không xoá được ảnh đã tải');
                      }
                    }
                  },
                ),
              ],
            ),
          ),
          const _SectionTitle('Thống kê'),
          _Panel(
            child: Column(
              children: [
                _StatRow(
                  icon: Icons.schedule,
                  title: 'Hôm nay',
                  value: formatWatchTime(secondsInLastDays(stats, 1)),
                ),
                const _PanelDivider(),
                _StatRow(
                  icon: Icons.date_range,
                  title: '7 ngày qua',
                  value: formatWatchTime(secondsInLastDays(stats, 7)),
                ),
                const _PanelDivider(),
                _StatRow(
                  icon: Icons.timelapse,
                  title: 'Tổng thời gian xem',
                  value: formatWatchTime(totalSeconds(stats)),
                ),
              ],
            ),
          ),
          const _SectionTitle('Thông tin'),
          _Panel(
            child: Column(
              children: [
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  title: const Text('Phiên bản'),
                  trailing: Text(
                    appVersion,
                    style: text.labelLarge?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const _PanelDivider(),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  title: const Text('Nguồn dữ liệu'),
                  subtitle: Text(
                    [for (final s in sourceRegistry) s.label].join(' · '),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 12, 0, 0),
            child: Text(
              'Amber không lưu trữ phim. Poster và nội dung lấy từ nguồn công '
              'khai bên thứ ba.',
              style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

void _toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

Future<bool> _confirm(
  BuildContext context, {
  required String title,
  required String message,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Huỷ'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(
            'Xoá',
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Tiêu đề nhóm cài đặt — khoảng trên rộng hơn dưới để mắt thấy nhóm mới.
class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 24, 0, 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: 0.1,
        ),
      ),
    );
  }
}

/// Khối bo góc gom các dòng cài đặt — cùng bán kính/viền với card phim.
class _Panel extends StatelessWidget {
  const _Panel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerHighest.withValues(alpha: 0.35),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.35)),
      ),
      child: child,
    );
  }
}

class _PanelDivider extends StatelessWidget {
  const _PanelDivider();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 1,
      indent: 16,
      endIndent: 16,
      color: Theme.of(
        context,
      ).colorScheme.outlineVariant.withValues(alpha: 0.5),
    );
  }
}

/// Khoảng cách lưới poster — kéo để xem trước ngay trên lưới phim.
class _SpacingRow extends StatelessWidget {
  const _SpacingRow({required this.value, required this.onChanged});

  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Khoảng cách lưới phim',
                  style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                '${value.round()} dp',
                style: text.labelMedium?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          Slider(
            value: value,
            min: kGridSpacingMin,
            max: kGridSpacingMax,
            // Bước 2dp: đủ mịn để thấy khác biệt, khỏi 20 nấc vô nghĩa.
            divisions: ((kGridSpacingMax - kGridSpacingMin) / 2).round(),
            label: '${value.round()} dp',
            onChanged: onChanged,
          ),
          const SizedBox(height: 6),
          _GridPreview(spacing: value),
        ],
      ),
    );
  }
}

/// Một dòng thống kê: nhãn + giá trị (thời gian đã xem).
class _StatRow extends StatelessWidget {
  const _StatRow({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      leading: Icon(icon, color: scheme.onSurfaceVariant),
      title: Text(title),
      trailing: Text(
        value,
        style: text.labelLarge?.copyWith(
          color: scheme.primary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Tốc độ hiệu ứng card phim trượt lên. 0 = tắt hẳn.
class _AnimRow extends StatelessWidget {
  const _AnimRow({required this.value, required this.onChanged});

  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final label = value == 0 ? 'Tắt' : '$value ms';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Hiệu ứng card phim',
                  style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                label,
                style: text.labelMedium?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          Slider(
            value: value.toDouble(),
            min: kCardAnimMin.toDouble(),
            max: kCardAnimMax.toDouble(),
            // Bước 20ms — đủ mịn để thấy khác biệt, khỏi 400 nấc vô nghĩa.
            divisions: (kCardAnimMax - kCardAnimMin) ~/ 20,
            label: label,
            onChanged: (v) => onChanged(v.round()),
          ),
        ],
      ),
    );
  }
}

/// Xem trước: 2 hàng × 3 poster giả, đúng khoảng cách đang chọn (dp thật, cùng
/// số cột với lưới thật) để khỏi phải đoán con số 4–24 nghĩa là gì.
class _GridPreview extends StatelessWidget {
  const _GridPreview({required this.spacing});

  final double spacing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    Widget tile() => DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.45)),
      ),
    );

    return SizedBox(
      height: 132,
      child: Column(
        spacing: spacing,
        children: [
          for (var row = 0; row < 2; row++)
            Expanded(
              child: Row(
                spacing: spacing,
                // stretch: DecoratedBox không có con sẽ co về 0 chiều cao.
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [for (var i = 0; i < 3; i++) Expanded(child: tile())],
              ),
            ),
        ],
      ),
    );
  }
}

/// 3 lựa chọn chế độ hiển thị — giữ icon riêng của từng chế độ.
class _ThemeModeRow extends StatelessWidget {
  const _ThemeModeRow({required this.mode, required this.onChanged});

  final ThemeMode mode;
  final ValueChanged<ThemeMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    const options = [
      (ThemeMode.system, Icons.brightness_auto, 'Hệ thống'),
      (ThemeMode.light, Icons.light_mode, 'Sáng'),
      (ThemeMode.dark, Icons.dark_mode, 'Tối'),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Chế độ hiển thị',
            style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (var i = 0; i < options.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: _ThemeOption(
                    icon: options[i].$2,
                    label: options[i].$3,
                    selected: mode == options[i].$1,
                    onTap: () => onChanged(options[i].$1),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = selected ? scheme.primary : scheme.onSurfaceVariant;

    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? scheme.primary.withValues(alpha: 0.12)
                : scheme.surfaceContainerHighest.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? scheme.primary : Colors.transparent,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20, color: color),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bảng màu chủ đạo — tên màu đang chọn hiện bên phải để không phải đoán.
class _ColorRow extends StatelessWidget {
  const _ColorRow({required this.selected, required this.onSelected});

  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final preset = colorPresets[selected.clamp(0, colorPresets.length - 1)];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Màu chủ đạo',
                  style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                preset.name,
                style: text.labelMedium?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < colorPresets.length; i++)
                _Swatch(
                  preset: colorPresets[i],
                  selected: i == selected,
                  onTap: () => onSelected(i),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final ColorPreset preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Tooltip(
      message: preset.name,
      child: Semantics(
        selected: selected,
        button: true,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: preset.light,
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? scheme.onSurface : Colors.transparent,
                width: 2.5,
              ),
            ),
            child: selected
                ? const Icon(Icons.check, size: 20, color: Colors.white)
                : null,
          ),
        ),
      ),
    );
  }
}

/// Dòng hành động (xoá dữ liệu). `onTap == null` thì mờ và không bấm được.
class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onTap != null;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      enabled: enabled,
      leading: Icon(icon, size: 20, color: scheme.onSurfaceVariant),
      title: Text(title),
      subtitle: Text(
        subtitle,
        style: TextStyle(color: scheme.onSurfaceVariant),
      ),
      onTap: onTap,
    );
  }
}
