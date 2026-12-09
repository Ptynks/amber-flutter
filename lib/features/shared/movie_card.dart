import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../sources/models/movie.dart';
import '../../sources/movie_repository.dart';
import '../settings/settings_controller.dart';

/// Card phim kiểu poster rạp: ảnh tràn viền bo góc, tên phim + tập nằm trên
/// scrim tối ở đáy. Không có khung card xám — poster tự là card.
/// Dùng chung cho trang chủ, tab Phim, tìm kiếm, lịch sử, yêu thích.
class MovieCard extends ConsumerStatefulWidget {
  const MovieCard({
    super.key,
    required this.movie,
    this.onTap,
    this.onLongPress,
  });

  final MovieLite movie;
  final VoidCallback? onTap;

  /// Nhấn giữ — dùng để xóa 1 phim trong trang lịch sử.
  final VoidCallback? onLongPress;

  @override
  ConsumerState<MovieCard> createState() => _MovieCardState();
}

class _MovieCardState extends ConsumerState<MovieCard>
    with SingleTickerProviderStateMixin {
  /// Card trượt lên + hiện dần khi vào khung hình. Nhịp Mochy: 220ms,
  /// easeOutCubic, không bounce, không scale. Thời lượng chỉnh được trong
  /// Cài đặt (0 = tắt).
  late final AnimationController _controller;

  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  bool _started = false;

  @override
  void initState() {
    super.initState();
    // Khởi tạo ngay: để `late` lazy thì card bị dispose trước lần build đầu
    // sẽ tạo AnimationController trong dispose → crash.
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: kCardAnimDefault),
    );
    final curve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _fade = curve;
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(curve);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final ms = ref.read(settingsProvider).cardAnimMs;
    _controller.duration = Duration(milliseconds: ms);
    // Tắt hiệu ứng trong Cài đặt (0ms) hoặc hệ thống bật "giảm chuyển động"
    // (trợ năng) → hiện luôn, không trượt.
    if (ms == 0 || MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _fade,
    child: SlideTransition(position: _slide, child: _card(context)),
  );

  Widget _card(BuildContext context) {
    final movie = widget.movie;
    final onTap = widget.onTap;
    final onLongPress = widget.onLongPress;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(14);

    return Card(
      clipBehavior: Clip.antiAlias,
      // Poster tự là card — không tô nền xám cạnh tranh với ảnh.
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.35)),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          CachedNetworkImage(
            imageUrl: movie.coverUrl,
            fit: BoxFit.cover,
            placeholder: (_, _) => ColoredBox(color: scheme.surface),
            errorWidget: (_, _, _) => ColoredBox(
              color: scheme.surface,
              child: Icon(Icons.broken_image_outlined, color: scheme.outline),
            ),
          ),
          // Scrim: tối dần về đáy để tên phim luôn đọc được, kể cả poster sáng.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Color(0x40000000),
                  Color(0xB8000000),
                  Color(0xF2000000),
                ],
                stops: [0.42, 0.62, 0.86, 1],
              ),
            ),
          ),
          if (movie.source.isNotEmpty)
            Positioned(
              top: 6,
              left: 6,
              child: MovieBadge(
                text: sourceLabel(movie.source).toUpperCase(),
                background: Colors.black38,
                foreground: Colors.white70,
                fontSize: 8.5,
              ),
            ),
          if (movie.quality.isNotEmpty)
            Positioned(
              top: 6,
              right: 6,
              child: MovieBadge(
                text: movie.quality,
                background: scheme.primary,
                foreground: scheme.onPrimary,
              ),
            ),
          Positioned(
            left: 8,
            right: 8,
            bottom: 8,
            // Card tỉ lệ cố định: chặn phóng chữ quá lớn để chữ không bị cắt.
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    movie.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.labelLarge?.copyWith(
                      color: Colors.white,
                      fontSize: 13,
                      height: 1.2,
                      letterSpacing: -0.1,
                      fontWeight: FontWeight.w700,
                      shadows: const [
                        Shadow(
                          color: Color(0x99000000),
                          blurRadius: 6,
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Icon(Icons.play_arrow, size: 12, color: scheme.primary),
                      const SizedBox(width: 2),
                      Expanded(
                        child: Text(
                          movie.episodeCurrent.isEmpty
                              ? 'Đang cập nhật'
                              : movie.episodeCurrent,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.labelSmall?.copyWith(
                            color: Colors.white,
                            fontSize: 10,
                            height: 1.2,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          // Lớp chạm nằm trên ảnh để ripple hiện ra (ink luôn vẽ dưới child).
          Positioned.fill(
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: onTap,
                onLongPress: onLongPress,
                borderRadius: radius,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Nhãn nhỏ bo tròn (badge) cho chất lượng / nguồn phim.
class MovieBadge extends StatelessWidget {
  const MovieBadge({
    super.key,
    required this.text,
    required this.background,
    required this.foreground,
    this.fontSize = 9.5,
  });

  final String text;
  final Color background;
  final Color foreground;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: fontSize,
          height: 1.15,
          letterSpacing: 0.2,
          fontWeight: FontWeight.w800,
          color: foreground,
        ),
      ),
    );
  }
}

/// Thời lượng hiệu ứng card xuất hiện (ms) — chỉnh trong Cài đặt. 0 = tắt.
const kCardAnimMin = 0;
const kCardAnimMax = 400;
const kCardAnimDefault = 220;

/// Khoảng cách giữa các poster — người dùng chỉnh được trong Cài đặt.
const kGridSpacingMin = 4.0;
const kGridSpacingMax = 24.0;
const kGridSpacingDefault = 12.0;

/// Grid poster cho các màn listing. [spacing] đọc từ cài đặt.
SliverGridDelegate movieGridDelegate(double spacing) =>
    SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 3,
      mainAxisSpacing: spacing,
      crossAxisSpacing: spacing,
      childAspectRatio: 0.62,
    );

class MovieGrid extends StatelessWidget {
  const MovieGrid({
    super.key,
    required this.movies,
    required this.onOpen,
    required this.spacing,
    this.onLongPress,
    this.padding = const EdgeInsets.all(12),
  });

  final List<MovieLite> movies;
  final void Function(MovieLite movie) onOpen;

  /// Nhấn giữ card — không truyền thì không có hành vi nhấn giữ.
  final void Function(MovieLite movie)? onLongPress;

  /// Khoảng cách giữa các poster (dp) — xem `gridSpacing` trong Cài đặt.
  final double spacing;

  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: padding,
      gridDelegate: movieGridDelegate(spacing),
      itemCount: movies.length,
      itemBuilder: (context, index) {
        final movie = movies[index];
        return MovieCard(
          movie: movie,
          onTap: () => onOpen(movie),
          onLongPress: onLongPress == null ? null : () => onLongPress!(movie),
        );
      },
    );
  }
}
