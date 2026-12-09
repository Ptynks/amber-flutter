<div align="center">

# Amber

**A standalone Android movie streaming client built with Flutter — featuring Material 3 theming, multi-source aggregation, local-first persistence, and Shorebird OTA updates.**

[🇻🇳 Tiếng Việt](README.md) · 🇺🇸 **English**

<!-- =======================================================================
     INSERT BANNER IMAGE HERE:
     1. Place your image at: docs/screenshots/banner.png
     2. Remove this comment block and uncomment the <img> tag below
     ======================================================================= -->
<!-- <img src="docs/screenshots/banner.png" alt="Amber Banner" width="100%" /> -->

> **[Placeholder — Banner]** Add your banner image to `docs/screenshots/banner.png` and uncomment the `<img>` tag above to display it here.

</div>

---

> [!IMPORTANT]
> **Legal Disclaimer:** Amber is an independent, non-commercial, open-source personal project created strictly for educational and portfolio purposes. The application **does not host, upload, store, or distribute** any copyrighted video files or media assets. Please read the [Copyright & Legal Notice](#copyright--legal-notice) carefully before using or forking this repository.

---

## Screenshots

> [!NOTE]
> **Note on screenshots:** The images below illustrate the interface only. Posters, movie titles, stills and any other visual assets shown in them belong to their respective rights holders and are retrieved from third-party APIs. The author does not own that content and does not use it for commercial purposes.

<table>
  <tr>
    <td align="center" width="25%">
      <strong>Home</strong><br/>
      <img src="docs/screenshots/home.png" alt="Home Screen" width="210" />
    </td>
    <td align="center" width="25%">
      <strong>Browse &amp; Filters</strong><br/>
      <img src="docs/screenshots/browse.png" alt="Browse & Filters" width="210" />
    </td>
    <td align="center" width="25%">
      <strong>Movie Details</strong><br/>
      <img src="docs/screenshots/detail.png" alt="Movie Details" width="210" />
    </td>
    <td align="center" width="25%">
      <strong>Video Player</strong><br/>
      <img src="docs/screenshots/player.png" alt="Video Player" width="210" />
    </td>
  </tr>
  <tr>
    <td align="center" width="25%">
      <strong>Library &amp; History</strong><br/>
      <img src="docs/screenshots/library.png" alt="Library & History" width="210" />
    </td>
    <td align="center" width="25%">
      <strong>Profile &amp; Watch Stats</strong><br/>
      <img src="docs/screenshots/profile.png" alt="Profile & Watch Stats" width="210" />
    </td>
    <td align="center" width="25%">
      <strong>Settings &amp; Presets</strong><br/>
      <img src="docs/screenshots/settings.png" alt="Settings & Presets" width="210" />
    </td>
    <td align="center" width="25%">
      <strong>Light / Dark Mode</strong><br/>
      <img src="docs/screenshots/themes.png" alt="Light / Dark Mode" width="210" />
    </td>
  </tr>
</table>

---

## Key Features

- **Unified Multi-Source Architecture:** Powered by a clean `MovieSource` interface and `sourceRegistry`. Response normalizers unify differing JSON schemas and pagination formats into a single consistent model. Sources can be toggled at runtime in **Settings**, and new sources can be plugged in without touching UI code.
- **Adaptive Player with Automatic Fallback:** Plays HLS (`.m3u8`) streams natively via `video_player` + `chewie` (seeking, playback speed control, fullscreen rotation, screen-awake lock, in-player episode picker, and automatic next-episode playback). Automatically falls back to an embedded WebView player (`webview_flutter`) when a source only provides embed links or if HLS playback fails.
- **Local-First Persistence (No Backend Required):** Watch history (capped at 50 items, deduplicated by `slug + source`), favorites library, search history (capped at 10 queries), local user profile (display name and locally stored avatar), and 90-day watch-time statistics are persisted on-device using `SharedPreferences` with safe recovery against corrupted JSON.
- **Search & Multi-Facet Filtering:** Aggregated search across all enabled sources alongside searchable bottom-sheet filters for genre, country, and release year (with diacritic-insensitive matching) and infinite scroll pagination.
- **Thoughtful Material 3 UI:** 12 dynamic color presets generated from `ColorScheme.fromSeed` (defaulting to Amber), Light / Dark / System theme modes, adjustable grid spacing and card animation timing, a soft-glass floating navigation bar (`BackdropFilter`), layout-matched pulse skeletons, `Semantics` accessibility labels, and actionable empty/error states.
- **Over-The-Air Updates with Shorebird:** Supports OTA Dart code pushes via Shorebird (`tool/release.sh`), allowing bug fixes and UI refinements without requiring users to reinstall a new APK.

---

## Tech Stack

| Category | Packages / Tools |
|---|---|
| Framework & Language | Flutter, Dart SDK `^3.12.2` |
| State Management | `flutter_riverpod` |
| Routing | `go_router` |
| Video & WebView | `video_player`, `chewie`, `webview_flutter`, `webview_flutter_android` |
| Networking & Imaging | `http`, `cached_network_image`, `flutter_cache_manager` |
| Local Storage & Device | `shared_preferences`, `path_provider`, `image_picker` |
| UI & Tooling | Material 3, `flutter_launcher_icons`, `flutter_native_splash`, Shorebird |

---

## Getting Started

### Download the demo APK

Get `amber.apk` from **[GitHub Releases v1.0.0](https://github.com/Ptynks/amber-flutter/releases/latest)**
(`com.ptynks.amber`, versionCode 10, ~22 MB). Install it with `adb install -r amber.apk`,
or open the file on an Android device with "Install from unknown sources" enabled.
This is a plain release build **without** Shorebird OTA; use
`tool/release.sh <build-number>` for an OTA-enabled base.

### Prerequisites

- Flutter SDK matching Dart `^3.12.2`
- Android SDK with an emulator or physical Android device
- *(Optional)* [Shorebird CLI](https://shorebird.dev) for building OTA-enabled release APKs

### Common Commands

```bash
# Install dependencies
flutter pub get

# Run on a connected device or emulator
flutter run

# Run unit and widget tests
flutter test

# Run static analysis
flutter analyze

# Smoke-test configured API endpoints
dart run tool/smoke.dart
```

### Overriding API Endpoints at Build Time

You can supply custom API base URLs via `--dart-define` without modifying the source code:

```bash
flutter run \
  --dart-define=NGUONC_URL=https://... \
  --dart-define=PHIMAPI_URL=https://... \
  --dart-define=PHIMAPI_IMAGE_URL=https://...
```

### Building an OTA-Enabled Release (Shorebird)

```bash
tool/release.sh <build-number>
```

> [!NOTE]
> `tool/release.sh` outputs the signed APK to `dist/` and verifies that the Shorebird engine is embedded. Newly added native resources or assets in `pubspec.yaml` cannot be shipped via `shorebird patch` and require a new base release.

---

## Project Structure

```text
lib/
├── main.dart                     # ProviderScope bootstrap & SharedPreferences setup
├── app.dart                      # MaterialApp.router & dynamic theme wiring
├── core/
│   ├── config/                   # app_config.dart (endpoints), app_info.dart (version)
│   └── theme/                    # AppTheme & 12 Material 3 color presets
├── router/
│   └── app_router.dart           # go_router: 4-tab shell + detail/player routes
├── sources/                      # Data layer & source adapters
│   ├── movie_source.dart         # MovieSource interface & normalization helpers
│   ├── movie_repository.dart     # sourceRegistry & multi-source aggregation
│   ├── nguonc_source.dart        # Nguonc adapter
│   ├── phimapi_source.dart       # Phimapi adapter
│   ├── api_client.dart           # Shared HTTP client
│   └── models/movie.dart         # Unified domain models
└── features/                     # Feature-first UI modules
    ├── home/                     # Home screen (hero carousel, continue watching, latest)
    ├── browse/                   # Unified search & filterable catalog
    ├── search/                   # Local search history
    ├── movie/                    # Movie detail & episode list
    ├── player/                   # HLS / WebView player, episode switcher, wake lock
    ├── favorites/                # Favorites library
    ├── history/                  # Watch history & watch-time statistics
    ├── profile/                  # Local profile & avatar management
    ├── settings/                 # Theme, layout & source toggles
    └── shared/                   # Shared widgets (MovieCard, Skeleton, ErrorView...)
```

### Adding a New Source

1. Create `lib/sources/<name>_source.dart` implementing `MovieSource` (`fetchHome`, `search`, `fetchDetail`, plus source-specific JSON normalization).
2. Register an instance in `sourceRegistry` inside `lib/sources/movie_repository.dart`.
3. Run `dart run tool/smoke.dart` to verify live responses.

Home, Search, and Settings automatically pick up any registered source without UI changes.

---

## Current Status

- **Completed:** Material 3 theming (12 presets), 4-tab navigation with a soft-glass floating bar, pluggable `MovieSource` architecture, home carousel & grids, multi-source search, genre/country/year filtering, adaptive HLS + WebView player with auto-next for HLS streams, and local persistence (watch history, favorites, search history, local profile, watch-time stats).
- **Planned / Future Work:** Picture-in-Picture (PiP), swipe gestures for brightness/volume/seeking, auto-next support for embedded players, and iOS build configuration (requires macOS/CI and an Apple Developer account).

---

## Copyright & Legal Notice

Please review the following legal notices carefully before using, building, or distributing this software:

1. **No Content Hosting:** Amber operates strictly as a client-side user interface and media player. Neither this repository nor its author **hosts, uploads, caches for redistribution, indexes publicly, or streams** any copyrighted video files, subtitles, or media assets on private servers.
2. **Third-Party Data Sources:** All movie metadata, artwork, descriptions, and stream/embed URLs are fetched dynamically from external third-party public APIs (defaulting to community endpoints such as Nguonc and Phimapi, or custom endpoints supplied via `--dart-define`). The author has no ownership of, control over, or responsibility for the availability, accuracy, or legality of any third-party content.
3. **No Affiliation & Non-Commercial Use:** This is an independent, non-commercial personal project built for educational exploration, Flutter architecture practice, and portfolio demonstration. It is not affiliated with, endorsed by, or sponsored by any film studio, media distributor, streaming service, or third-party API provider.
4. **User Responsibility:** Anyone who builds, configures, or uses this application is solely responsible for ensuring that their choice of API endpoints and usage complies with applicable copyright laws, intellectual property regulations, and third-party terms of service in their jurisdiction.
5. **Trademarks & Media Rights:** All titles, posters, trademarks, and media assets retrieved from external APIs remain the property of their respective copyright holders.
6. **DMCA & Takedown Requests:** If you are a copyright holder or an API operator and believe that default endpoint references or any material in this repository infringes upon your rights, please open an issue on GitHub. Valid requests will be reviewed and addressed promptly (including removing default endpoint references if requested).

---

## License

The source code in this repository is licensed under the [MIT License](LICENSE).

> The MIT License applies **solely to the original source code** authored in this repository. It does not grant any rights over third-party APIs, media streams, posters, or external content.
