import 'package:amber/features/history/watch_history.dart';
import 'package:amber/features/settings/settings_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<ProviderContainer> makeContainer() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [prefsProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);
    return container;
  }

  const entryA = WatchEntry(
    slug: 'phim-a',
    source: 'phimapi',
    episodeSlug: 'tap-1',
    episodeName: 'Tập 1',
    movieName: 'Phim A',
    coverUrl: 'https://x/a.webp',
    watchedAt: 1,
  );

  WatchEntry entryB(int at) => WatchEntry(
        slug: 'phim-b',
        source: 'nguonc',
        episodeSlug: 'tap-2',
        episodeName: 'Tập 2',
        movieName: 'Phim B',
        watchedAt: at,
      );

  test('record thêm bản ghi mới nhất lên đầu, dedupe theo slug+source', () async {
    final c = await makeContainer();
    final notifier = c.read(watchHistoryProvider.notifier);

    notifier.record(entryA);
    notifier.record(entryB(2));
    // Xem lại phim A tập khác → bản ghi cũ bị thay, không nhân đôi.
    notifier.record(const WatchEntry(
      slug: 'phim-a',
      source: 'phimapi',
      episodeSlug: 'tap-5',
      episodeName: 'Tập 5',
      movieName: 'Phim A',
      watchedAt: 3,
    ));

    final history = c.read(watchHistoryProvider);
    expect(history, hasLength(2));
    expect(history.first.episodeSlug, 'tap-5');
    expect(history.last.slug, 'phim-b');
  });

  test('lịch sử persist qua SharedPreferences sau khi container mới', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final c1 = ProviderContainer(overrides: [prefsProvider.overrideWithValue(prefs)]);
    c1.read(watchHistoryProvider.notifier).record(entryA);

    // Container 2 đọc lại cùng prefs → lịch sử còn.
    final c2 = ProviderContainer(overrides: [prefsProvider.overrideWithValue(prefs)]);
    addTearDown(c1.dispose);
    addTearDown(c2.dispose);
    expect(c2.read(watchHistoryProvider).single.slug, 'phim-a');
  });

  test('dữ liệu JSON hỏng → trả rỗng thay vì crash', () async {
    SharedPreferences.setMockInitialValues({'watch_history': 'not-json'});
    final prefs = await SharedPreferences.getInstance();
    final c = ProviderContainer(overrides: [prefsProvider.overrideWithValue(prefs)]);
    addTearDown(c.dispose);
    expect(c.read(watchHistoryProvider), isEmpty);
  });

  test('remove và clear', () async {
    final c = await makeContainer();
    final notifier = c.read(watchHistoryProvider.notifier);
    notifier.record(entryA);
    notifier.record(entryB(2));

    notifier.remove('phim-a', 'phimapi');
    expect(c.read(watchHistoryProvider), hasLength(1));

    notifier.clear();
    expect(c.read(watchHistoryProvider), isEmpty);
  });
}
