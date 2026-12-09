import 'dart:async';

import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../../sources/models/movie.dart';
import '../history/watch_history.dart';
import '../history/watch_stats.dart';
import '../movie/movie_detail_page.dart';
import '../shared/error_view.dart';
import '../shared/skeleton.dart';
import 'screen_awake.dart';

/// Màn hình xem phim — route `/movie/:slug/watch?source=&ep=`.
///
/// Nguồn phát lấy từ [MovieDetail.servers] đã normalize:
/// - có `linkM3u8` → phát trực tiếp bằng [video_player] (ExoPlayer, HLS chạy tốt);
/// - chỉ có `linkEmbed` → mở trang embed trong WebView (nguonc không trả m3u8).
///
/// Tập đang phát giữ trong state ([_PlayerPageState._episodeSlug]) chứ không
/// navigate lại route — đổi tập bằng cách `setState` → `_Player` được tạo lại
/// (ValueKey theo slug). Nhờ vậy stack điều hướng (chi tiết → player) giữ nguyên,
/// nút back vẫn về trang chi tiết.
///
/// Màn hình mặc định giữ portrait (video căn giữa 16:9); nút fullscreen của
/// chewie tự xoay máy sang landscape rồi trả về khi thoát.
class PlayerPage extends ConsumerStatefulWidget {
  const PlayerPage({
    super.key,
    required this.slug,
    required this.source,
    this.episodeSlug = '',
  });

  final String slug;
  final String source;
  final String episodeSlug;

  @override
  ConsumerState<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends ConsumerState<PlayerPage> {
  /// Tập đang phát — đổi được từ danh sách chọn tập hoặc tự phát tập kế tiếp.
  late String _episodeSlug = widget.episodeSlug;

  String get _detailKey => '${widget.slug}|${widget.source}';

  @override
  void initState() {
    super.initState();
    // Đang xem phim thì đừng để màn hình tự tắt.
    setKeepScreenOn(true);
  }

  @override
  void dispose() {
    setKeepScreenOn(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Vào xem tập → ghi lịch sử.
    // - postFrame: detailProvider thường đã resolve từ màn chi tiết (cùng
    //   key) nên listen không có transition để bắt → ghi ngay từ giá trị hiện tại.
    // - listen: bắt transition loading→data khi vào player trước khi detail kịp load.
    void record(MovieDetail? movie) {
      if (movie == null) return;
      final episode =
          movie.findEpisode(_episodeSlug) ?? movie.firstPlayableEpisode;
      if (episode == null || !episode.isPlayable) return;
      final entry = WatchEntry(
        slug: movie.slug,
        source: movie.source,
        episodeSlug: episode.slug,
        episodeName: episode.name,
        movieName: movie.name,
        originName: movie.originName,
        coverUrl: movie.coverUrl,
        quality: movie.quality,
        watchedAt: DateTime.now().millisecondsSinceEpoch,
      );
      // Ghi sau frame hiện tại — không sửa state của provider khác giữa build.
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => ref.read(watchHistoryProvider.notifier).record(entry),
      );
    }

    final detail = ref.watch(detailProvider(_detailKey));
    record(detail.value);
    ref.listen(detailProvider(_detailKey), (_, next) => record(next.value));

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: switch (detail) {
          AsyncData(:final value) => _body(value),
          AsyncError(:final error) => ErrorView(
            error: error,
            dark: true,
            onRetry: () => ref.invalidate(detailProvider(_detailKey)),
          ),
          _ => const SkeletonDetail(),
        },
      ),
    );
  }

  Widget _body(MovieDetail? movie) {
    if (movie == null) return const _Message('Không tìm thấy phim');
    final episode =
        movie.findEpisode(_episodeSlug) ?? movie.firstPlayableEpisode;
    if (episode == null) return const _Message('Phim này chưa có tập nào');
    if (!episode.isPlayable) {
      return const _Message('Tập này không có nguồn phát');
    }

    return Column(
      children: [
        // ValueKey theo slug — đổi tập là dispose controller cũ, tạo controller
        // mới, không phải dọn tay.
        Expanded(
          child: Stack(
            children: [
              Positioned.fill(
                child: _Player(
                  key: ValueKey('${movie.slug}/${episode.slug}'),
                  m3u8Url: episode.linkM3u8,
                  embedUrl: episode.linkEmbed,
                  onCompleted: () => _playNext(movie),
                ),
              ),
              // Màn này không có AppBar → trước đây chỉ thoát được bằng back
              // hệ thống, trên nền đen không có một affordance nào.
              const Positioned(top: 4, left: 4, child: _BackButton()),
            ],
          ),
        ),
        _EpisodeBar(
          movie: movie,
          current: episode,
          onPick: () => _pickEpisode(movie),
        ),
      ],
    );
  }

  /// Tập phát được kế tiếp — lọc bỏ tập không có nguồn phát trước khi tìm.
  EpisodeItem? _nextEpisode(MovieDetail movie) {
    final playable = movie.allEpisodes
        .where((e) => e.isPlayable)
        .toList(growable: false);
    final i = playable.indexWhere((e) => e.slug == _episodeSlug);
    if (i < 0 || i + 1 >= playable.length) return null;
    return playable[i + 1];
  }

  void _playNext(MovieDetail movie) {
    if (!mounted) return;
    final next = _nextEpisode(movie);
    if (next == null) return;
    setState(() => _episodeSlug = next.slug);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Tự chuyển sang ${next.name}')));
  }

  void _pickEpisode(MovieDetail movie) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
      builder: (ctx) => SafeArea(
        child: _EpisodeSheet(
          movie: movie,
          currentSlug: _episodeSlug,
          onSelect: (slug) {
            Navigator.of(ctx).pop();
            setState(() => _episodeSlug = slug);
          },
        ),
      ),
    );
  }
}

