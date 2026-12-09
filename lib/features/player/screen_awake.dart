import 'package:flutter/services.dart';

const _channel = MethodChannel('amber/screen');

/// Bật/tắt giữ màn hình sáng. Nền tảng không hỗ trợ (hoặc chạy test) thì bỏ qua
/// — mất tiện ích còn hơn crash player.
Future<void> setKeepScreenOn(bool on) async {
  try {
    await _channel.invokeMethod<void>('keepOn', on);
  } catch (_) {}
}
