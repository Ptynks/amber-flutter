import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../sources/models/movie.dart';
import '../../sources/movie_repository.dart';
import '../favorites/favorites.dart';
import '../shared/app_scaffold.dart';
import '../shared/error_view.dart';
import '../shared/skeleton.dart';

/// Key của provider: `slug|sourceId` — mỗi nguồn có endpoint chi tiết khác nhau.
final detailProvider = FutureProvider.autoDispose.family<MovieDetail?, String>((
  ref,
  key,
) {
  final parts = key.split('|');
  return ref.read(movieRepositoryProvider).detail(parts.first, parts.last);
});

class MovieDetailPage extends ConsumerWidget {
  const MovieDetailPage({super.key, required this.slug, required this.source});

  final String slug;
  final String source;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(detailProvider('$slug|$source'));
    final favorites = ref.watch(favoritesProvider);
    final movie = detail.value;
    final isFav =
        movie != null &&
        favorites.any((e) => e.slug == movie.slug && e.source == movie.source);

    return AppScaffold(
      // Tên phim đã nằm to trong body → header chỉ có icon.
      title: '',
      actions: [
        if (movie != null)
          IconButton(
            icon: Icon(isFav ? Icons.favorite : Icons.favorite_border),
            color: isFav ? Theme.of(context).colorScheme.error : null,
            tooltip: isFav ? 'Bỏ yêu thích' : 'Thêm yêu thích',
            onPressed: () => _toggleFavorite(ref, movie),
          ),
      ],
      body: switch (detail) {
        AsyncData(:final value) =>
          value == null
              ? const Center(child: Text('Không tìm thấy phim'))
              : _DetailBody(movie: value),
        AsyncError(:final error) => ErrorView(
          error: error,
          onRetry: () => ref.invalidate(detailProvider('$slug|$source')),
        ),
        _ => const SkeletonDetail(),
      },
      // Nút xem dính đáy — trước đây nằm cuối ListView, sau cả tường tập.
      bottomNavigationBar: movie == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: movie.hasPlayableEpisode
                        ? () => _openPlayer(
                            context,
                            movie,
                            movie.firstPlayableEpisode!.slug,
                          )
                        : null,
                    icon: const Icon(Icons.play_arrow),
                    label: Text(
                      movie.hasPlayableEpisode
                          ? 'Xem phim'
                          : 'Chưa có tập phát được',
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  void _toggleFavorite(WidgetRef ref, MovieDetail movie) {
    ref
        .read(favoritesProvider.notifier)
        .toggle(
          FavoriteEntry(
            slug: movie.slug,
            source: movie.source,
            name: movie.name,
            originName: movie.originName,
            coverUrl: movie.coverUrl,
            quality: movie.quality,
            episodeCurrent: movie.episodeCurrent,
            addedAt: DateTime.now().millisecondsSinceEpoch,
          ),
        );
  }
}

/// Mở màn hình xem phim — `episodeSlug` null = phát tập đầu tiên phát được.
void _openPlayer(BuildContext context, MovieDetail movie, String episodeSlug) {
  context.push(
    Uri(
      path: '/movie/${movie.slug}/watch',
      queryParameters: {'source': movie.source, 'ep': episodeSlug},
    ).toString(),
  );
}

/// Số tập hiện trước khi phải bấm "Xem tất cả" — 40 ActionChip đẩy nội dung dài vô ích.
const _maxEpisodesPreview = 12;

class _DetailBody extends StatefulWidget {
  const _DetailBody({required this.movie});

  final MovieDetail movie;

  @override
  State<_DetailBody> createState() => _DetailBodyState();
}

class _DetailBodyState extends State<_DetailBody> {
  bool _showAllEpisodes = false;

  @override
  Widget build(BuildContext context) {
    final movie = widget.movie;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    // Thông tin tĩnh ngăn bằng dấu · thay vì Chip — Chip trông như bộ lọc bấm được.
    final meta = [
      movie.year,
      movie.quality,
      movie.episodeCurrent,
      movie.time,
    ].where((e) => e.isNotEmpty).join(' · ');

    return ListView(
      // MediaQuery.padding.top trong body = chiều cao header (AppScaffold ghi
      // đè) → poster không chui xuống dưới header trong suốt.
      padding: EdgeInsets.fromLTRB(
        16,
        MediaQuery.paddingOf(context).top + 16,
        16,
        16,
      ),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 120,
                child: AspectRatio(
                  aspectRatio: 2 / 3,
                  child: CachedNetworkImage(
                    imageUrl: movie.coverUrl,
                    fit: BoxFit.cover,
                    errorWidget: (_, _, _) =>
                        ColoredBox(color: scheme.surfaceContainerHighest),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(movie.name, style: text.titleLarge),
                  if (movie.originName.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      movie.originName,
                      style: text.bodyMedium?.copyWith(color: scheme.outline),
                    ),
                  ],
                  if (meta.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      meta,
                      style: text.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        if (movie.description.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(movie.description),
        ],
        if (movie.categories.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'Thể loại: ${movie.categories.map((c) => c.name).join(', ')}',
            style: text.bodyMedium,
          ),
        ],
        if (movie.actors.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text('Diễn viên: ${movie.actors.join(', ')}', style: text.bodySmall),
        ],
        for (final server in movie.servers) ...[
          const SizedBox(height: 24),
          Text(server.serverName, style: text.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final episode in _visibleEpisodes(server))
                ActionChip(
                  label: Text(episode.name),
                  visualDensity: VisualDensity.compact,
                  onPressed: episode.isPlayable
                      ? () => _openPlayer(context, movie, episode.slug)
                      : null,
                ),
            ],
          ),
          if (_canCollapse(server))
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () =>
                    setState(() => _showAllEpisodes = !_showAllEpisodes),
                child: Text(
                  _showAllEpisodes
                      ? 'Thu gọn'
                      : 'Xem tất cả ${server.items.length} tập',
                ),
              ),
            ),
        ],
        const SizedBox(height: 24),
      ],
    );
  }

  Iterable<EpisodeItem> _visibleEpisodes(EpisodeServer server) {
    if (_showAllEpisodes || server.items.length <= _maxEpisodesPreview) {
      return server.items;
    }
    return server.items.take(_maxEpisodesPreview);
  }

  bool _canCollapse(EpisodeServer server) =>
      server.items.length > _maxEpisodesPreview;
}
