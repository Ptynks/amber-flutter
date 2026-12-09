# Amber — Flutter

App xem phim tiếng Việt, viết lại từ bản Expo/React Native sang Flutter. Movie-only:
không auth, không Supabase, không manga, không tải HLS — nhưng có lịch sử xem,
yêu thích và lịch sử tìm kiếm lưu local bằng `SharedPreferences`.

> **Nguồn dữ liệu:** Amber dùng các API cộng đồng **không chính thức** (Nguonc,
> Phimapi). Đây là project cá nhân, phi thương mại, không liên kết với và không
> được xác nhận bởi chủ các dịch vụ này. Nếu chủ dịch vụ yêu cầu gỡ, repo sẽ
> được gỡ.

## Điểm đáng chú ý

- **Hai nguồn, một model:** interface `MovieSource`, hai implementation, repository
  đăng ký nguồn. Normalizer gom response lệch format (kể cả hai dạng pagination
  khác nhau) thành một kiểu thống nhất. Thêm nguồn mới chỉ cần implements + đăng
  ký — không sửa UI.
- **Player có fallback:** phimapi trả m3u8 → `video_player` + `chewie` (seek, tua
  10s, đổi tốc độ, fullscreen, tự sang tập kế); Nguonc chỉ có embed →
  `webview_flutter` gửi kèm `Referer` để vượt anti-bot; m3u8 lỗi thì tự fallback
  sang embed.
- **Không cần backend:** lịch sử xem (cap 50), yêu thích, search history (cap 10)
  đều lưu bằng `SharedPreferences`, dedupe theo `slug + source`, JSON hỏng trả
  rỗng thay vì crash.
- **Hot update:** Shorebird OTA — sửa Dart không phải build và gửi lại APK (đã đẩy
  4 patch trên bản dev).
- **UI có chủ đích:** 12 preset màu từ một seed `ColorScheme.fromSeed`, skeleton
  khớp khung card thật, nav pill kính, `Semantics` cho hero/nav, empty-state đều
  có nút hành động.

## Chạy

```bash
flutter pub get
flutter run                       # cần thiết bị hoặc emulator
flutter test                      # 32 test
flutter analyze                   # 0 issue
dart run tool/smoke.dart           # kiểm tra 2 nguồn phim còn "sống"
```

Override base URL khi build mà không sửa code:

```bash
flutter run \
  --dart-define=NGUONC_URL=https://... \
  --dart-define=PHIMAPI_URL=https://... \
  --dart-define=PHIMAPI_IMAGE_URL=https://...
```

Build release có OTA (cần Shorebird CLI):

```bash
tool/release.sh <build-number>
```

## Cấu trúc

```
lib/
├── main.dart                 # ProviderScope + nạp SharedPreferences
├── app.dart                  # MaterialApp.router + theme từ Settings
├── core/
│   ├── config/               # app_config.dart (base URL), app_info.dart
│   └── theme/                # AppTheme + 12 preset màu
├── router/app_router.dart    # go_router: shell 4 tab + route phim/player
├── sources/                  # toàn bộ data layer
│   ├── movie_source.dart     # interface MovieSource + helper normalize
│   ├── movie_repository.dart # sourceRegistry + gộp kết quả nhiều nguồn
│   ├── nguonc_source.dart / phimapi_source.dart
│   ├── api_client.dart
│   └── models/movie.dart
└── features/                 # home, browse (search + filter), movie, player,
                              # history, favorites, profile, settings, shared
```

## Thêm nguồn phim mới

1. Tạo `lib/sources/<ten>_source.dart` implements `MovieSource`
   (`fetchHome`, `search`, `fetchDetail` — tự normalize JSON của nguồn đó).
2. Đăng ký một dòng vào `sourceRegistry` trong `movie_repository.dart`.
3. Chạy `dart run tool/smoke.dart` để kiểm tra nguồn mới còn sống.

Không sửa UI, không sửa repository. Bật/tắt nguồn ở **Cài đặt → Nguồn phim**;
Trang chủ và tìm kiếm tự gộp kết quả các nguồn đang bật.

## Trạng thái

- **P0 ✅** — theme, go_router, `MovieSource`, trang chủ, tìm kiếm gộp 2 nguồn,
  chi tiết phim, Settings.
- **P1 ✅** — tab Phim: lọc thể loại / quốc gia / năm (chỉ phimapi có endpoint
  lọc), bottom sheet có search bỏ dấu, infinite scroll.
- **P2 ✅** — player: m3u8 (chewie) + embed WebView, fullscreen, speed, chọn tập
  và tự phát tập kế (riêng bản m3u8), fallback m3u8 → embed.
- **P3 ✅** — lịch sử xem local + "Tiếp tục xem", yêu thích, search history,
  xóa từng mục / xóa tất cả có xác nhận.
- **Chưa có:** PiP, gesture độ sáng/tua, auto-next bản embed, build iOS (cần
  macOS/CI + Apple Developer).

## Gốc

Viết lại từ bản Amber Expo/React Native (đã archive locally). Cùng hệ thống thiết
kế với portfolio: Greek Noir / Ryoku Linux.

## License

[MIT](LICENSE) — áp dụng cho code trong repo. Nội dung phim và dữ liệu từ các API
cộng đồng không thuộc phạm vi license này.
