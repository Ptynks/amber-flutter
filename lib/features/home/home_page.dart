import 'dart:async';
import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../sources/models/movie.dart';
import '../../sources/movie_repository.dart';
import '../history/watch_history.dart';
import '../profile/profile.dart';
import '../shared/app_scaffold.dart';
import '../shared/error_view.dart';
import '../shared/movie_card.dart';
import '../settings/settings_controller.dart';
import '../shared/skeleton.dart';

final homeProvider = FutureProvider.autoDispose<List<MovieLite>>(
  (ref) => ref.watch(movieRepositoryProvider).home(),
);

/// Số phim đầu list dùng làm banner Heroes — phần còn lại xuống lưới "Phim mới"
/// (không hiển thị trùng để 2 section rõ ràng là 2 nhóm khác nhau).
const _heroCount = 5;

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  /// Độ cuộn của trang chủ — header và hero blur cùng nghe một notifier.
  final ValueNotifier<double> _scrollY = ValueNotifier(0);

  @override
  void dispose() {
    _scrollY.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final home = ref.watch(homeProvider);
    final history = ref.watch(watchHistoryProvider);

    return AppScaffold(
      title: 'Amber',
      // Cuộn xuống thì đổi chữ, không đổi cỡ/chỗ: "Amber" → tên tab.
      collapsedTitle: 'Trang chủ',
      largeTitle: false,
      // Header nghe chung notifier với hero → blur và tiêu đề bám cùng một
      // con số scroll.
      scrollY: _scrollY,
      actions: [
        // Avatar người dùng → trang Hồ sơ. Chữ cái đầu của tên đã đặt.
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: GestureDetector(
            onTap: () => context.push('/profile'),
            child: CircleAvatar(
              radius: 16,
              foregroundImage: profileAvatarImage(ref),
              child: Text(
                ref.watch(profileNameProvider).substring(0, 1).toUpperCase(),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ],
      body: switch (home) {
        AsyncData(:final value) when value.isEmpty && history.isEmpty =>
          const _Empty(),
        AsyncData(:final value) => RefreshIndicator(
          onRefresh: () => ref.refresh(homeProvider.future),
          child: _HomeBody(movies: value, history: history, scrollY: _scrollY),
        ),
        AsyncError(:final error) => ErrorView(
          error: error,
          onRetry: () => ref.invalidate(homeProvider),
        ),
        _ => const SkeletonHome(),
      },
    );
  }
}

/// Toàn bộ nội dung trang chủ — 3 section tách bạch: Heroes → Tiếp tục xem → Phim mới.
class _HomeBody extends ConsumerWidget {
  const _HomeBody({
    required this.movies,
    required this.history,
    required this.scrollY,
  });

  final List<MovieLite> movies;
  final List<WatchEntry> history;
  final ValueNotifier<double> scrollY;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final spacing = ref.watch(settingsProvider.select((s) => s.gridSpacing));
    final heroes = movies.take(_heroCount).toList();
    final rest = movies.skip(_heroCount).toList();

    void openDetail(MovieLite movie) =>
        context.push('/movie/${movie.slug}?source=${movie.source}');

    return CustomScrollView(
      // Luôn cuộn được (kể cả khi thiếu nội dung) để RefreshIndicator bắt được kéo.
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        // Chừa đúng chiều cao header trong suốt ở trên hero: thiếu khoảng này
        // thì chữ "Amber" + avatar che mất phần trên của ảnh.
        // Trong body, padding.top đã bằng chiều cao header (không cộng thêm
        // kToolbarHeight như topInset — sẽ dư đúng một hàng toolbar).
        SliverToBoxAdapter(
          child: SizedBox(height: MediaQuery.paddingOf(context).top),
        ),
        if (heroes.isNotEmpty)
          SliverToBoxAdapter(
            child: _HeroCarousel(
              movies: heroes,
              onOpen: openDetail,
              scrollY: scrollY,
            ),
          ),
        if (history.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: _SectionHeader(
              title: 'Tiếp tục xem',
              onMore: () => context.push('/history'),
            ),
          ),
          SliverToBoxAdapter(child: _ContinueRow(history: history)),
        ],
        if (rest.isNotEmpty) ...[
          const SliverToBoxAdapter(child: _SectionHeader(title: 'Phim mới')),
          SliverPadding(
            // đáy 90 để hàng cuối không nằm dưới pill kính (extendBody).
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 90),
            sliver: SliverGrid(
              gridDelegate: movieGridDelegate(spacing),
              delegate: SliverChildBuilderDelegate(
                (context, index) => MovieCard(
                  movie: rest[index],
                  onTap: () => openDetail(rest[index]),
                ),
                childCount: rest.length,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Tiêu đề section — cùng style cho mọi section để trang nhất quán.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.onMore});

  final String title;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 4, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          if (onMore != null)
            IconButton(
              icon: const Icon(Icons.chevron_right),
              tooltip: 'Xem tất cả',
              onPressed: onMore,
            ),
        ],
      ),
    );
  }
}

