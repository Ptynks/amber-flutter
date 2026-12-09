import 'package:amber/sources/models/movie.dart';
import 'package:amber/sources/movie_source.dart';
import 'package:amber/sources/nguonc_source.dart';
import 'package:amber/sources/phimapi_source.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('slugify bỏ dấu tiếng Việt và chuẩn hóa khoảng trắng', () {
    expect(slugify('Phim Hành Động'), 'phim-hanh-dong');
    expect(slugify('Đến  Trường!!'), 'den-truong');
    expect(slugify('Phim bộ'), 'phim-bo');
  });

  test('cả 2 nguồn normalize về cùng một shape MovieLite', () {
    final nguonc = NguoncSource.normalize({
      'id': 'abc',
      'name': 'Mahou No Shimai',
      'original_name': 'Magical Sisters',
      'slug': 'mahou-no-shimai',
      'thumb_url': 'https://x/t.webp',
      'poster_url': 'https://x/p.webp',
      'quality': 'HD',
      'current_episode': 'Tập 14',
    });

    final phimapi = const PhimapiSource('https://phimapi.com', 'https://phimimg.com/')
        .normalize({
      '_id': 'f2ca',
      'name': 'Tuý Mộng',
      'origin_name': 'Dream',
      'slug': 'tuy-mong',
      'thumb_url': 'uploads/movies/tuy-mong-thumb.webp',
      'poster_url': 'https://phimimg.com/uploads/movies/tuy-mong-poster.webp',
      'quality': 'HD',
      'episode_current': 'Tập 1',
    });

    expect(nguonc.source, 'nguonc');
    expect(phimapi.source, 'phimapi');
    expect(nguonc.coverUrl, isNotEmpty);
    // Ảnh tương đối của phimapi phải được nối thành URL đầy đủ.
    expect(phimapi.thumbUrl, 'https://phimimg.com/uploads/movies/tuy-mong-thumb.webp');
    expect(phimapi.coverUrl, startsWith('https://'));
  });

  test('normalizeDetail tách thể loại, quốc gia, diễn viên và tập phim', () {
    final detail = NguoncSource.normalizeDetail({
      'movie': {
        'id': '1',
        'name': 'X',
        'original_name': 'X-en',
        'slug': 'x',
        'year': '2026',
        'description': 'Mô tả phim',
        'total_episodes': 14,
        'current_episode': 'Tập 14',
        'time': '23 phút/tập',
        'quality': 'HD',
        'casts': 'Ngô Thanh Vân, Trấn Thành',
        'director': 'Đạo Diễn Một, Đạo Diễn Hai',
        'thumb_url': 'https://x/t.webp',
        'poster_url': 'https://x/p.webp',
        'category': {
          'g1': {
            'group': {'id': 1, 'name': 'Thể loại'},
            'list': [
              {'id': 11, 'name': 'Hành Động'},
            ],
          },
          'g2': {
            'group': {'id': 2, 'name': 'Quốc gia'},
            'list': [
              {'id': 22, 'name': 'Hàn Quốc'},
            ],
          },
        },
        'episodes': [
          {
            'server_name': 'Vietsub #1',
            'items': [
              {'name': 'Tập 1', 'slug': 'tap-1', 'embed': 'https://e/1'},
            ],
          },
        ],
      },
    });

    expect(detail.categories.single.name, 'Hành Động');
    expect(detail.categories.single.slug, 'hanh-dong');
    expect(detail.countries.single.name, 'Hàn Quốc');
    expect(detail.actors, ['Ngô Thanh Vân', 'Trấn Thành']);
    expect(detail.directors, hasLength(2));
    expect(detail.episodeTotal, '14');
    expect(detail.servers.single.serverName, 'Vietsub #1');
    expect(detail.servers.single.items.single.linkEmbed, 'https://e/1');
  });

  test('normalizeDetail phimapi lấy danh sách tập từ server_data', () {
    const source = PhimapiSource('https://phimapi.com', 'https://phimimg.com/');
    final detail = source.normalizeDetail({
      'movie': {
        'slug': 'tuy-mong',
        'name': 'Tuý Mộng',
        'origin_name': 'Dream',
        'content': 'Nội dung',
        'poster_url': '/uploads/p.webp',
        'thumb_url': 'https://phimimg.com/t.webp',
        'episode_current': 'Tập 1',
      },
      'episodes': [
        {
          'server_name': 'Vietsub',
          'server_data': [
            {
              'name': 'Tập 1',
              'slug': 'tap-1',
              'link_m3u8': 'https://cdn/1.m3u8',
              'link_embed': 'https://e/1',
            },
          ],
        },
      ],
    });

    expect(detail.source, 'phimapi');
    expect(detail.posterUrl, 'https://phimimg.com/uploads/p.webp');
    expect(detail.servers.single.items.single.linkM3u8, 'https://cdn/1.m3u8');
  });

  test('parseFiltered lấy items và số trang từ response phimapi', () {
    const source = PhimapiSource('https://phimapi.com', 'https://phimimg.com/');
    final page = source.parseFiltered({
      'data': {
        'items': [
          {'_id': '1', 'name': 'Phim A', 'slug': 'phim-a', 'thumb_url': 'a.webp'},
        ],
        'params': {
          'pagination': {'currentPage': 2, 'totalPages': 7},
        },
      },
    });

    expect(page.items.single.slug, 'phim-a');
    expect(page.items.single.source, 'phimapi');
    expect(page.page, 2);
    expect(page.totalPages, 7);
    expect(page.hasMore, isTrue);

    // Response thiếu data → 1 trang rỗng thay vì ném lỗi.
    expect(source.parseFiltered({}).items, isEmpty);

    // "Tất cả" (phim mới cập nhật): items + pagination ở top-level.
    final all = source.parseFiltered({
      'items': [
        {'_id': '2', 'name': 'Phim B', 'slug': 'phim-b', 'thumb_url': 'b.webp'},
      ],
      'pagination': {'currentPage': 2, 'totalPages': 5},
    });
    expect(all.items.single.slug, 'phim-b');
    expect(all.page, 2);
    expect(all.hasMore, isTrue);
  });

  test('stripHtml bỏ thẻ HTML trong mô tả phim', () {
    expect(stripHtml('<p>Câu chuyện</p>'), 'Câu chuyện');
    expect(stripHtml('<p>A</p><p>B</p>'), 'A\nB');
    expect(stripHtml('Một dòng<br/>hai dòng'), 'Một dòng\nhai dòng');
    expect(stripHtml('Vua &amp; Hoàng hậu&nbsp;thứ'), 'Vua & Hoàng hậu thứ');
    expect(stripHtml(''), '');
  });

  test('chọn tập phát: gộp server, tìm theo slug, bỏ tập không có nguồn', () {
    final detail = MovieDetail(
      slug: 'x',
      name: 'X',
      originName: '',
      source: 'nguonc',
      servers: const [
        EpisodeServer(serverName: 'Vietsub', items: [
          // Tập 1 không có link phát → không được chọn.
          EpisodeItem(name: 'Tập 1', slug: 'tap-1'),
          EpisodeItem(name: 'Tập 2', slug: 'tap-2', linkEmbed: 'https://e/2'),
        ]),
        EpisodeServer(serverName: 'Thuyết minh', items: [
          EpisodeItem(name: 'Tập 1', slug: 'tm-1', linkM3u8: 'https://cdn/1.m3u8'),
        ]),
      ],
    );

    expect(detail.allEpisodes, hasLength(3));
    expect(detail.hasPlayableEpisode, isTrue);
    expect(detail.firstPlayableEpisode!.slug, 'tap-2');
    expect(detail.findEpisode('tm-1')!.linkM3u8, isNotEmpty);
    expect(detail.findEpisode('khong-co'), isNull);
  });
}
