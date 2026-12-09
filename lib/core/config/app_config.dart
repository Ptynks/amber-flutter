/// Base URL của các nguồn phim.
///
/// Override khi build mà không phải sửa code:
///   flutter run --dart-define=NGUONC_URL=https://... --dart-define=PHIMAPI_URL=https://...
class AppConfig {
  static const String nguoncUrl = String.fromEnvironment(
    'NGUONC_URL',
    defaultValue: 'https://phim.nguonc.com/api',
  );
  static const String phimapiUrl = String.fromEnvironment(
    'PHIMAPI_URL',
    defaultValue: 'https://phimapi.com',
  );
  static const String phimapiImageUrl = String.fromEnvironment(
    'PHIMAPI_IMAGE_URL',
    defaultValue: 'https://phimimg.com/',
  );

  /// Nguồn mặc định khi chưa có setting nào được lưu.
  static const Set<String> defaultSources = {'nguonc', 'phimapi'};
}
