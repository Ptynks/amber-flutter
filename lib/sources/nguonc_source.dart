import 'api_client.dart';
import 'models/movie.dart';
import 'movie_source.dart';

/// Nguồn phim từ phim.nguonc.com.
class NguoncSource implements MovieSource {
  const NguoncSource(this.baseUrl);

  final String baseUrl;

  @override
  String get id => 'nguonc';

  @override
  String get label => 'Nguonc';

  @override
  String toString() => 'NguoncSource($baseUrl)';

  @override
  Future<List<MovieLite>> fetchHome() async {
    final json = await fetchJson('$baseUrl/films/phim-moi-cap-nhat');
    return asList(json['items']).map(normalize).toList();
  }

  @override
  Future<List<MovieLite>> search(String query) async {
    final json = await fetchJson(
      '$baseUrl/films/search?keyword=${Uri.encodeQueryComponent(query)}',
    );
    return asList(json['items']).map(normalize).toList();
  }

  @override
  Future<MovieDetail?> fetchDetail(String slug) async {
    final json = await fetchJson('$baseUrl/film/$slug');
    if (json['movie'] is! Map) return null;
    return normalizeDetail(json);
  }

  /// "Ngô Thanh Vân, Trấn Thành" → ['Ngô Thanh Vân', 'Trấn Thành'].
  static List<String> splitNames(dynamic value) {
    if (value == null) return const [];
    return value
        .toString()
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  /// Map 1 item listing → [MovieLite]. Public để test với fixture JSON.
  static MovieLite normalize(dynamic raw) {
    final m = raw as Map<String, dynamic>;
    return MovieLite(
      id: asString(m['id']),
      name: asString(m['name']),
      slug: asString(m['slug']),
      originName: asString(m['original_name']),
      thumbUrl: asString(m['thumb_url']),
      posterUrl: asString(m['poster_url']),
      quality: asString(m['quality']),
      episodeCurrent: asString(m['current_episode']),
      source: 'nguonc',
    );
  }

  static MovieDetail normalizeDetail(Map<String, dynamic> raw) {
    final m = raw['movie'] as Map<String, dynamic>;
    final split = extractCategories(m['category']);

    final servers = asList(m['episodes']).map<EpisodeServer>((server) {
      final s = server as Map<String, dynamic>;
      return EpisodeServer(
        serverName: asString(s['server_name']),
        items: asList(s['items']).map<EpisodeItem>((item) {
          final i = item as Map<String, dynamic>;
          return EpisodeItem(
            name: asString(i['name']),
            slug: asString(i['slug']),
            linkEmbed: asString(i['embed']),
          );
        }).toList(),
      );
    }).toList();

    return MovieDetail(
      slug: asString(m['slug']),
      name: asString(m['name']),
      originName: asString(m['original_name']),
      description: stripHtml(asString(m['description'])),
      posterUrl: asString(m['poster_url']),
      thumbUrl: asString(m['thumb_url']),
      year: asString(m['year']),
      quality: asString(m['quality']),
      episodeCurrent: asString(m['current_episode']),
      episodeTotal: asString(m['total_episodes']),
      time: asString(m['time']),
      actors: splitNames(m['casts']),
      directors: splitNames(m['director']),
      categories: split.categories,
      countries: split.countries,
      servers: servers,
      source: 'nguonc',
    );
  }
}
