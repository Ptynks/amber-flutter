import 'package:amber/core/config/app_info.dart';
import 'package:amber/features/settings/settings_controller.dart';
import 'package:amber/features/settings/settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<ProviderContainer> pumpPage(WidgetTester tester) async {
    // Đủ cao để ListView dựng hết các nhóm — Cài đặt đã dài thêm 1 mục.
    tester.view.physicalSize = const Size(390 * 3, 2000 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [prefsProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: SettingsPage()),
      ),
    );
    return container;
  }

  testWidgets('Cài đặt hiện đủ nhóm, số version, trạng thái rỗng', (
    tester,
  ) async {
    await pumpPage(tester);

    expect(find.text('Giao diện'), findsOneWidget);
    expect(find.text('Nguồn phim'), findsOneWidget);
    expect(find.text('Dữ liệu'), findsOneWidget);
    expect(find.text('Thống kê'), findsOneWidget);
    expect(find.text('Thông tin'), findsOneWidget);
    expect(find.text(appVersion), findsOneWidget);
    expect(find.text('Chưa có lượt xem nào'), findsOneWidget);
    expect(find.text('Chưa có từ khoá nào'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bấm chế độ Tối đổi themeMode', (tester) async {
    final container = await pumpPage(tester);

    await tester.tap(find.text('Tối'));
    await tester.pumpAndSettle();

    expect(container.read(settingsProvider).themeMode, ThemeMode.dark);
  });
}
