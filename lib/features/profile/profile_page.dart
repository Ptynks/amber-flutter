import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../favorites/favorites.dart';
import '../history/watch_history.dart';
import 'profile.dart';
import '../shared/app_scaffold.dart';

/// Hồ sơ người dùng — mở từ avatar ở header Trang chủ.
///
/// Mô phỏng "ID card" của Mochy: card nền tối radius 24, label monospace
/// UPPERCASE giãn chữ, số liệu cỡ display, chữ phụ xám thấp tương phản
/// (phân cấp bằng cỡ + độ mờ, không bằng font-weight).
class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorites = ref.watch(favoritesProvider).length;
    final watched = ref.watch(watchHistoryProvider).length;

    return AppScaffold(
      title: 'Hồ sơ',
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          20,
          AppScaffold.topInset(context) + 8,
          20,
          40,
        ),
        children: [
          const _IdCard(),
          const SizedBox(height: 16),
          _StatsCard(favorites: favorites, watched: watched),
          const SizedBox(height: 16),
          const _AboutCard(),
        ],
      ),
    );
  }
}

/// Label monospace UPPERCASE — chữ ký typography của Mochy.
TextStyle _mono(
  BuildContext context, {
  double size = 11,
  double spacing = 1.4,
  Color? color,
}) => TextStyle(
  fontFamily: 'monospace',
  fontSize: size,
  letterSpacing: spacing,
  fontWeight: FontWeight.w500,
  color: color ?? Theme.of(context).colorScheme.onSurfaceVariant,
);

/// Card nền tối dùng chung cho cả 3 khối.
class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(24),
    ),
    child: child,
  );
}

class _IdCard extends ConsumerStatefulWidget {
  const _IdCard();

  @override
  ConsumerState<_IdCard> createState() => _IdCardState();
}

