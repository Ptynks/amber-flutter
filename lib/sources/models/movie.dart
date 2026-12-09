/// Model dữ liệu phim — unify từ nhiều nguồn API khác nhau.
library;

/// Thông tin phim rút gọn (dùng cho listing, search, trang chủ).
class MovieLite {
  const MovieLite({
    required this.id,
    required this.name,
    required this.slug,
    required this.source,
    this.originName = '',
    this.thumbUrl = '',
    this.posterUrl = '',
    this.quality = '',
    this.episodeCurrent = '',
  });

  final String id;
  final String name;
  final String slug;

  /// Mã nguồn sinh ra bản ghi này ('nguonc' | 'phimapi') — cần khi mở detail,
  /// vì mỗi nguồn có endpoint chi tiết khác nhau.
  final String source;

  final String originName;
  final String thumbUrl;
  final String posterUrl;
  final String quality;
  final String episodeCurrent;

  String get coverUrl => posterUrl.isNotEmpty ? posterUrl : thumbUrl;
}

class CategoryEntry {
  const CategoryEntry({
    required this.id,
    required this.name,
    required this.slug,
  });

  final String id;
  final String name;
  final String slug;
}

class EpisodeItem {
  const EpisodeItem({
    required this.name,
    required this.slug,
    this.linkEmbed = '',
    this.linkM3u8 = '',
  });

  final String name;
  final String slug;
  final String linkEmbed;
  final String linkM3u8;

  /// Có nguồn phát để xem được: m3u8 (phimapi) hoặc embed (nguonc chỉ có cái này).
  bool get isPlayable => linkM3u8.isNotEmpty || linkEmbed.isNotEmpty;
}

class EpisodeServer {
  const EpisodeServer({required this.serverName, required this.items});

  final String serverName;
  final List<EpisodeItem> items;
}

/// Chi tiết phim sau khi đã normalize.
class MovieDetail {
  const MovieDetail({
    required this.slug,
    required this.name,
    required this.originName,
    required this.source,
    this.description = '',
    this.posterUrl = '',
    this.thumbUrl = '',
    this.year = '',
    this.quality = '',
    this.episodeCurrent = '',
    this.episodeTotal = '',
    this.time = '',
    this.actors = const [],
    this.directors = const [],
    this.categories = const [],
    this.countries = const [],
    this.servers = const [],
  });

  final String slug;
  final String name;
  final String originName;
  final String source;
  final String description;
  final String posterUrl;
  final String thumbUrl;
  final String year;
  final String quality;
  final String episodeCurrent;
  final String episodeTotal;
  final String time;
  final List<String> actors;
  final List<String> directors;
  final List<CategoryEntry> categories;
  final List<CategoryEntry> countries;
  final List<EpisodeServer> servers;

  String get coverUrl => posterUrl.isNotEmpty ? posterUrl : thumbUrl;

  /// Mọi tập gộp từ tất cả server.
  List<EpisodeItem> get allEpisodes => [
    for (final server in servers) ...server.items,
  ];

  EpisodeItem? findEpisode(String slug) {
    for (final episode in allEpisodes) {
      if (episode.slug == slug) return episode;
    }
    return null;
  }

  /// Tập đầu tiên phát được — dùng cho nút "Xem phim" khi chưa chọn tập.
  EpisodeItem? get firstPlayableEpisode {
    for (final episode in allEpisodes) {
      if (episode.isPlayable) return episode;
    }
    return null;
  }

  bool get hasPlayableEpisode => firstPlayableEpisode != null;
}
