import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../sources/models/movie.dart';
import '../history/watch_history.dart';
import '../shared/app_scaffold.dart';
import '../shared/movie_card.dart';
import '../settings/settings_controller.dart';

/// Trang xem tiếp toàn bộ phim đang xem dở — route `/history`.
///
/// Bấm 1 phim → mở thẳng tập đang xem dở (khác Trang chủ: vào chi tiết).
class HistoryPage extends ConsumerWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(watchHistoryProvider);
    final spacing = ref.watch(settingsProvider.select((s) => s.gridSpacing));

    // Map WatchEntry → MovieLite để dùng lại MovieGrid, không viết card mới.
    final movies = [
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

    return AppScaffold(
      title: 'Tiếp tục xem',
      actions: [
        if (history.isNotEmpty)
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Xóa lịch sử',
            onPressed: () => _confirmClear(context, ref),
          ),
      ],
      // Dòng gợi ý đứng yên dưới header nên đệm thay vì để lưới chui lên.
      body: Padding(
        padding: EdgeInsets.only(top: AppScaffold.topInset(context)),
        child: history.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Chưa có phim nào đang xem dở.'),
                      const SizedBox(height: 16),
                      FilledButton.tonalIcon(
                        onPressed: () => context.go('/'),
                        icon: const Icon(Icons.home_outlined),
                        label: const Text('Về trang chủ'),
                      ),
                    ],
                  ),
                ),
              )
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Text(
                      'Nhấn giữ phim để xóa khỏi lịch sử',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  Expanded(
                    child: MovieGrid(
                      spacing: spacing,
                      movies: movies,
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
                      onLongPress: (movie) =>
                          _confirmRemove(context, ref, movie),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Future<void> _confirmRemove(
    BuildContext context,
    WidgetRef ref,
    MovieLite movie,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa phim này?'),
        content: Text('Xóa "${movie.name}" khỏi danh sách "Tiếp tục xem"?'),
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
      ref.read(watchHistoryProvider.notifier).remove(movie.slug, movie.source);
    }
  }

  Future<void> _confirmClear(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa lịch sử?'),
        content: const Text('Xóa toàn bộ danh sách "Tiếp tục xem"?'),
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
      ref.read(watchHistoryProvider.notifier).clear();
    }
  }
}
