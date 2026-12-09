import 'dart:ui';

import 'package:flutter/material.dart';

/// Scaffold dùng chung cho mọi trang.
///
/// Header luôn trong suốt (nội dung chảy qua phía sau). Có 2 kiểu tiêu đề:
/// - mặc định (`largeTitle: true`): to ở đỉnh rồi thu nhỏ + trượt lên toolbar
///   khi cuộn — kiểu large title của iOS.
/// - `largeTitle: false`: tiêu đề nằm luôn cùng hàng với icon, cỡ và vị trí
///   không đổi; truyền thêm [collapsedTitle] nếu muốn đổi chữ khi cuộn.
class AppScaffold extends StatefulWidget {
  const AppScaffold({
    super.key,
    required this.title,
    required this.body,
    this.collapsedTitle,
    this.largeTitle = true,
    this.actions,
    this.scrollY,
    this.bottomNavigationBar,
  });

  final String title;
  final Widget body;
  final List<Widget>? actions;
  final Widget? bottomNavigationBar;

  /// Chữ thay [title] khi trang đã cuộn xuống (Trang chủ: "Amber" → "Trang chủ").
  final String? collapsedTitle;

  /// Tiêu đề to thu nhỏ theo scroll, hay đứng yên trên hàng toolbar.
  final bool largeTitle;

  /// Trang nào cần độ cuộn cho riêng mình (hero blur ở Trang chủ) truyền
  /// notifier vào để dùng chung — khỏi nghe scroll ở hai chỗ.
  final ValueNotifier<double>? scrollY;

  /// Vùng chứa tiêu đề lớn, nằm dưới hàng toolbar.
  static const double _expandedExtra = 44;

  /// Số pixel cuộn để tiêu đề co hết cỡ.
  static const double _collapse = 60;

  /// Cuộn quá chừng này thì đổi sang [collapsedTitle].
  static const double _swapAt = 24;

  /// Chiều cao header — nội dung phải chừa đúng chừng này ở phía trên.
  /// Trang không có tiêu đề (chi tiết phim) dùng `largeTitle: false`.
  ///
  /// Gọi từ context của trang (ngoài Scaffold). Còn widget nằm trong body thì
  /// `MediaQuery.paddingOf(context).top` đã đúng bằng chiều cao header.
  static double topInset(BuildContext context, {bool largeTitle = true}) =>
      MediaQuery.paddingOf(context).top +
      kToolbarHeight +
      (largeTitle ? _expandedExtra : 0);

  @override
  State<AppScaffold> createState() => _AppScaffoldState();
}

class _AppScaffoldState extends State<AppScaffold> {
  ValueNotifier<double>? _ownScroll;

  ValueNotifier<double> get _scroll =>
      widget.scrollY ?? (_ownScroll ??= ValueNotifier(0));

  @override
  void dispose() {
    _ownScroll?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final top = mq.padding.top;
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final navigator = Navigator.of(context);
    final canPop = navigator.canPop();
    // Tiêu đề rỗng hoặc largeTitle: false → header chỉ còn hàng toolbar.
    final largeTitle = widget.largeTitle && widget.title.isNotEmpty;
    final extra = largeTitle ? AppScaffold._expandedExtra : 0.0;
    final headerHeight = AppScaffold.topInset(context, largeTitle: largeTitle);

    return Scaffold(
      // Nội dung chảy lên dưới header, header trong suốt mới thấy nội dung.
      extendBodyBehindAppBar: true,
      bottomNavigationBar: widget.bottomNavigationBar,
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(headerHeight),
        child: ValueListenableBuilder<double>(
          valueListenable: _scroll,
          builder: (context, y, _) {
            final t = (y / AppScaffold._collapse).clamp(0.0, 1.0);
            final size = lerpDouble(34, 20, t)!;
            final h = size * 1.2;
            // Đỉnh: tiêu đề nằm trong vùng lớn dưới toolbar. Cuộn: trượt lên
            // giữa toolbar, cỡ chữ bằng AppBar thường.
            final titleTop = lerpDouble(
              top + kToolbarHeight + (extra - h) / 2,
              top + (kToolbarHeight - h) / 2,
              t,
            )!;
            return Stack(
              children: [
                // Scrim tĩnh (không phụ thuộc scroll): nội dung vẫn chảy qua
                // header nhưng chữ không bị poster/panel đè lên.
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          scheme.surface.withValues(alpha: 0.86),
                          scheme.surface.withValues(alpha: 0),
                        ],
                        stops: const [0.45, 1],
                      ),
                    ),
                  ),
                ),
                if (largeTitle)
                  Positioned(
                    left: 16,
                    right: 16,
                    top: titleTop,
                    child: Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.headlineMedium?.copyWith(
                        fontSize: size,
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                Positioned(
                  top: top,
                  left: 4,
                  right: 4,
                  height: kToolbarHeight,
                  child: Row(
                    children: [
                      if (canPop)
                        IconButton(
                          icon: const Icon(Icons.arrow_back),
                          tooltip: 'Quay lại',
                          onPressed: () => navigator.maybePop(),
                        ),
                      if (!largeTitle && widget.title.isNotEmpty)
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(left: canPop ? 0 : 12),
                            child: Text(
                              // Đổi chữ khi cuộn nhưng giữ nguyên cỡ và chỗ.
                              y > AppScaffold._swapAt
                                  ? widget.collapsedTitle ?? widget.title
                                  : widget.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.titleLarge?.copyWith(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        )
                      else
                        const Spacer(),
                      ...?widget.actions,
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
      body: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          // Bỏ qua scroll ngang (PageView của banner, hàng phim ngang): chỉ
          // cuộn dọc của trang mới quyết định độ cuộn.
          if (n.metrics.axis == Axis.vertical) _scroll.value = n.metrics.pixels;
          return false;
        },
        // Scaffold tự đặt padding.top của body thành chiều cao appbar nhưng
        // lệch vài px; ghi đè cho khớp để trang con tính đệm là ra đúng.
        child: MediaQuery(
          data: mq.copyWith(padding: mq.padding.copyWith(top: headerHeight)),
          child: widget.body,
        ),
      ),
    );
  }
}
