import 'package:amber/features/settings/settings_controller.dart';
import 'package:amber/features/shared/movie_card.dart';
import 'package:amber/sources/models/movie.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const movie = MovieLite(
    id: '1',
    name: 'Bắt Đầu Với Chí Tôn Đan Điền',
    slug: 'bat-dau',
    source: 'phimapi',
    quality: 'FHD',
    episodeCurrent: 'Tập 24',
  );

  testWidgets(
    'MovieCard: badge nguồn + chất lượng + tập, không overflow ở 104px',
    (tester) async {
      tester.view.physicalSize = const Size(360 * 3, 640 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      // MovieCard đọc settings (tốc độ animation) → cần prefs giả.
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [prefsProvider.overrideWithValue(prefs)],
          child: const MaterialApp(
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 104,
                  height: 168,
                  child: MovieCard(movie: movie),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('PHIMAPI'), findsOneWidget);
      expect(find.text('FHD'), findsOneWidget);
      expect(find.text('Tập 24'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
