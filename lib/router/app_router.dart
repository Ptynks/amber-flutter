import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/browse/browse_page.dart';
import '../features/favorites/favorites_page.dart';
import '../features/history/history_page.dart';
import '../features/home/home_page.dart';
import '../features/movie/movie_detail_page.dart';
import '../features/player/player_page.dart';
import '../features/profile/profile_page.dart';
import '../features/settings/settings_page.dart';

final routerProvider = Provider<GoRouter>(
  (ref) => GoRouter(
    initialLocation: '/',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => _AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/', builder: (context, state) => const HomePage()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/browse',
                builder: (context, state) => const BrowsePage(),
              ),
            ],
          ),
          // Yêu thích giờ là 1 tab, không còn là trang đẩy từ header Trang chủ.
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/favorites',
                builder: (context, state) => const FavoritesPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsPage(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfilePage(),
      ),
      GoRoute(
        path: '/history',
        builder: (context, state) => const HistoryPage(),
      ),
      GoRoute(
        path: '/movie/:slug',
        builder: (context, state) => MovieDetailPage(
          slug: state.pathParameters['slug'] ?? '',
          source: state.uri.queryParameters['source'] ?? 'nguonc',
        ),
      ),
      GoRoute(
        path: '/movie/:slug/watch',
        builder: (context, state) => PlayerPage(
          slug: state.pathParameters['slug'] ?? '',
          source: state.uri.queryParameters['source'] ?? 'nguonc',
          episodeSlug: state.uri.queryParameters['ep'] ?? '',
        ),
      ),
    ],
  ),
);

class _AppShell extends StatelessWidget {
  const _AppShell({required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // extendBody: true → nội dung chảy xuống dưới pill, BackdropFilter mới có
      // gì để làm mờ (nếu không bar chỉ nằm trên nền trống).
      extendBody: true,
      body: shell,
      bottomNavigationBar: _FloatingNavBar(
        currentIndex: shell.currentIndex,
        onSelect: (index) =>
            shell.goBranch(index, initialLocation: index == shell.currentIndex),
      ),
    );
  }
}

/// Nav bar dạng pill nổi, kính mờ (soft glass): blur nền + tint trong suốt +
/// viền hairline + bóng mềm. Cần `Scaffold.extendBody: true` để có nội dung
/// phía sau mà làm mờ.
///
/// Icon-only: capsule của tab đang chọn **trượt** giữa các ô
/// (200ms, easeOutCubic, không bounce), icon trong capsule phóng nhẹ lên.
class _FloatingNavBar extends StatelessWidget {
  const _FloatingNavBar({required this.currentIndex, required this.onSelect});

  final int currentIndex;
  final ValueChanged<int> onSelect;

  static const _pillMove = Duration(milliseconds: 200);

  /// Nền sau icon: cao 48 (bar 64 → top 8), rộng 72 để không bị "co" lại
  /// thành chấm tròn so với pill ôm chữ ngày trước, mà vẫn chừa đệm hai bên.
  static const _bubbleW = 72.0;
  static const _bubbleH = 48.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final n = _destinations.length;
    const radius = BorderRadius.all(Radius.circular(32));

    return SafeArea(
      top: false,
      child: Padding(
        // Cách hai mép màn hình 16dp — bar nổi hẳn thay vì dính sát cạnh.
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        // Bóng phải nằm ngoài ClipRRect, đặt bên trong sẽ bị cắt mất viền mờ.
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.10),
                blurRadius: 24,
                spreadRadius: -6,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              // bottomNavigationBar nhận unbounded height → phải tự chặn,
              // nếu không Row sẽ nuốt toàn bộ màn hình.
              child: Container(
                height: 64,
                decoration: BoxDecoration(
                  // Tint trong suốt để thấy nội dung đã blur phía sau.
                  color: scheme.surface.withValues(alpha: 0.62),
                  borderRadius: radius,
                  border: Border.all(
                    color: scheme.onSurface.withValues(alpha: 0.08),
                  ),
                ),
                child: LayoutBuilder(
                  builder: (context, box) {
                    // Capsule ôm tâm ô đang chọn; trượt bằng AnimatedPositioned
                    // nên chỉ cần đổi left theo index.
                    final slot = box.maxWidth / n;
                    // max/min thay cho clamp: LayoutBuilder có lúc đo với
                    // maxWidth = 0 (lúc bar mới mount) → clamp sẽ throw.
                    // Màn hẹp: capsule không rộng quá ô của nó.
                    final width = math.max(0.0, math.min(_bubbleW, slot - 8));
                    final left = math.max(
                      0.0,
                      (currentIndex + 0.5) * slot - width / 2,
                    );
                    return Stack(
                      children: [
                        AnimatedPositioned(
                          duration: _pillMove,
                          curve: Curves.easeOutCubic,
                          left: left,
                          top: (64 - _bubbleH) / 2,
                          width: width,
                          height: _bubbleH,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: scheme.primary.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(_bubbleH / 2),
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            for (var i = 0; i < _destinations.length; i++)
                              Expanded(
                                child: _NavBarItem(
                                  icon: i == currentIndex
                                      ? _destinations[i].$2
                                      : _destinations[i].$1,
                                  label: _destinations[i].$3,
                                  selected: i == currentIndex,
                                  onTap: () => onSelect(i),
                                ),
                              ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const _destinations = [
  (Icons.home_outlined, Icons.home, 'Trang chủ'),
  (Icons.movie_outlined, Icons.movie, 'Phim'),
  (Icons.collections_bookmark_outlined, Icons.collections_bookmark, 'Thư viện'),
  (Icons.settings_outlined, Icons.settings, 'Cài đặt'),
];

/// Một tab: chỉ icon (nhãn chỉ còn cho tooltip/screen reader). Nền đã do
/// bong bóng trượt của cả bar lo.
class _NavBarItem extends StatelessWidget {
  const _NavBarItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = selected ? scheme.primary : scheme.onSurfaceVariant;
    return Semantics(
      // Screen reader cần nghe tên tab + trạng thái đã chọn, không chỉ icon.
      button: true,
      selected: selected,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Tooltip(
          message: label,
          child: SizedBox(
            height: 64,
            child: Center(
              // easeOutBack cho icon nảy nhẹ lúc được chọn — "pop" của bong bóng.
              child: AnimatedScale(
                scale: selected ? 1.15 : 1,
                duration: _FloatingNavBar._pillMove,
                curve: Curves.easeOutBack,
                child: Icon(icon, size: 24, color: fg),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
