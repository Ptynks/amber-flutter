import 'package:amber/features/shared/error_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('lỗi mạng hiện câu tiếng Việt + nút thử lại', (tester) async {
    var retried = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ErrorView(
          error: 'ClientException with SocketException: Failed host lookup',
          onRetry: () => retried++,
        ),
      ),
    ));

    expect(find.textContaining('Không có kết nối mạng'), findsOneWidget);
    expect(find.textContaining('SocketException'), findsNothing);

    await tester.tap(find.text('Thử lại'));
    expect(retried, 1);
  });

  testWidgets('lỗi lạ không lộ exception thô', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: ErrorView(error: StateError('boom'))),
    ));

    expect(find.textContaining('boom'), findsNothing);
    expect(find.text('Thử lại'), findsNothing);
  });
}
