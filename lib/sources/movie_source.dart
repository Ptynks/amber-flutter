import 'api_client.dart';
import 'models/movie.dart';

/// Một nguồn phim.
///
/// Thêm nguồn mới = viết 1 file implements cái này + 1 dòng trong
/// `sourceRegistry`. Không sửa UI, không sửa repository.
abstract class MovieSource {
  /// Mã cố định, dùng làm key lưu setting. Không đổi sau khi release.
  String get id;

  /// Tên hiển thị trong Settings.
  String get label;

  /// Phim mới cập nhật cho trang chủ.
  Future<List<MovieLite>> fetchHome();

  /// Tìm kiếm theo từ khóa.
  Future<List<MovieLite>> search(String query);

  /// Chi tiết phim. Trả `null` nếu nguồn không có phim này.
  Future<MovieDetail?> fetchDetail(String slug);
}

class CategorySplit {
  const CategorySplit(this.categories, this.countries);

  final List<CategoryEntry> categories;
  final List<CategoryEntry> countries;
}

/// Tách `category` của response phim (map group → list) thành 2 danh sách.
///
/// Dùng chung cho mọi nguồn vì Nguonc và Phimapi đều theo format này.
CategorySplit extractCategories(dynamic rawCategory) {
  final categories = <CategoryEntry>[];
  final countries = <CategoryEntry>[];

  final groups = rawCategory is Map ? rawCategory.values : const [];
  for (final group in groups) {
    if (group is! Map) continue;
    final groupName = group['group'] is Map
        ? (group['group']['name']?.toString() ?? '')
        : '';

    final items = group['list'] is List ? group['list'] as List : const [];
    for (final item in items) {
      if (item is! Map) continue;
      final name = item['name']?.toString() ?? '';
      final entry = CategoryEntry(
        id: item['id']?.toString() ?? '',
        name: name,
        slug: slugify(name),
      );
      if (groupName == 'Quốc gia') {
        countries.add(entry);
      } else if (groupName == 'Thể loại') {
        categories.add(entry);
      }
    }
  }

  return CategorySplit(categories, countries);
}

/// "Phim Hành Động" → "phim-hanh-dong".
///
/// Dart không có hàm normalize Unicode trong core, nên tự bỏ dấu bằng bảng tra.
String slugify(String input) {
  final buffer = StringBuffer();
  for (final char in input.toLowerCase().split('')) {
    buffer.write(_ascii[char] ?? char);
  }
  return buffer
      .toString()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-|-$'), '');
}

const Map<String, String> _ascii = {
  'à': 'a',
  'á': 'a',
  'ả': 'a',
  'ã': 'a',
  'ạ': 'a',
  'ă': 'a',
  'ằ': 'a',
  'ắ': 'a',
  'ẳ': 'a',
  'ẵ': 'a',
  'ặ': 'a',
  'â': 'a',
  'ầ': 'a',
  'ấ': 'a',
  'ẩ': 'a',
  'ẫ': 'a',
  'ậ': 'a',
  'è': 'e',
  'é': 'e',
  'ẻ': 'e',
  'ẽ': 'e',
  'ẹ': 'e',
  'ê': 'e',
  'ề': 'e',
  'ế': 'e',
  'ể': 'e',
  'ễ': 'e',
  'ệ': 'e',
  'ì': 'i',
  'í': 'i',
  'ỉ': 'i',
  'ĩ': 'i',
  'ị': 'i',
  'ò': 'o',
  'ó': 'o',
  'ỏ': 'o',
  'õ': 'o',
  'ọ': 'o',
  'ô': 'o',
  'ồ': 'o',
  'ố': 'o',
  'ổ': 'o',
  'ỗ': 'o',
  'ộ': 'o',
  'ơ': 'o',
  'ờ': 'o',
  'ớ': 'o',
  'ở': 'o',
  'ỡ': 'o',
  'ợ': 'o',
  'ù': 'u',
  'ú': 'u',
  'ủ': 'u',
  'ũ': 'u',
  'ụ': 'u',
  'ư': 'u',
  'ừ': 'u',
  'ứ': 'u',
  'ử': 'u',
  'ữ': 'u',
  'ự': 'u',
  'ỳ': 'y',
  'ý': 'y',
  'ỷ': 'y',
  'ỹ': 'y',
  'ỵ': 'y',
  'đ': 'd',
};

/// Chuyển danh sách giá trị từ JSON thành `List<String>`, bỏ phần tử rỗng.
List<String> toStringList(dynamic value) {
  return asList(
    value,
  ).map((e) => e?.toString() ?? '').where((e) => e.trim().isNotEmpty).toList();
}

/// Bỏ thẻ HTML trong mô tả phim (`<p>...</p>`, `<br>`, `&nbsp;`...).
///
/// API cả 2 nguồn đều trả HTML thô — nếu không strip, UI hiện chữ `<p>`.
String stripHtml(String html) {
  return html
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'</p>\s*<p[^>]*>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<[^>]+>'), '')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}
