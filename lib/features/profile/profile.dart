import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../settings/settings_controller.dart';

/// Tên hiển thị của người dùng — lưu local, chưa có đăng nhập.
class ProfileNameController extends Notifier<String> {
  static const _k = 'profile_name';

  static const defaultName = 'Khách';

  @override
  String build() {
    final saved = ref.watch(prefsProvider).getString(_k)?.trim();
    return (saved == null || saved.isEmpty) ? defaultName : saved;
  }

  /// Tên rỗng thì bỏ qua, giữ tên cũ (không cho xoá trắng).
  void rename(String name) {
    final next = name.trim();
    if (next.isEmpty) return;
    state = next;
    ref.read(prefsProvider).setString(_k, next);
  }
}

/// Ảnh đại diện — chỉ nằm trên máy, không upload đi đâu.
///
/// Lưu đường dẫn file trong thư mục riêng của app: file mà picker trả về
/// nằm ở cache, hệ thống có thể dọn bất cứ lúc nào.
class ProfileAvatarController extends Notifier<String?> {
  static const _k = 'profile_avatar';

  @override
  String? build() {
    final saved = ref.watch(prefsProvider).getString(_k);
    // Ảnh có thể đã bị xoá tay → rơi về chữ cái đầu thay vì ô trống.
    return (saved != null && File(saved).existsSync()) ? saved : null;
  }

  Future<void> save(Uint8List bytes) async {
    final dir = await getApplicationDocumentsDirectory();
    // Tên file phải khác mỗi lần: FileImage so sánh/cache theo đường dẫn, nên
    // ghi đè cùng một tên thì CircleAvatar coi như ảnh không đổi → không vẽ lại.
    final file = File(
      '${dir.path}/avatar_${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
    await file.writeAsBytes(bytes);
    final old = state;
    state = file.path;
    await ref.read(prefsProvider).setString(_k, file.path);
    // Ảnh cũ đã decode trong bộ nhớ rồi, xoá file không làm nhấp nháy.
    if (old != null && old != file.path) {
      final oldFile = File(old);
      if (oldFile.existsSync()) await oldFile.delete();
    }
  }

  Future<void> clear() async {
    final path = state;
    if (path != null) {
      final file = File(path);
      if (file.existsSync()) await file.delete();
    }
    state = null;
    await ref.read(prefsProvider).remove(_k);
  }
}

final profileNameProvider = NotifierProvider<ProfileNameController, String>(
  ProfileNameController.new,
);

final profileAvatarProvider =
    NotifierProvider<ProfileAvatarController, String?>(
      ProfileAvatarController.new,
    );

/// Ảnh đại diện đã lưu, null nếu chưa có — gán vào `foregroundImage` của
/// `CircleAvatar`; child (chữ cái đầu / icon) tự hiện khi ảnh là null.
ImageProvider? profileAvatarImage(WidgetRef ref) {
  final path = ref.watch(profileAvatarProvider);
  return path == null ? null : FileImage(File(path));
}
