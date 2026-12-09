import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../sources/models/movie.dart';
import '../history/watch_history.dart';
import '../shared/app_scaffold.dart';
import '../shared/movie_card.dart';
import '../settings/settings_controller.dart';
import 'favorites.dart';

/// Tab "Thư viện": 2 khối — phim đang xem dở và phim yêu thích.
///
/// Bấm phim "Đang xem" → vào thẳng tập đang dở (như trang Tiếp tục xem);
/// bấm phim "Yêu thích" → trang chi tiết.
class FavoritesPage extends ConsumerWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorites = ref.watch(favoritesProvider);
    final history = ref.watch(watchHistoryProvider);
    final spacing = ref.watch(settingsProvider.select((s) => s.gridSpacing));

    // Map WatchEntry → MovieLite để dùng lại MovieGrid, không viết card mới.
    final watching = [
      for (final e in history)
        MovieLite(
          id: e.slug,
          name: e.movieName,
          slug: e.slug,
          source: e.source,
          posterUrl: e.coverUrl,
          quality: e.quality,
          episodeCurrent: e.episodeName,
        ),
    ];
    final favMovies = [for (final e in favorites) e.toMovieLite()];

    return AppScaffold(
      title: 'Thư viện',
      actions: [
        if (favorites.isNotEmpty)
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Xóa yêu thích',
            onPressed: () => _confirmClear(context, ref),
          ),
      ],
      body: watching.isEmpty && favMovies.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Chưa có phim nào trong thư viện.'),
                    const SizedBox(height: 16),
                    FilledButton.tonalIcon(
                      onPressed: () => context.go('/'),
                      icon: const Icon(Icons.home_outlined),
                      label: const Text('Khám phá phim'),
                    ),
                  ],
                ),
              ),
            )
          : CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: SizedBox(height: AppScaffold.topInset(context)),
                ),
                if (watching.isNotEmpty) ...[
                  const SliverToBoxAdapter(child: _SectionHeader('Đang xem')),
                  _grid(
                    movies: watching,
                    spacing: spacing,
                    onOpen: (movie) {
                      final entry = ref
                          .read(watchHistoryProvider)
                          .firstWhereOrNull(
                            (e) =>
                                e.slug == movie.slug &&
                                e.source == movie.source,
                          );
                      if (entry == null) return;
                      context.push(
                        '/movie/${movie.slug}/watch?source=${movie.source}&ep=${entry.episodeSlug}',
                      );
                    },
                  ),
                ],
                if (favMovies.isNotEmpty) ...[
                  const SliverToBoxAdapter(child: _SectionHeader('Yêu thích')),
                  _grid(
                    movies: favMovies,
                    spacing: spacing,
                    onOpen: (movie) => context.push(
                      '/movie/${movie.slug}?source=${movie.source}',
                    ),
                  ),
                ],
                // Chừa chỗ cho pill kính của nav (Scaffold extendBody).
                const SliverToBoxAdapter(child: SizedBox(height: 90)),
              ],
            ),
    );
  }

  Widget _grid({
    required List<MovieLite> movies,
    required double spacing,
    required void Function(MovieLite movie) onOpen,
  }) => SliverPadding(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    sliver: SliverGrid(
      gridDelegate: movieGridDelegate(spacing),
      delegate: SliverChildBuilderDelegate(
        (context, index) =>
            MovieCard(movie: movies[index], onTap: () => onOpen(movies[index])),
        childCount: movies.length,
      ),
    ),
  );

  Future<void> _confirmClear(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa yêu thích?'),
        content: const Text('Xóa toàn bộ danh sách phim yêu thích?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      ref.read(favoritesProvider.notifier).clear();
    }
  }
}

/// Tiêu đề khối — cùng kiểu với header section ở Trang chủ.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title,
        style: Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }
}
