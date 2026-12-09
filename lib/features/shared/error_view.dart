import 'package:flutter/material.dart';

/// Câu tiếng Việt cho lỗi mạng — người dùng không đọc được `SocketException`.
String friendlyError(Object error) {
  final text = error.toString();
  const network = [
    'SocketException',
    'ClientException',
    'Failed host lookup',
    'TimeoutException',
    'Connection refused',
  ];
  if (network.any(text.contains)) {
    return 'Không có kết nối mạng. Kiểm tra Wi-Fi hoặc dữ liệu di động rồi thử lại.';
  }
  return 'Máy chủ phim đang trục trặc. Thử lại sau ít phút.';
}

/// Khối lỗi dùng chung: icon + câu dễ hiểu + nút thử lại.
///
/// [dark] dành cho màn nền đen (player) — không đọc được chữ đen trên nền đen.
class ErrorView extends StatelessWidget {
  const ErrorView({
    super.key,
    required this.error,
    this.onRetry,
    this.dark = false,
  });

  final Object error;
  final VoidCallback? onRetry;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = dark ? Colors.white : scheme.onSurface;
    final sub = dark ? Colors.white70 : scheme.onSurfaceVariant;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Chỉ dùng glyph đã có trong base 1.0.0+11 (Icons.error / Icons.replay):
            // shorebird patch không mang asset nên icon lạ sẽ thành ô vuông.
            Icon(Icons.error, size: 40, color: sub),
            const SizedBox(height: 12),
            Text(
              friendlyError(error),
              textAlign: TextAlign.center,
              style: TextStyle(color: fg),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              FilledButton.tonalIcon(
                onPressed: onRetry,
                icon: const Icon(Icons.replay),
                label: const Text('Thử lại'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
