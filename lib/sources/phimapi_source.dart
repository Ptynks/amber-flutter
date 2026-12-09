import 'api_client.dart';
import 'models/movie.dart';
import 'movie_source.dart';

/// Nguồn phim từ phimapi.com.
///
/// Khác Nguonc ở 2 chỗ: thumb/poster có thể là path tương đối (phải nối
/// [imageBaseUrl]), và search/detail nằm sau tiền tố `/v1/api`.
class PhimapiSource implements MovieSource {
  const PhimapiSource(this.baseUrl, this.imageBaseUrl);

  final String baseUrl;
  final String imageBaseUrl;

  @override
  String get id => 'phimapi';

  @override
  String get label => 'Phimapi';

  @override
  String toString() => 'PhimapiSource($baseUrl)';

  @override
  Future<List<MovieLite>> fetchHome() async {
    final json = await fetchJson('$baseUrl/danh-sach/phim-moi-cap-nhat');
    return asList(json['items']).map(normalize).toList();
  }

  @override
  Future<List<MovieLite>> search(String query) async {
    final json = await fetchJson(
      '$baseUrl/v1/api/tim-kiem?keyword=${Uri.encodeQueryComponent(query)}',
    );
    final data = json['data'];
    if (data is! Map) return const [];
    return asList(data['items']).map(normalize).toList();
  }

  @override
  Future<MovieDetail?> fetchDetail(String slug) async {
    final json = await fetchJson('$baseUrl/phim/$slug');
    if (json['movie'] is! Map) return null;
    return normalizeDetail(json);
  }

  /// Danh sách thể loại — riêng phimapi, dùng cho tab Phim.
  Future<List<CategoryEntry>> fetchCategories() =>
      _fetchFilterEntries('$baseUrl/the-loai');

  /// Danh sách quốc gia — riêng phimapi.
  Future<List<CategoryEntry>> fetchCountries() =>
      _fetchFilterEntries('$baseUrl/quoc-gia');

  /// Lọc phim theo thể loại hoặc quốc gia. Không chọn gì (Tất cả) → danh sách
  /// phim mới cập nhật, cùng shape phân trang. Endpoint lọc chỉ phimapi có.
  Future<FilteredPage> fetchFiltered({
    String? categorySlug,
    String? countrySlug,
    String? year,
    int page = 1,
    int limit = 24,
  }) async {
    if (categorySlug == null && countrySlug == null) {
      return parseFiltered(
        await fetchJson(
          '$baseUrl/danh-sach/phim-moi-cap-nhat?page=$page&limit=$limit',
        ),
      );
    }
    final type = categorySlug != null ? 'the-loai' : 'quoc-gia';
    final slug = categorySlug ?? countrySlug ?? '';
    final yearParam = year == null ? '' : '&year=$year';
    final json = await fetchJson(
      '$baseUrl/v1/api/$type/$slug'
      '?page=$page&limit=$limit&sort_field=modified.time&sort_type=desc$yearParam',
    );
    return parseFiltered(json);
  }

  /// Parse response của `fetchFiltered` — tách items và tổng số trang.
  /// Phân trang nằm ở `data.params.pagination` (endpoint lọc) hoặc top-level
  /// `pagination` (danh sách phim mới cập nhật).
  FilteredPage parseFiltered(Map<String, dynamic> json) {
    final data = json['data'];
    final body = data is Map ? data : json;
    final params = body['params'];
    final pagination = params is Map
        ? params['pagination']
        : json['pagination'];
    final items = asList(body['items']);
    final totalPages = pagination is Map
        ? (pagination['totalPages'] as num? ?? 1).toInt()
        : 1;
    final currentPage = pagination is Map
        ? (pagination['currentPage'] as num? ?? 1).toInt()
        : 1;
    return FilteredPage(
      items: items.map(normalize).toList(),
      page: currentPage,
      totalPages: totalPages < 1 ? 1 : totalPages,
    );
  }

  Future<List<CategoryEntry>> _fetchFilterEntries(String url) async {
    final json = await fetchJson(url);
    final data = json['data'];
    if (data is! Map) return const [];
    return asList(data['items']).map((raw) {
      final m = raw as Map<String, dynamic>;
      return CategoryEntry(
        id: asString(m['_id']),
        name: asString(m['name']),
        slug: asString(m['slug']),
      );
    }).toList();
  }

  String absoluteUrl(String url) {
    if (url.isEmpty || url.startsWith('http')) return url;
    return '$imageBaseUrl${url.replaceFirst(RegExp(r'^/'), '')}';
  }

  MovieLite normalize(dynamic raw) {
    final m = raw as Map<String, dynamic>;
    return MovieLite(
      id: asString(m['_id']),
      name: asString(m['name']),
      slug: asString(m['slug']),
      originName: asString(m['origin_name']),
      thumbUrl: absoluteUrl(asString(m['thumb_url'])),
      posterUrl: absoluteUrl(asString(m['poster_url'])),
      quality: asString(m['quality']),
      episodeCurrent: asString(m['episode_current']),
      source: 'phimapi',
    );
  }

  MovieDetail normalizeDetail(Map<String, dynamic> raw) {
    final m = raw['movie'] as Map<String, dynamic>;
    final split = extractCategories(m['category']);

    final servers = asList(raw['episodes']).map<EpisodeServer>((server) {
      final s = server as Map<String, dynamic>;
      return EpisodeServer(
        serverName: asString(s['server_name']),
        items: asList(s['server_data']).map<EpisodeItem>((item) {
          final i = item as Map<String, dynamic>;
          return EpisodeItem(
            name: asString(i['name']),
            slug: asString(i['slug']),
            linkEmbed: asString(i['link_embed']),
            linkM3u8: asString(i['link_m3u8']),
          );
        }).toList(),
      );
    }).toList();

    return MovieDetail(
      slug: asString(m['slug']),
      name: asString(m['name']),
      originName: asString(m['origin_name']),
      description: stripHtml(asString(m['content'])),
      posterUrl: absoluteUrl(asString(m['poster_url'])),
      thumbUrl: absoluteUrl(asString(m['thumb_url'])),
      year: asString(m['year']),
      quality: asString(m['quality']),
      episodeCurrent: asString(m['episode_current']),
      episodeTotal: asString(m['episode_total']),
      time: asString(m['time']),
      actors: toStringList(m['actor']),
      directors: toStringList(m['director']),
      categories: split.categories,
      countries: split.countries,
      servers: servers,
      source: 'phimapi',
    );
  }
}

/// Kết quả 1 trang khi lọc phim (chỉ phimapi phân trang).
class FilteredPage {
  const FilteredPage({
    required this.items,
    required this.page,
    required this.totalPages,
  });

  final List<MovieLite> items;
  final int page;
  final int totalPages;

  bool get hasMore => page < totalPages;
}
