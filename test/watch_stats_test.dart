import 'package:amber/features/history/watch_stats.dart';
import 'package:amber/features/settings/settings_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<(ProviderContainer, SharedPreferences)> makeContainer() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [prefsProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);
    return (container, prefs);
  }

  test('addSeconds cộng dồn vào hôm nay, lưu qua prefs', () async {
    final (c, prefs) = await makeContainer();
    c.read(watchStatsProvider.notifier).addSeconds(90);
    c.read(watchStatsProvider.notifier).addSeconds(30);

    final key = dayKey(DateTime.now());
    expect(c.read(watchStatsProvider)[key], 120);
    expect(secondsInLastDays(c.read(watchStatsProvider), 1), 120);
    expect(totalSeconds(c.read(watchStatsProvider)), 120);
    // Đã ghi xuống prefs → mở lại app vẫn còn.
    expect(prefs.getString('watch_stats'), '{"$key":120}');
  });

  test('addSeconds bỏ qua giá trị <= 0', () async {
    final (c, _) = await makeContainer();
    c.read(watchStatsProvider.notifier).addSeconds(0);
    c.read(watchStatsProvider.notifier).addSeconds(-5);
    expect(c.read(watchStatsProvider), isEmpty);
  });

  test('secondsInLastDays chỉ tính trong khoảng, bỏ ngày cũ', () async {
    final stats = {
      dayKey(DateTime.now()): 60,
      dayKey(DateTime.now().subtract(const Duration(days: 3))): 600,
      dayKey(DateTime.now().subtract(const Duration(days: 30))): 3600,
    };
    expect(secondsInLastDays(stats, 1), 60);
    expect(secondsInLastDays(stats, 7), 660);
    expect(totalSeconds(stats), 4260);
  });

  test('formatWatchTime đọc được bằng tiếng Việt', () {
    expect(formatWatchTime(0), '0 phút');
    expect(formatWatchTime(59), '0 phút');
    expect(formatWatchTime(60), '1 phút');
    expect(formatWatchTime(3600), '1 giờ');
    expect(formatWatchTime(3900), '1 giờ 5 phút');
  });
}
