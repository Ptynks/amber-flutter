import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../sources/models/movie.dart';
import '../settings/settings_controller.dart';

/// Một phim đã đánh dấu yêu thích — lưu local bằng SharedPreferences, không server.
class FavoriteEntry {
  const FavoriteEntry({
    required this.slug,
    required this.source,
    required this.name,
    this.originName = '',
    this.coverUrl = '',
    this.quality = '',
    this.episodeCurrent = '',
    this.addedAt = 0,
  });

  final String slug;
  final String source;
  final String name;
  final String originName;
  final String coverUrl;
  final String quality;
  final String episodeCurrent;

  /// Epoch ms — phim mới thêm được đẩy lên đầu list.
  final int addedAt;

  /// Trở lại [MovieLite] để dùng lại [MovieGrid]/`MovieCard`, không viết card mới.
  MovieLite toMovieLite() => MovieLite(
    id: slug,
    name: name,
    slug: slug,
    source: source,
    originName: originName,
    posterUrl: coverUrl,
    quality: quality,
    episodeCurrent: episodeCurrent,
  );

  Map<String, dynamic> toJson() => {
    'slug': slug,
    'source': source,
    'name': name,
    'originName': originName,
    'coverUrl': coverUrl,
    'quality': quality,
    'episodeCurrent': episodeCurrent,
    'addedAt': addedAt,
  };

  factory FavoriteEntry.fromJson(Map<String, dynamic> json) => FavoriteEntry(
    slug: json['slug'] as String? ?? '',
    source: json['source'] as String? ?? 'nguonc',
    name: json['name'] as String? ?? '',
    originName: json['originName'] as String? ?? '',
    coverUrl: json['coverUrl'] as String? ?? '',
    quality: json['quality'] as String? ?? '',
    episodeCurrent: json['episodeCurrent'] as String? ?? '',
    addedAt: (json['addedAt'] as num? ?? 0).toInt(),
  );
}

class FavoritesController extends Notifier<List<FavoriteEntry>> {
  static const _k = 'favorites';

  @override
  List<FavoriteEntry> build() {
    final raw = ref.watch(prefsProvider).getString(_k);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List;
      return [
        for (final e in list)
          if (e is Map<String, dynamic> &&
              (e['slug'] as String? ?? '').isNotEmpty)
            FavoriteEntry.fromJson(e),
      ];
    } catch (_) {
      // Dữ liệu hỏng → bắt đầu lại từ rỗng thay vì crash app.
      return const [];
    }
  }

  bool contains(String slug, String source) =>
      state.any((e) => e.slug == slug && e.source == source);

  /// Thêm nếu chưa có, bỏ khỏi danh sách nếu đã có.
  void toggle(FavoriteEntry entry) {
    if (entry.slug.isEmpty) return;
    if (contains(entry.slug, entry.source)) {
      remove(entry.slug, entry.source);
    } else {
      _save([entry, ...state]);
    }
  }

  void remove(String slug, String source) => _save(
    state.where((e) => !(e.slug == slug && e.source == source)).toList(),
  );

  void clear() => _save(const []);

  void _save(List<FavoriteEntry> next) {
    state = next;
    ref
        .read(prefsProvider)
        .setString(_k, jsonEncode([for (final e in next) e.toJson()]));
  }
}

final favoritesProvider =
    NotifierProvider<FavoritesController, List<FavoriteEntry>>(
      FavoritesController.new,
    );
