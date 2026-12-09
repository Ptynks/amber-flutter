import 'package:flutter/material.dart';

import 'movie_card.dart' show kGridSpacingDefault, movieGridDelegate;

/// Bọc cả một vùng skeleton — 1 ticker cho cả cây con, thay vì mỗi ô một
/// AnimationController (lưới 9 ô = 9 controller chạy song song thì phí).
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, required this.child});

  final Widget child;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  late final Animation<double> _opacity = Tween<double>(
    begin: 0.4,
    end: 1,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(opacity: _opacity, child: widget.child);
  }
}

/// Khối xám bo góc — viên gạch dựng hình.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({super.key, this.width, this.height, this.radius = 8});

  final double? width;
  final double? height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// Card phim giả — cùng khung với `MovieCard` để lưới không nhảy khi data về.
class SkeletonMovieCard extends StatelessWidget {
  const SkeletonMovieCard({super.key});

  @override
  Widget build(BuildContext context) {
    // Cùng hình dạng MovieCard: poster tràn viền + 2 dòng chữ ở đáy.
    return const Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(14)),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          SkeletonBox(radius: 0),
          Positioned(
            left: 8,
            right: 8,
            bottom: 8,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                SkeletonBox(height: 10),
                SizedBox(height: 6),
                SkeletonBox(width: 56, height: 8),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Lưới card giả cho `body:` (GridView) — tab Phim, kết quả tìm kiếm.
class SkeletonGrid extends StatelessWidget {
  const SkeletonGrid({
    super.key,
    this.count = 9,
    this.padding = const EdgeInsets.all(12),
  });

  final int count;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Skeleton(
      child: GridView.builder(
        padding: padding,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: movieGridDelegate(kGridSpacingDefault),
        itemCount: count,
        itemBuilder: (_, _) => const SkeletonMovieCard(),
      ),
    );
  }
}

/// Lưới card giả dạng sliver — gọi trong `CustomScrollView` (trang chủ).
class SkeletonGridSliver extends StatelessWidget {
  const SkeletonGridSliver({
    super.key,
    this.count = 9,
    this.padding = const EdgeInsets.fromLTRB(12, 0, 12, 90),
  });

  final int count;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: padding,
      sliver: SliverGrid(
        gridDelegate: movieGridDelegate(kGridSpacingDefault),
        delegate: SliverChildBuilderDelegate(
          (_, _) => const SkeletonMovieCard(),
          childCount: count,
        ),
      ),
    );
  }
}

/// Trang chủ đang tải: hero + tiêu đề section + lưới.
class SkeletonHome extends StatelessWidget {
  const SkeletonHome({super.key});

  @override
  Widget build(BuildContext context) {
    return const Skeleton(
      child: CustomScrollView(
        physics: NeverScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(child: SkeletonBox(height: 220, radius: 0)),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 20, 16, 12),
              child: SkeletonBox(width: 110, height: 16),
            ),
          ),
          SkeletonGridSliver(),
        ],
      ),
    );
  }
}

/// Trang chi tiết phim đang tải: poster + tiêu đề + mô tả.
class SkeletonDetail extends StatelessWidget {
  const SkeletonDetail({super.key});

  @override
  Widget build(BuildContext context) {
    return const Skeleton(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 120, height: 180, radius: 12),
                SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonBox(height: 18),
                      SizedBox(height: 10),
                      SkeletonBox(width: 130, height: 12),
                      SizedBox(height: 10),
                      SkeletonBox(width: 90, height: 12),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 20),
            SkeletonBox(height: 40, radius: 12),
            SizedBox(height: 20),
            SkeletonBox(height: 12),
            SizedBox(height: 8),
            SkeletonBox(height: 12),
            SizedBox(height: 8),
            SkeletonBox(height: 12),
            SizedBox(height: 8),
            SkeletonBox(width: 180, height: 12),
          ],
        ),
      ),
    );
  }
}