class _IdCardState extends ConsumerState<_IdCard>
    with SingleTickerProviderStateMixin {
  /// Nghiêng tối đa ~19° mỗi trục — đủ "thẻ thật" mà chữ vẫn đọc được.
  static const _maxTilt = 0.34;

  /// Góc nghiêng chuẩn hoá -1..1 theo từng trục.
  Offset _tilt = Offset.zero;

  /// Khởi tạo ngay trong initState: nếu để `late final` lazy, ai vào Hồ sơ
  /// rồi thoát mà không kéo thẻ thì dispose() mới chạm lần đầu → tạo
  /// AnimationController trong lúc element đã deactivate → crash.
  late final AnimationController _controller;

  Animation<Offset> _spring = const AlwaysStoppedAnimation(Offset.zero);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    )..addListener(() => setState(() => _tilt = _spring.value));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onPanUpdate(DragUpdateDetails d) {
    _controller.stop();
    // Chuẩn hoá theo bề rộng card (chiều cao không biết trước trong ListView).
    final w = context.size?.width ?? 320;
    setState(() {
      _tilt = Offset(
        (_tilt.dx + d.delta.dx / w * 3).clamp(-1.0, 1.0),
        (_tilt.dy + d.delta.dy / w * 3).clamp(-1.0, 1.0),
      );
    });
  }

  /// Thả tay: trượt về 0 trong 220ms, không nảy (Mochy không dùng bounce).
  void _onPanEnd() {
    _spring = Tween<Offset>(
      begin: _tilt,
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    _controller.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return RawGestureDetector(
      gestures: {
        _CardPanRecognizer:
            GestureRecognizerFactoryWithHandlers<_CardPanRecognizer>(
              _CardPanRecognizer.new,
              (r) {
                r.onUpdate = _onPanUpdate;
                r.onEnd = (_) => _onPanEnd();
                r.onCancel = _onPanEnd;
              },
            ),
      },
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          // Phối cảnh: thiếu hệ số này thì phép xoay trông như bị bóp méo 2D.
          ..setEntry(3, 2, 0.0012)
          ..rotateX(-_tilt.dy * _maxTilt)
          ..rotateY(_tilt.dx * _maxTilt),
        child: _card(context, scheme, text),
      ),
    );
  }

  /// Đổi / xoá ảnh đại diện. Ảnh chỉ lưu trong thư mục app trên máy.
  Future<void> _editAvatar() async {
    final hasAvatar = ref.read(profileAvatarProvider) != null;
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Chọn ảnh từ thư viện'),
              onTap: () => Navigator.pop(context, 'pick'),
            ),
            if (hasAvatar)
              ListTile(
                leading: const Icon(Icons.delete_outline),
                title: const Text('Xoá ảnh đại diện'),
                onTap: () => Navigator.pop(context, 'clear'),
              ),
          ],
        ),
      ),
    );
    if (action == null || !mounted) return;

    if (action == 'clear') {
      await ref.read(profileAvatarProvider.notifier).clear();
      return;
    }

    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      // Thu nhỏ trước khi lưu: ảnh gốc 12MP là phí chỗ cho một avatar 76dp.
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;
    await ref
        .read(profileAvatarProvider.notifier)
        .save(await picked.readAsBytes());
  }

  /// Sửa tên hiển thị. Tên rỗng thì provider giữ nguyên tên cũ.
  Future<void> _editName() async {
    // Không tự tạo TextEditingController: dispose nó ngay sau showDialog sẽ
    // hỏng, vì route dialog còn nhả focus sau khi pop. TextFormField tự lo.
    var draft = ref.read(profileNameProvider);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sửa tên hiển thị'),
        content: TextFormField(
          initialValue: draft,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Tên'),
          onChanged: (value) => draft = value,
          onFieldSubmitted: (value) => Navigator.pop(context, value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, draft),
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
    // Trang có thể đã bị đóng trong lúc mở dialog.
    if (!mounted || name == null) return;
    ref.read(profileNameProvider.notifier).rename(name);
  }

  Widget _card(BuildContext context, ColorScheme scheme, TextTheme text) {
    final name = ref.watch(profileNameProvider);

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: _Card(
        child: Stack(
          children: [
            // Chữ dọc mép phải, mờ hẳn — chi tiết "thẻ" đặc trưng của Mochy.
            Positioned(
              right: 2,
              top: 0,
              bottom: 0,
              child: Center(
                child: RotatedBox(
                  quarterTurns: 1,
                  child: Text(
                    // Cố định, không chèn tên: chữ dọc dài quá chiều cao thẻ
                    // sẽ bị ClipRRect cắt cụt (RotatedBox không tự cắt).
                    'THẺ AMBER',
                    maxLines: 1,
                    softWrap: false,
                    style: _mono(
                      context,
                      size: 10,
                      spacing: 2,
                      color: scheme.onSurfaceVariant.withValues(alpha: 0.35),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 34, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('HỒ SƠ AMBER #0001', style: _mono(context)),
                      const SizedBox(width: 6),
                      InkResponse(
                        onTap: _editName,
                        radius: 18,
                        child: Icon(
                          Icons.edit_outlined,
                          size: 13,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      GestureDetector(
                        onTap: _editAvatar,
                        child: Stack(
                          children: [
                            CircleAvatar(
                              radius: 38,
                              backgroundColor: scheme.primary.withValues(
                                alpha: 0.18,
                              ),
                              foregroundImage: profileAvatarImage(ref),
                              child: Icon(
                                Icons.person,
                                size: 40,
                                color: scheme.primary,
                              ),
                            ),
                            // Gợi ý "bấm được" — thiếu nó thì không ai biết
                            // avatar đổi được.
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: CircleAvatar(
                                radius: 13,
                                backgroundColor: scheme.primary,
                                child: Icon(
                                  Icons.photo_camera_outlined,
                                  size: 14,
                                  color: scheme.onPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'THẺ CỦA',
                              style: _mono(context, size: 10, spacing: 2),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Chưa đăng nhập · dữ liệu lưu trên máy',
                              style: text.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Vệt sáng chạy theo góc nghiêng — thiếu nó thì phép xoay trông
            // phẳng, chỉ như ảnh bị kéo méo.
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment(_tilt.dx, _tilt.dy),
                      end: Alignment(-_tilt.dx, -_tilt.dy),
                      colors: [
                        Colors.white.withValues(alpha: 0.10 * _tilt.distance),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatsCard extends StatelessWidget {
  const _StatsCard({required this.favorites, required this.watched});

  final int favorites;
  final int watched;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    Widget stat(int value, String label) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$value',
            style: Theme.of(
              context,
            ).textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(label, style: _mono(context, size: 10, spacing: 2)),
        ],
      ),
    );

    return _Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
        child: Column(
          children: [
            Row(
              children: [
                stat(favorites, 'PHIM YÊU THÍCH'),
                Container(
                  width: 1,
                  height: 48,
                  color: scheme.outlineVariant,
                  margin: const EdgeInsets.only(right: 20),
                ),
                stat(watched, 'PHIM ĐÃ XEM'),
              ],
            ),
            const Divider(height: 28),
            InkWell(
              onTap: () {
                context.pop();
                context.go('/favorites');
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    Text('Xem thư viện', style: _mono(context, spacing: 1)),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.chevron_right,
                      size: 16,
                      color: scheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AboutCard extends StatelessWidget {
  const _AboutCard();

  /// shortcut: cứng '1.0.0', đổi tay khi bump pubspec (chưa thêm
  /// package_info_plus chỉ để đọc 1 con số).
  static const _version = '1.0.0';

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return _Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('PHIÊN BẢN & VỀ APP', style: _mono(context)),
            const SizedBox(height: 6),
            Row(
              children: [
                Text(
                  _version,
                  style: text.displaySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                FilledButton.tonal(
                  onPressed: () => showAboutDialog(
                    context: context,
                    applicationName: 'Amber',
                    applicationVersion: _version,
                  ),
                  child: const Text('Về app'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Pan thắng list cha trong gesture arena: kéo dọc trên card là nghiêng card,
/// không phải cuộn trang.
class _CardPanRecognizer extends PanGestureRecognizer {
  @override
  void rejectGesture(int pointer) => acceptGesture(pointer);
}
