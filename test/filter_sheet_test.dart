import 'package:amber/features/browse/browse_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Mở [FilterSheet] trong 1 route thật rồi trả kết quả sheet về qua [out].
/// `null` = người dùng đóng sheet; record `(value: null)` = chọn "Tất cả".
Future<void> _open(
  WidgetTester tester,
  FilterSheet sheet,
  void Function(({String? value})?) out,
) async {
  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (ctx) => Scaffold(
        body: TextButton(
          onPressed: () async {
            out(await showModalBottomSheet<({String? value})>(
              context: ctx,
              builder: (_) => sheet,
            ));
          },
          child: const Text('mở'),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('mở'));
  await tester.pumpAndSettle();
}

void main() {
  const options = [
    (value: null, label: 'Tất cả'),
    (value: 'hanh-dong', label: 'Hành động'),
    (value: 'kinh-di', label: 'Kinh dị'),
    (value: 'tinh-cam', label: 'Tình cảm'),
  ];

  testWidgets('search bỏ dấu: gõ "hanh dong" khớp "Hành động"', (tester) async {
    await _open(
      tester,
      const FilterSheet(
        title: 'Chọn thể loại',
        options: options,
        selected: null,
        searchable: true,
      ),
      (_) {},
    );

    await tester.enterText(find.byType(TextField), 'hanh dong');
    await tester.pump();

    expect(find.text('Hành động'), findsOneWidget);
    expect(find.text('Kinh dị'), findsNothing);
    // "Tất cả" luôn còn để thoát khỏi trạng thái lọc.
    expect(find.text('Tất cả'), findsOneWidget);
  });

  testWidgets('không khớp gì thì báo rõ, không để danh sách rỗng', (tester) async {
    await _open(
      tester,
      const FilterSheet(
        title: 'Chọn thể loại',
        options: options,
        selected: null,
        searchable: true,
      ),
      (_) {},
    );

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump();

    expect(find.textContaining('Không tìm thấy mục nào'), findsOneWidget);
  });

  testWidgets('chọn "Tất cả" trả record value null, không nhầm với đóng sheet',
      (tester) async {
    ({String? value})? result;
    await _open(
      tester,
      const FilterSheet(
        title: 'Chọn năm',
        options: [(value: null, label: 'Tất cả'), (value: '2026', label: '2026')],
        selected: '2026',
        searchable: false,
      ),
      (r) => result = r,
    );

    await tester.tap(find.text('Tất cả'));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.value, isNull);
  });

  testWidgets('chọn 1 mục trả đúng value + hiện dấu chọn ở mục đang chọn',
      (tester) async {
    ({String? value})? result;
    await _open(
      tester,
      const FilterSheet(
        title: 'Chọn thể loại',
        options: options,
        selected: 'kinh-di',
        searchable: false,
      ),
      (r) => result = r,
    );

    expect(find.byIcon(Icons.check), findsOneWidget);

    await tester.tap(find.text('Tình cảm'));
    await tester.pumpAndSettle();

    expect(result!.value, 'tinh-cam');
  });
}
