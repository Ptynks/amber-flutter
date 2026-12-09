<div align="center">

# Amber

**Ứng dụng xem phim trên Android xây dựng bằng Flutter — giao diện Material 3, hỗ trợ đa nguồn, lưu trữ cục bộ và cập nhật OTA.**

🇻🇳 **Tiếng Việt** · [🇺🇸 English](README.en.md)

<!-- =======================================================================
     CHÈN ẢNH BANNER TẠI ĐÂY:
     1. Đặt ảnh vào thư mục: docs/screenshots/banner.png
     2. Xóa dòng chú thích bên dưới và bỏ comment thẻ <img>
     ======================================================================= -->
<!-- <img src="docs/screenshots/banner.png" alt="Amber Banner" width="100%" /> -->

> **[Placeholder — Banner]** Đặt ảnh banner vào `docs/screenshots/banner.png` rồi bỏ comment thẻ `<img>` phía trên để hiển thị tại đây.

</div>

---

> [!IMPORTANT]
> **Miễn trừ trách nhiệm pháp lý:** Amber là dự án mã nguồn mở cá nhân phục vụ mục đích học tập và trình diễn kỹ thuật. Ứng dụng **không lưu trữ, không tải lên và không phân phối** bất kỳ nội dung video hay tệp media có bản quyền nào. Vui lòng đọc kỹ mục [Lưu ý pháp lý & Bản quyền](#lưu-ý-pháp-lý--bản-quyền) trước khi sử dụng hoặc fork mã nguồn.

---

## Giao diện (Screenshots)

> [!NOTE]
> **Ghi chú về ảnh chụp màn hình:** Các ảnh dưới đây chỉ dùng để minh họa giao diện. Poster, tên phim, khung hình và mọi tài sản hình ảnh khác xuất hiện trong ảnh thuộc về chủ sở hữu hợp pháp tương ứng, được truy xuất từ API bên thứ ba. Tác giả không sở hữu các nội dung đó và không sử dụng chúng cho mục đích thương mại.

<table>
  <tr>
    <td align="center" width="25%">
      <strong>Trang chủ</strong><br/>
      <img src="docs/screenshots/home.png" alt="Trang chủ" width="210" />
    </td>
    <td align="center" width="25%">
      <strong>Khám phá &amp; Bộ lọc</strong><br/>
      <img src="docs/screenshots/browse.png" alt="Khám phá & Bộ lọc" width="210" />
    </td>
    <td align="center" width="25%">
      <strong>Chi tiết phim</strong><br/>
      <img src="docs/screenshots/detail.png" alt="Chi tiết phim" width="210" />
    </td>
    <td align="center" width="25%">
      <strong>Trình phát video</strong><br/>
      <img src="docs/screenshots/player.png" alt="Trình phát video" width="210" />
    </td>
  </tr>
  <tr>
    <td align="center" width="25%">
      <strong>Thư viện &amp; Lịch sử</strong><br/>
      <img src="docs/screenshots/library.png" alt="Thư viện & Lịch sử" width="210" />
    </td>
    <td align="center" width="25%">
      <strong>Hồ sơ &amp; Thống kê</strong><br/>
      <img src="docs/screenshots/profile.png" alt="Hồ sơ & Thống kê" width="210" />
    </td>
    <td align="center" width="25%">
      <strong>Cài đặt &amp; Chủ đề</strong><br/>
      <img src="docs/screenshots/settings.png" alt="Cài đặt & Chủ đề" width="210" />
    </td>
    <td align="center" width="25%">
      <strong>Chế độ Sáng / Tối</strong><br/>
      <img src="docs/screenshots/themes.png" alt="Chế độ Sáng / Tối" width="210" />
    </td>
  </tr>
</table>

---

## Tính năng nổi bật

- **Kiến trúc đa nguồn thống nhất:** Giao tiếp thông qua interface `MovieSource` và `sourceRegistry`. Bộ chuẩn hóa dữ liệu (normalizer) gom nhiều cấu trúc JSON và phân trang khác nhau về cùng một mô hình. Có thể bật/tắt nguồn trực tiếp trong **Cài đặt → Nguồn phim** hoặc thêm nguồn mới mà không cần sửa giao diện.
- **Trình phát thích ứng có dự phòng:** Ưu tiên phát trực tiếp luồng HLS (`.m3u8`) bằng `video_player` + `chewie` (tua nhanh, chỉnh tốc độ phát, toàn màn hình, giữ sáng màn hình, chọn tập ngay trong player và tự chuyển tập kế tiếp). Tự động chuyển sang trình phát WebView embed (`webview_flutter`) khi nguồn chỉ cung cấp liên kết nhúng hoặc luồng HLS gặp sự cố.
- **Lưu trữ cục bộ hoàn toàn, không cần tài khoản:** Lịch sử xem (tối đa 50 mục, chống trùng theo `slug + source`), danh sách yêu thích, lịch sử tìm kiếm (tối đa 10 từ khóa), hồ sơ cá nhân (tên hiển thị, ảnh đại diện lưu nội bộ) và thống kê thời gian xem trong 90 ngày gần nhất đều được lưu trên thiết bị bằng `SharedPreferences`, kèm cơ chế tự phục hồi an toàn nếu dữ liệu JSON bị hỏng.
- **Tìm kiếm & lọc mượt mà:** Tìm kiếm tổng hợp trên các nguồn đang bật; bộ lọc thể loại, quốc gia, năm hiển thị qua bottom sheet hỗ trợ tìm kiếm không dấu tiếng Việt và cuộn vô tận (infinite scroll).
- **Giao diện Material 3 tinh chỉnh:** 12 bảng màu sinh động từ một hạt giống `ColorScheme.fromSeed` (mặc định Amber), hỗ trợ Sáng / Tối / Theo hệ thống, tùy chỉnh khoảng cách lưới poster và tốc độ hiệu ứng thẻ phim, thanh điều hướng nổi hiệu ứng kính mờ (`BackdropFilter`), skeleton loading khớp khung thẻ thật, nhãn `Semantics` cho trình đọc màn hình và đầy đủ nút thao tác ở trạng thái trống/lỗi.
- **Cập nhật OTA qua Shorebird:** Hỗ trợ phát hành bản vá logic Dart trực tiếp qua Shorebird (`tool/release.sh`) mà không cần người dùng tải lại và cài đặt file APK mới.

---

## Công nghệ sử dụng

| Nhóm | Thư viện / Công cụ |
|---|---|
| Framework & Ngôn ngữ | Flutter, Dart SDK `^3.12.2` |
| Quản lý trạng thái | `flutter_riverpod` |
| Điều hướng | `go_router` |
| Phát video & WebView | `video_player`, `chewie`, `webview_flutter`, `webview_flutter_android` |
| Mạng & Hình ảnh | `http`, `cached_network_image`, `flutter_cache_manager` |
| Lưu trữ & Thiết bị | `shared_preferences`, `path_provider`, `image_picker` |
| Giao diện & Build | Material 3, `flutter_launcher_icons`, `flutter_native_splash`, Shorebird |

---

## Cài đặt & Chạy thử

### Tải APK demo

Tải file `amber.apk` từ **[GitHub Releases v1.0.0](https://github.com/Ptynks/amber-flutter/releases/latest)**
(`com.ptynks.amber`, versionCode 10, ~22 MB). Cài bằng `adb install -r amber.apk`
hoặc mở file trên Android (cần bật "Cài đặt từ nguồn không xác định"). Đây là bản
release thường, **không kèm** cơ chế OTA của Shorebird; để build bản có OTA dùng
`tool/release.sh <build-number>`.

### Yêu cầu môi trường

- Flutter SDK tương thích Dart `^3.12.2`
- Android SDK / Emulator hoặc thiết bị Android thật
- *(Tùy chọn)* [Shorebird CLI](https://shorebird.dev) nếu muốn build bản release hỗ trợ cập nhật OTA

### Các lệnh cơ bản

```bash
# Cài đặt dependencies
flutter pub get

# Chạy ứng dụng trên thiết bị hoặc emulator
flutter run

# Chạy unit test & widget test
flutter test

# Kiểm tra static analysis
flutter analyze

# Kiểm tra nhanh khả năng phản hồi của các endpoint nguồn phim
dart run tool/smoke.dart
```

### Tùy chỉnh endpoint lúc build

Bạn có thể chỉ định URL nguồn dữ liệu riêng qua `--dart-define` mà không cần chỉnh sửa mã nguồn:

```bash
flutter run \
  --dart-define=NGUONC_URL=https://... \
  --dart-define=PHIMAPI_URL=https://... \
  --dart-define=PHIMAPI_IMAGE_URL=https://...
```

### Build release có OTA (Shorebird)

```bash
tool/release.sh <build-number>
```

> [!NOTE]
> Script `tool/release.sh` xuất APK vào thư mục `dist/` và tự kiểm tra sự hiện diện của Shorebird engine. Các tài nguyên native hoặc asset mới khai báo trong `pubspec.yaml` không thể đẩy qua `shorebird patch` mà cần phát hành bản base mới.

---

## Cấu trúc dự án

```text
lib/
├── main.dart                     # Khởi tạo ProviderScope & nạp SharedPreferences
├── app.dart                      # MaterialApp.router & cấu hình theme
├── core/
│   ├── config/                   # app_config.dart (endpoint), app_info.dart (version)
│   └── theme/                    # AppTheme & 12 preset màu Material 3
├── router/
│   └── app_router.dart           # go_router: 4 tab chính + các màn hình chi tiết
├── sources/                      # Tầng dữ liệu & kết nối nguồn phim
│   ├── movie_source.dart         # Interface MovieSource + helper chuẩn hóa
│   ├── movie_repository.dart     # sourceRegistry + gộp kết quả nhiều nguồn
│   ├── nguonc_source.dart        # Adapter nguồn Nguonc
│   ├── phimapi_source.dart       # Adapter nguồn Phimapi
│   ├── api_client.dart           # HTTP client dùng chung
│   └── models/movie.dart         # Mô hình dữ liệu thống nhất
└── features/                     # Các module tính năng theo màn hình
    ├── home/                     # Trang chủ (hero carousel, tiếp tục xem, phim mới)
    ├── browse/                   # Khám phá, tìm kiếm & lọc phim
    ├── search/                   # Lịch sử tìm kiếm cục bộ
    ├── movie/                    # Chi tiết phim & danh sách tập
    ├── player/                   # Trình phát HLS / Embed, chọn tập, giữ sáng màn hình
    ├── favorites/                # Thư viện phim yêu thích
    ├── history/                  # Lịch sử xem & thống kê thời lượng xem
    ├── profile/                  # Hồ sơ cá nhân & tùy chỉnh avatar cục bộ
    ├── settings/                 # Cài đặt giao diện, lưới hiển thị & nguồn phim
    └── shared/                   # Widget dùng chung (MovieCard, Skeleton, ErrorView...)
```

### Thêm nguồn dữ liệu mới

1. Tạo file `lib/sources/<ten>_source.dart` triển khai interface `MovieSource` (`fetchHome`, `search`, `fetchDetail` kèm logic chuẩn hóa JSON riêng của nguồn đó).
2. Đăng ký nguồn mới vào `sourceRegistry` trong `lib/sources/movie_repository.dart`.
3. Chạy `dart run tool/smoke.dart` để kiểm tra phản hồi dữ liệu.

Màn hình Trang chủ, Tìm kiếm và Cài đặt sẽ tự động nhận diện nguồn mới mà không cần sửa code UI.

---

## Trạng thái phát triển

- **Hoàn thiện:** Hệ thống theme Material 3 (12 preset), điều hướng 4 tab với thanh nổi kính mờ, kiến trúc `MovieSource`, trang chủ, tìm kiếm gộp đa nguồn, bộ lọc thể loại / quốc gia / năm, trình phát HLS & WebView dự phòng, tự chuyển tập kế tiếp (với luồng m3u8), lưu trữ cục bộ (lịch sử xem, yêu thích, lịch sử tìm kiếm, hồ sơ, thống kê thời gian xem).
- **Hướng mở rộng tiếp theo:** Picture-in-Picture (PiP), cử chỉ vuốt chỉnh độ sáng/âm lượng/tua trong player, tự động chuyển tập cho trình phát embed, hỗ trợ build iOS (yêu cầu môi trường macOS/CI và tài khoản Apple Developer).

---

## Lưu ý pháp lý & Bản quyền

Vui lòng đọc kỹ các điều khoản miễn trừ trách nhiệm dưới đây trước khi sử dụng, sao chép hoặc phân phối mã nguồn này:

1. **Không lưu trữ hay phát tán nội dung (No Content Hosting):** Amber hoạt động thuần túy như một ứng dụng giao diện người dùng (client-side player & API reader). Repository này và tác giả **không lưu trữ, không tải lên, không tạo bản sao, không lập chỉ mục công khai và không phân phối** bất kỳ tệp video, phụ đề, hình ảnh hay nội dung có bản quyền nào trên máy chủ riêng.
2. **Nguồn dữ liệu bên thứ ba (Third-Party Data Sources):** Mọi thông tin phim, áp phích (poster) và liên kết phát được truy xuất trực tiếp theo thời gian thực từ các API công khai bên thứ ba (như Nguonc, Phimapi hoặc các endpoint do người dùng tự cấu hình qua `--dart-define`). Tác giả không sở hữu, không kiểm soát và không chịu trách nhiệm đối với tính ổn định, độ chính xác hay tính hợp pháp của dữ liệu do các dịch vụ bên thứ ba cung cấp.
3. **Không liên kết & Phi thương mại (No Affiliation / Non-Commercial):** Đây là dự án cá nhân phi thương mại nhằm mục đích học tập, nghiên cứu phát triển ứng dụng Flutter và giới thiệu năng lực kỹ thuật (portfolio). Dự án không liên kết, không đại diện và không được bảo trợ bởi bất kỳ hãng phim, nhà phát hành hay đơn vị vận hành API nào.
4. **Trách nhiệm của người sử dụng (User Responsibility):** Người dùng và người tự build/triển khai mã nguồn hoàn toàn chịu trách nhiệm về việc lựa chọn endpoint và đảm bảo quá trình sử dụng tuân thủ pháp luật sở hữu trí tuệ, bản quyền cũng như quy định tại quốc gia hoặc khu vực cư trú.
5. **Thương hiệu & Tài sản trí tuệ (Trademarks):** Mọi tên phim, hình ảnh poster, mô tả và nhãn hiệu hiển thị thông qua các API bên thứ ba đều thuộc quyền sở hữu của chủ sở hữu hợp pháp tương ứng.
6. **Liên hệ xử lý vi phạm / Gỡ bỏ (DMCA & Takedown):** Nếu bạn là chủ sở hữu bản quyền hoặc đại diện vận hành dịch vụ API và có yêu cầu gỡ bỏ tham chiếu mặc định hoặc nội dung liên quan trong repository, vui lòng mở một Issue trên GitHub. Mọi yêu cầu hợp lệ sẽ được tiếp nhận và xử lý kịp thời.

---

## Giấy phép

Mã nguồn trong repository này được phát hành theo giấy phép [MIT License](LICENSE).

> Giấy phép MIT **chỉ áp dụng cho mã nguồn phần mềm** do tác giả viết trong repository này — không áp dụng cho nội dung phim, hình ảnh, dữ liệu hoặc luồng phát từ các API bên thứ ba.