/// Nút thoát khỏi player — nền mờ để đọc được trên cả video sáng lẫn tối.
class _BackButton extends StatelessWidget {
  const _BackButton();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black45,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.white),
        tooltip: 'Quay lại',
        onPressed: () => Navigator.of(context).maybePop(),
      ),
    );
  }
}

/// Thanh dưới video: tên phim + tập hiện tại + nút mở danh sách tập.
class _EpisodeBar extends StatelessWidget {
  const _EpisodeBar({
    required this.movie,
    required this.current,
    required this.onPick,
  });

  final MovieDetail movie;
  final EpisodeItem current;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  movie.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  current.name,
                  style: TextStyle(color: scheme.primary, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          OutlinedButton.icon(
            onPressed: onPick,
            icon: const Icon(Icons.playlist_play, size: 20),
            label: const Text('Chọn tập'),
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet danh sách tập — gộp mọi server, tập hiện tại được selected.
class _EpisodeSheet extends StatelessWidget {
  const _EpisodeSheet({
    required this.movie,
    required this.currentSlug,
    required this.onSelect,
  });

  final MovieDetail movie;
  final String currentSlug;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Text(
            'Chọn tập — ${movie.name}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium,
          ),
        ),
        for (final server in movie.servers) ...[
          if (movie.servers.length > 1)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: Text(
                server.serverName,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.outline,
                ),
              ),
            ),
          for (final episode in server.items)
            ListTile(
              dense: true,
              title: Text(episode.name),
              enabled: episode.isPlayable,
              selected: episode.slug == currentSlug,
              trailing: episode.isPlayable
                  ? null
                  : const Text('—', style: TextStyle(color: Colors.white38)),
              onTap: episode.isPlayable ? () => onSelect(episode.slug) : null,
            ),
        ],
      ],
    );
  }
}

/// Điều khiển phát: m3u8 trước, embed WebView làm dự phòng.
///
/// Chiều ngang giao cho chewie lo (nút fullscreen tự xoay màn hình).
class _Player extends ConsumerStatefulWidget {
  const _Player({
    super.key,
    required this.m3u8Url,
    required this.embedUrl,
    this.onCompleted,
  });

  final String m3u8Url;
  final String embedUrl;

  /// Gọi một lần khi video phát hết — dùng để tự chuyển tập kế tiếp.
  /// Không phát được với bản embed (WebView không lộ trạng thái phát).
  final VoidCallback? onCompleted;

  @override
  ConsumerState<_Player> createState() => _PlayerState();
}

class _PlayerState extends ConsumerState<_Player> {
  VideoPlayerController? _video;
  ChewieController? _chewie;
  bool _useEmbed = false;
  bool _loading = true;
  bool _completed = false;
  String? _error;

