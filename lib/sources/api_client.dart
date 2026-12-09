import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// GET một endpoint và parse JSON.
///
/// decode bytes bằng UTF-8 thay vì dùng `res.body` — nếu không, `package:http`
/// sẽ decode latin1 và mọi tiếng Việt trong response thành mớ ký tự lỗi.
Future<Map<String, dynamic>> fetchJson(String url) async {
  final res = await http
      .get(Uri.parse(url), headers: const {'Accept': 'application/json'})
      .timeout(const Duration(seconds: 15));

  if (res.statusCode != 200) {
    throw ApiException('HTTP ${res.statusCode} — $url');
  }

  final decoded = jsonDecode(utf8.decode(res.bodyBytes));
  if (decoded is! Map<String, dynamic>) {
    throw ApiException('Phản hồi không phải JSON object — $url');
  }
  return decoded;
}

/// Đọc một list từ JSON, trả rỗng thay vì ném lỗi khi key vắng mặt.
List<dynamic> asList(dynamic value) => value is List ? value : const [];

/// Ép mọi kiểu giá trị về String (API trả `null`, `int`, `String` tùy chỗ).
String asString(dynamic value) => value == null ? '' : value.toString();
