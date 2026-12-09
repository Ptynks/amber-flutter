import 'package:amber/features/search/search_history.dart';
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

  test('add đẩy từ khóa lên đầu, dedupe theo hoa/thường', () async {
    final c = await makeContainer();
    final notifier = c.read(searchHistoryProvider.notifier);

    notifier.add('one piece');
    notifier.add('tuoi than');
    notifier.add('ONE PIECE');

    final history = c.read(searchHistoryProvider);
    expect(history, ['ONE PIECE', 'tuoi than']);
  });

  test('bỏ qua query rỗng/không đủ 2 ký tự và trim khoảng trắng', () async {
    final c = await makeContainer();
    final notifier = c.read(searchHistoryProvider.notifier);

    notifier.add('a');
    notifier.add('   ');
    notifier.add('  phim hai  ');

    expect(c.read(searchHistoryProvider), ['phim hai']);
  });

  test('giữ tối đa 10 từ khóa', () async {
    final c = await makeContainer();
    final notifier = c.read(searchHistoryProvider.notifier);

    for (var i = 0; i < 15; i++) {
      notifier.add('query $i');
    }

    final history = c.read(searchHistoryProvider);
    expect(history, hasLength(10));
    expect(history.first, 'query 14'); // mới nhất luôn ở đầu
  });

  test('persist qua SharedPreferences sau khi container mới', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final c1 = ProviderContainer(overrides: [prefsProvider.overrideWithValue(prefs)]);
    c1.read(searchHistoryProvider.notifier).add('phim a');

    final c2 = ProviderContainer(overrides: [prefsProvider.overrideWithValue(prefs)]);
    addTearDown(c1.dispose);
    addTearDown(c2.dispose);
    expect(c2.read(searchHistoryProvider), ['phim a']);
  });

  test('remove và clear', () async {
    final c = await makeContainer();
    final notifier = c.read(searchHistoryProvider.notifier);
    notifier.add('phim a');
    notifier.add('phim b');

    notifier.remove('phim a');
    expect(c.read(searchHistoryProvider), ['phim b']);

    notifier.clear();
    expect(c.read(searchHistoryProvider), isEmpty);
  });
}