  /// Đếm thời gian xem thật: chỉ cộng khi video đang chạy, không cộng lúc
  /// pause/tua. Bản embed (WebView) không lộ trạng thái phát nên không đếm.
  Timer? _tick;
  int _pending = 0;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_video?.value.isPlaying != true) return;
      _pending += 5;
      if (_pending >= 15) _flush();
    });
    _start();
  }

  /// Ghi vào thống kê; bỏ qua khi widget đã dispose (ref hết hạn).
  void _flush() {
    if (_pending == 0) return;
    try {
      ref.read(watchStatsProvider.notifier).addSeconds(_pending);
      _pending = 0;
    } catch (_) {}
  }

  Future<void> _start() async {
    // embed là lựa chọn duy nhất hoặc video không phát được → WebView.
    if (widget.m3u8Url.isEmpty) {
      return _fallbackToEmbed('Tập này chỉ có bản embed');
    }
    await _initVideo(widget.m3u8Url);
  }

  Future<void> _initVideo(String url) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final video = VideoPlayerController.networkUrl(Uri.parse(url));
    try {
      await video.initialize();
      if (!mounted) {
        video.dispose();
        return;
      }
      final chewie = ChewieController(
        videoPlayerController: video,
        autoPlay: true,
        allowFullScreen: true,
        allowPlaybackSpeedChanging: true,
        showControls: true,
        // Lỗi codec/HLS từ m3u8 → thử embed trước khi báo lỗi, giống bản RN.
        errorBuilder: widget.embedUrl.isNotEmpty
            ? (context, message) => _EmbedFallback(widget.embedUrl, message)
            : null,
      );
      // Sai codec không ném exception — ExoPlayer chỉ set hasError sau khi
      // initialize() xong, nên phải nghe listener mới fallback được sang embed.
      video.addListener(_onVideoChanged);
      setState(() {
        _video = video;
        _chewie = chewie;
        _loading = false;
      });
    } catch (e) {
      video.dispose();
      if (!mounted) return;
      if (widget.embedUrl.isNotEmpty) {
        _fallbackToEmbed('Không phát được m3u8 ($e) — thử bản embed');
      } else {
        setState(() {
          _loading = false;
          _error = 'Không phát được tập này: $e';
        });
      }
    }
  }

  void _onVideoChanged() {
    final video = _video;
    if (video == null) return;
    final value = video.value;

    // Phát hết tập → báo để chuyển tập kế tiếp (chỉ 1 lần).
    if (!_completed &&
        value.duration > Duration.zero &&
        value.position >= value.duration) {
      _completed = true;
      widget.onCompleted?.call();
      return;
    }

    if (!value.hasError) return;
    final reason = 'm3u8 lỗi: ${value.errorDescription} — thử bản embed';
    if (widget.embedUrl.isEmpty) {
      setState(() => _error = 'Lỗi phát phim: ${value.errorDescription}');
      return;
    }
    // Không dispose ngay trong callback của chính controller đó — đẩy sang
    // microtask để rời hẳn vòng notifyListeners.
    video.removeListener(_onVideoChanged);
    final chewie = _chewie;
    _chewie = null;
    _video = null;
    Future.microtask(() {
      chewie?.dispose();
      video.dispose();
    });
    _fallbackToEmbed(reason);
  }

  void _fallbackToEmbed(String reason) {
    debugPrint(reason);
    setState(() {
      _useEmbed = true;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    _flush();
    _video?.removeListener(_onVideoChanged);
    _chewie?.dispose();
    _video?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Skeleton(child: SkeletonBox(radius: 0));
    if (_error != null) return _Message(_error!);
    if (_useEmbed) return _EmbedPlayer(widget.embedUrl);

    return Center(
      child: AspectRatio(
        aspectRatio: _video!.value.aspectRatio == 0
            ? 16 / 9
            : _video!.value.aspectRatio,
        child: Chewie(controller: _chewie!),
      ),
    );
  }
}

/// UA Chrome trên Android — cố ý bỏ chữ "wv" (WebView) vốn bị
/// Cloudflare WAF của streamc.xyz chặn 403.
const String _mobileUserAgent =
    'Mozilla/5.0 (Linux; Android 13; 2201117TG) AppleWebKit/537.36 '
    '(KHTML, like Gecko) Chrome/125.0.0.0 Mobile Safari/537.36';

/// Origin mà embed streamc.xyz chấp nhận — thiếu là 403.
const String _embedReferer = 'https://ophim17.cc/';

/// WebView mở trang embed — dùng làm dự phòng khi m3u8 chết hoặc không có.
class _EmbedPlayer extends StatefulWidget {
  const _EmbedPlayer(this.url);

  final String url;

  @override
  State<_EmbedPlayer> createState() => _EmbedPlayerState();
}

class _EmbedPlayerState extends State<_EmbedPlayer> {
  late final WebViewController _controller;

  @override
  void initState() {
    super.initState();
    // Giống bản RN: mở trang embed rồi để nó tự phát. Không chặn navigation —
    // video hay nằm ở CDN khác host embed, chặn là hỏng playback.
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black);

    // Cloudflare WAF của streamc.xyz (host embed Nguonc) trả 403 nếu UA chứa
    // "wv" — chữ ký nhận diện WebView. Bỏ "wv" là qua được; Referer do WebView
    // tự gửi khi load URL nên không cần set tay.
    final platform = _controller.platform;
    if (platform is AndroidWebViewController) {
      platform.setUserAgent(_mobileUserAgent);
      platform.setMediaPlaybackRequiresUserGesture(false);
    }
    // Request đầu tiên không có trang nguồn nên WebView không gửi Referer —
    // streamc.xyz trả 403 nếu thiếu. Ép gửi tay.
    _controller.loadRequest(
      Uri.parse(widget.url),
      headers: const {'Referer': _embedReferer},
    );
  }

  @override
  Widget build(BuildContext context) => WebViewWidget(controller: _controller);
}

/// Lỗi m3u8 nhưng còn embed → hiển thị embed kèm lý do.
class _EmbedFallback extends StatelessWidget {
  const _EmbedFallback(this.url, this.reason);

  final String url;
  final String reason;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text(
            'Chuyển sang bản embed — $reason',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
            textAlign: TextAlign.center,
          ),
        ),
        Expanded(child: _EmbedPlayer(url)),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(
        text,
        style: const TextStyle(color: Colors.white),
        textAlign: TextAlign.center,
      ),
    ),
  );
}
