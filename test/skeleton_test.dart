import 'package:amber/features/shared/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget app(Widget child) => MaterialApp(home: Scaffold(body: child));

  // Không dùng pumpAndSettle: Skeleton lặp animation vô hạn nên sẽ treo.
  testWidgets('SkeletonHome vẽ hero + đủ lưới, không lỗi layout', (tester) async {
    await tester.pumpWidget(app(const SkeletonHome()));
    await tester.pump(const Duration(milliseconds: 300));

    // SliverGrid dựng lười → chỉ đếm được card trong viewport, không phải 9.
    expect(find.byType(SkeletonMovieCard), findsAtLeastNWidgets(3));
    expect(find.byType(SkeletonBox), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SkeletonGrid vẽ đúng số card', (tester) async {
    await tester.pumpWidget(app(const SkeletonGrid(count: 6)));
    expect(find.byType(SkeletonMovieCard), findsNWidgets(6));
  });

  testWidgets('SkeletonDetail không overflow trên màn nhỏ', (tester) async {
    tester.view.physicalSize = const Size(320 * 3, 568 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(app(const SkeletonDetail()));
    expect(tester.takeException(), isNull);
  });
}
