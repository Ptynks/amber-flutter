import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../settings/settings_controller.dart';

/// Một lượt xem phim — lưu local bằng SharedPreferences, không server.
class WatchEntry {
  const WatchEntry({
    required this.slug,
    required this.source,
    required this.episodeSlug,
    required this.episodeName,
    required this.movieName,
    this.originName = '',
    this.coverUrl = '',
    this.quality = '',
    this.watchedAt = 0,
  });

  final String slug;
  final String source;
  final String episodeSlug;
  final String episodeName;
  final String movieName;

  /// Dùng cho hiển thị — giữ đồng bộ với lưới "Phim mới" (cùng MovieCard).
  final String originName;
  final String coverUrl;
  final String quality;

  /// Epoch ms — bản ghi mới nhất được đẩy lên đầu list khi ghi.
  final int watchedAt;

  Map<String, dynamic> toJson() => {
    'slug': slug,
    'source': source,
    'episodeSlug': episodeSlug,
    'episodeName': episodeName,
    'movieName': movieName,
    'originName': originName,
    'coverUrl': coverUrl,
    'quality': quality,
    'watchedAt': watchedAt,
  };

  factory WatchEntry.fromJson(Map<String, dynamic> json) => WatchEntry(
    slug: json['slug'] as String? ?? '',
    source: json['source'] as String? ?? 'nguonc',
    episodeSlug: json['episodeSlug'] as String? ?? '',
    episodeName: json['episodeName'] as String? ?? '',
    movieName: json['movieName'] as String? ?? '',
    originName: json['originName'] as String? ?? '',
    coverUrl: json['coverUrl'] as String? ?? '',
    quality: json['quality'] as String? ?? '',
    watchedAt: (json['watchedAt'] as num? ?? 0).toInt(),
  );
}

class WatchHistoryController extends Notifier<List<WatchEntry>> {
  static const _k = 'watch_history';

  /// Giới hạn số phim giữ lại — mỗi phim chỉ 1 bản ghi mới nhất.
  static const _max = 50;

  @override
  List<WatchEntry> build() {
    final raw = ref.watch(prefsProvider).getString(_k);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List;
      return [
        for (final e in list)
          if (e is Map<String, dynamic> &&
              (e['slug'] as String? ?? '').isNotEmpty)
            WatchEntry.fromJson(e),
      ];
    } catch (_) {
      // Dữ liệu hỏng → bắt đầu lại từ rỗng thay vì crash app.
      return const [];
    }
  }

  /// Ghi lượt xem: phim đã có → thay bản ghi cũ và đẩy lên đầu.
  void record(WatchEntry entry) {
    if (entry.slug.isEmpty) return;
    final next = [
      entry,
      ...state.where(
        (e) => !(e.slug == entry.slug && e.source == entry.source),
      ),
    ].take(_max).toList();
    _save(next);
  }

  void remove(String slug, String source) {
    _save(state.where((e) => !(e.slug == slug && e.source == source)).toList());
  }

  void clear() => _save(const []);

  void _save(List<WatchEntry> next) {
    state = next;
    ref
        .read(prefsProvider)
        .setString(_k, jsonEncode([for (final e in next) e.toJson()]));
  }
}

final watchHistoryProvider =
    NotifierProvider<WatchHistoryController, List<WatchEntry>>(
      WatchHistoryController.new,
    );
