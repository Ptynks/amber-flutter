import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/app_config.dart';
import '../features/settings/settings_controller.dart';
import 'api_client.dart';
import 'models/movie.dart';
import 'movie_source.dart';
import 'nguonc_source.dart';
import 'phimapi_source.dart';

/// Toàn bộ nguồn phim đã đăng ký.
///
/// Thêm nguồn mới = 1 file `MovieSource` + 1 dòng ở đây.
final List<MovieSource> sourceRegistry = <MovieSource>[
  const NguoncSource(AppConfig.nguoncUrl),
  const PhimapiSource(AppConfig.phimapiUrl, AppConfig.phimapiImageUrl),
];

/// Tên hiển thị của nguồn theo id — dùng cho badge trên card.
/// Trả về id nếu không khớp nguồn nào (phòng khi id lạ).
String sourceLabel(String id) {
  for (final s in sourceRegistry) {
    if (s.id == id) return s.label;
  }
  return id;
}

/// Các nguồn đang được bật trong Settings.
final activeSourcesProvider = Provider<List<MovieSource>>((ref) {
  final enabled = ref.watch(settingsProvider).enabledSources;
  return sourceRegistry.where((s) => enabled.contains(s.id)).toList();
});

final movieRepositoryProvider = Provider<MovieRepository>(
  (ref) => MovieRepository(ref.watch(activeSourcesProvider)),
);

class MovieRepository {
  const MovieRepository(this.sources);

  final List<MovieSource> sources;

  /// Phim mới cập nhật từ tất cả nguồn đang bật.
  ///
  /// Một nguồn chết không làm hỏng cả trang chủ — chỉ mất phần của nguồn đó.
  Future<List<MovieLite>> home() async {
    final results = await Future.wait(
      sources.map((s) => _guard(() => s.fetchHome())),
    );
    return results.expand((r) => r).toList();
  }

  /// Tìm kiếm trên mọi nguồn đang bật. Kết quả giữ tag [MovieLite.source]
  /// để UI gom theo từng mục.
  Future<List<MovieLite>> search(String query) async {
    if (query.trim().isEmpty) return const [];
    final results = await Future.wait(
      sources.map((s) => _guard(() => s.search(query.trim()))),
    );
    return results.expand((r) => r).toList();
  }

  /// Chi tiết phim. Ném lỗi để UI báo cho người dùng (khác với home/search).
  Future<MovieDetail?> detail(String slug, String sourceId) {
    if (sources.isEmpty) throw const ApiException('Chưa bật nguồn phim nào');
    final source = sources.firstWhere(
      (s) => s.id == sourceId,
      orElse: () => sources.first,
    );
    return source.fetchDetail(slug);
  }

  Future<List<MovieLite>> _guard(Future<List<MovieLite>> Function() run) async {
    try {
      return await run();
    } catch (e) {
      // Nguồn riêng bị lỗi thì bỏ qua phần của nguồn đó, không sập cả màn hình.
      debugPrint('Nguồn lỗi: $e');
      return const [];
    }
  }
}
