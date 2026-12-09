// Kiểm tra nhanh nguồn phim còn "sống" và JSON đúng như đã normalize.
//
//   dart run tool/smoke.dart
//
// Chạy được sau khi thêm nguồn mới, không cần dựng app hay có thiết bị.
// ignore_for_file: avoid_print
import 'package:amber/core/config/app_config.dart';
import 'package:amber/sources/movie_source.dart';
import 'package:amber/sources/nguonc_source.dart';
import 'package:amber/sources/phimapi_source.dart';

Future<void> main() async {
  final sources = <MovieSource>[
    const NguoncSource(AppConfig.nguoncUrl),
    const PhimapiSource(AppConfig.phimapiUrl, AppConfig.phimapiImageUrl),
  ];

  for (final source in sources) {
    print('── ${source.label} ($source)');

    final home = await source.fetchHome();
    final first = home.isEmpty ? null : home.first;
    print('  home: ${home.length} phim, ví dụ: ${first?.name}');

    final query = home.isNotEmpty ? home.first.name.split(' ').first : 'phim';
    final search = await source.search(query);
    print('  search("$query"): ${search.length} kết quả');

    if (home.isNotEmpty) {
      final detail = await source.fetchDetail(home.first.slug);
      print(
        '  detail(${home.first.slug}): ${detail?.name} — '
        '${detail?.servers.fold(0, (n, s) => n + s.items.length)} tập, '
        '${detail?.categories.length} thể loại',
      );
    }

    // Chỉ phimapi có filter (tab Phim).
    if (source is PhimapiSource) {
      final categories = await source.fetchCategories();
      final page = await source.fetchFiltered(
          categorySlug: categories.first.slug, page: 1, limit: 3);
      print(
        '  filter(${categories.first.slug}): ${categories.length} thể loại, '
        'trang 1/${page.totalPages}, ${page.items.length} phim',
      );
    }
  }
}
