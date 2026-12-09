import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../settings/settings_controller.dart';

/// Số giây đã xem, gom theo ngày (`yyyy-MM-dd`). Lưu local bằng
/// SharedPreferences, không gửi đi đâu.
class WatchStatsController extends Notifier<Map<String, int>> {
  static const _k = 'watch_stats';

  /// Giữ 90 ngày gần nhất — đủ để xem thói quen, chuỗi prefs không phình mãi.
  static const _keepDays = 90;

  @override
  Map<String, int> build() {
    final raw = ref.watch(prefsProvider).getString(_k);
    if (raw == null || raw.isEmpty) return const {};
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return {
        for (final e in map.entries)
          if (e.value is int && (e.value as int) > 0) e.key: e.value as int,
      };
    } catch (_) {
      // Dữ liệu hỏng → bắt đầu lại thay vì crash Cài đặt.
      return const {};
    }
  }

  /// Cộng thời gian vừa xem vào hôm nay.
  void addSeconds(int seconds) {
    if (seconds <= 0) return;
    final key = dayKey(DateTime.now());
    final oldest = dayKey(
      DateTime.now().subtract(const Duration(days: _keepDays)),
    );
    final next = {
      for (final e in state.entries)
        if (e.key.compareTo(oldest) >= 0) e.key: e.value,
      key: (state[key] ?? 0) + seconds,
    };
    state = next;
    ref.read(prefsProvider).setString(_k, jsonEncode(next));
  }
}

final watchStatsProvider =
    NotifierProvider<WatchStatsController, Map<String, int>>(
      WatchStatsController.new,
    );

/// Khoá ngày theo giờ máy — không dùng intl cho đúng 1 việc này.
String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// Tổng số giây trong [days] ngày gần nhất (1 = chỉ hôm nay).
int secondsInLastDays(Map<String, int> stats, int days) {
  final now = DateTime.now();
  var sum = 0;
  for (var i = 0; i < days; i++) {
    sum += stats[dayKey(now.subtract(Duration(days: i)))] ?? 0;
  }
  return sum;
}

int totalSeconds(Map<String, int> stats) =>
    stats.values.fold(0, (sum, v) => sum + v);

/// '2 giờ 5 phút' / '45 phút' / '0 phút'.
String formatWatchTime(int seconds) {
  if (seconds < 60) return '0 phút';
  final hours = seconds ~/ 3600;
  final minutes = (seconds % 3600) ~/ 60;
  if (hours == 0) return '$minutes phút';
  return minutes == 0 ? '$hours giờ' : '$hours giờ $minutes phút';
}