/// "Tiếp tục xem" — dùng lại [MovieCard] để hiển thị thông tin đồng bộ với lưới
/// (poster + badge nguồn/chất lượng + tên + tập). Bấm vào mở thẳng tập đang xem dở.
class _ContinueRow extends StatelessWidget {
  const _ContinueRow({required this.history});

  final List<WatchEntry> history;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 210,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: history.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final e = history[index];
          // WatchEntry → MovieLite để tái dùng MovieCard, không viết card mới.
          final movie = MovieLite(
            id: e.slug,
            name: e.movieName,
            slug: e.slug,
            source: e.source,
            originName: e.originName,
            posterUrl: e.coverUrl,
            quality: e.quality,
            episodeCurrent: e.episodeName,
          );
          return SizedBox(
            width: 120,
            child: MovieCard(
              movie: movie,
              onTap: () => context.push(
                '/movie/${e.slug}/watch?source=${e.source}&ep=${e.episodeSlug}',
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Banner Heroes — phim mới nổi bật, tự chuyển trang, có dots chỉ vị trí.
class _HeroCarousel extends StatefulWidget {
  const _HeroCarousel({
    required this.movies,
    required this.onOpen,
    required this.scrollY,
  });

  final List<MovieLite> movies;
  final void Function(MovieLite movie) onOpen;
  final ValueListenable<double> scrollY;

  @override
  State<_HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<_HeroCarousel> {
  final PageController _controller = PageController();
  Timer? _timer;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    // Chỉ auto-chuyển khi có hơn 1 phim.
    if (widget.movies.length > 1) {
      _timer = Timer.periodic(
        const Duration(seconds: 5),
        (_) => _autoAdvance(),
      );
    }
  }

  void _autoAdvance() {
    if (!mounted || !_controller.hasClients) return;
    // Đang kéo tay hoặc đang animate → bỏ qua nhịp này, không giật trang.
    if (_controller.position.isScrollingNotifier.value) return;
    final next = (_page + 1) % widget.movies.length;
    _controller.animateToPage(
      next,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOut,
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.movies.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;

    return SizedBox(
      // Header giờ chỉ còn 1 hàng toolbar → hero cao thêm cho ảnh thoáng.
      height: 320,
      child: Stack(
        children: [
          PageView.builder(
            controller: _controller,
            itemCount: widget.movies.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (context, i) => _HeroCard(
              movie: widget.movies[i],
              scrollY: widget.scrollY,
              onTap: () => widget.onOpen(widget.movies[i]),
            ),
          ),
          if (widget.movies.length > 1)
            Positioned(
              // Trên lớp chuyển màu (bắt đầu ở 0.825 * 320 = 264dp).
              bottom: 58,
              left: 0,
              right: 0,
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < widget.movies.length; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: i == _page ? 18 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: i == _page ? scheme.primary : Colors.white38,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 1 banner hero: ảnh full + gradient + badge + khối thông tin dưới cùng.
/// Dùng chung [MovieBadge] với lưới để badge/gradient đồng bộ giữa các section.
///
/// Blur theo kiểu Mochy: ảnh nét khi ở đỉnh, vuốt lên thì blur tăng dần và
/// tối đi, còn chữ/badge giữ nguyên nét (blur chỉ đặt trên ảnh).
class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.movie,
    required this.scrollY,
    required this.onTap,
  });

  final MovieLite movie;
  final ValueListenable<double> scrollY;
  final VoidCallback onTap;

  /// Blur tối đa (sigma) khi hero đã cuộn hết chiều cao của nó.
  static const _maxBlur = 20.0;
  static const _heroHeight = 320.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final image = CachedNetworkImage(
      imageUrl: movie.coverUrl,
      fit: BoxFit.cover,
      placeholder: (_, _) => ColoredBox(color: scheme.surfaceContainerHighest),
      errorWidget: (_, _, _) => ColoredBox(
        color: scheme.surfaceContainerHighest,
        child: const Icon(Icons.broken_image_outlined),
      ),
    );

    return Semantics(
      // Một nhãn duy nhất cho cả banner, không để screen reader đọc rời ảnh/chữ.
      button: true,
      label: 'Mở chi tiết phim ${movie.name}',
      onTap: onTap,
      child: ExcludeSemantics(
        child: GestureDetector(
          onTap: onTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ValueListenableBuilder<double>(
                valueListenable: scrollY,
                // child truyền vào builder → ảnh không bị tạo lại mỗi frame.
                child: image,
                builder: (context, y, img) {
                  final t = (y / _heroHeight).clamp(0.0, 1.0);
                  final art = img!;
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      // t == 0 → không tạo layer blur, giữ nguyên ảnh gốc.
                      if (t == 0)
                        art
                      else
                        ImageFiltered(
                          imageFilter: ImageFilter.blur(
                            sigmaX: _maxBlur * t,
                            sigmaY: _maxBlur * t,
                          ),
                          child: art,
                        ),
                      if (t > 0)
                        // Scrim tối dần: blur làm ảnh sáng nhoè, cần hạ sáng để
                        // chữ trắng vẫn đủ tương phản.
                        ColoredBox(
                          color: Colors.black.withValues(alpha: 0.35 * t),
                        ),
                    ],
                  );
                },
              ),
              // Gradient tối để chữ lớn trên banner đọc được — dừng ở 0.8 để nhường
              // phần đáy cho lớp chuyển màu sang nền trang.
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black87],
                    stops: [0.3, 0.8],
                  ),
                ),
              ),
              // Chuyển màu dần sang đúng màu nền trang ở 56dp cuối → hết đường cắt
              // giữa banner và lưới "Phim mới".
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      scheme.surface.withValues(alpha: 0),
                      scheme.surface,
                    ],
                    stops: const [0.825, 1],
                  ),
                ),
              ),
              // Đối xứng ở phía trên: 56dp đầu hoà vào nền trang nên mép ảnh ngay
              // dưới header không còn là một đường cắt ngang.
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      scheme.surface,
                      scheme.surface.withValues(alpha: 0),
                    ],
                    stops: const [0, 0.175],
                  ),
                ),
              ),
              if (movie.quality.isNotEmpty)
                Positioned(
                  top: 12,
                  right: 12,
                  child: MovieBadge(
                    text: movie.quality,
                    background: scheme.primary,
                    foreground: scheme.onPrimary,
                  ),
                ),
              Positioned(
                left: 16,
                right: 16,
                // Chừa 76dp đáy cho lớp chuyển màu sang nền trang, chữ không nằm
                // trên vùng đã nhạt màu (chữ trắng, nền sáng thì mất tương phản).
                bottom: 76,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    MovieBadge(
                      text: sourceLabel(movie.source),
                      background: Colors.black54,
                      foreground: Colors.white,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      movie.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (movie.originName.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        movie.originName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall?.copyWith(color: Colors.white70),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.play_circle_outline,
                          size: 16,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            movie.episodeCurrent.isEmpty
                                ? 'Đang cập nhật'
                                : movie.episodeCurrent,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.bodyMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Empty extends ConsumerWidget {
  const _Empty();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Chưa có phim nào. Kiểm tra lại nguồn phim ở Cài đặt.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.tonalIcon(
              onPressed: () => ref.invalidate(homeProvider),
              icon: const Icon(Icons.replay),
              label: const Text('Thử lại'),
            ),
            TextButton(
              onPressed: () => context.push('/settings'),
              child: const Text('Mở Cài đặt'),
            ),
          ],
        ),
      ),
    );
  }
}
