import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../settings/settings_controller.dart';

/// Lịch sử tìm kiếm — lưu local bằng SharedPreferences, không server.
class SearchHistoryController extends Notifier<List<String>> {
  static const _k = 'search_history';

  /// Giới hạn số từ khóa giữ lại.
  static const _max = 10;

  @override
  List<String> build() {
    final list = ref.watch(prefsProvider).getStringList(_k);
    if (list == null) return const [];
    return [
      for (final q in list)
        if (q.trim().isNotEmpty) q,
    ];
  }

  /// Thêm từ khóa lên đầu list, dedupe theo hoa/thường.
  void add(String query) {
    final q = query.trim();
    if (q.length < 2) return;
    final next = [
      q,
      ...state.where((e) => e.toLowerCase() != q.toLowerCase()),
    ].take(_max).toList();
    _save(next);
  }

  void remove(String query) => _save(state.where((e) => e != query).toList());

  void clear() => _save(const []);

  void _save(List<String> next) {
    state = next;
    ref.read(prefsProvider).setStringList(_k, next);
  }
}

final searchHistoryProvider =
    NotifierProvider<SearchHistoryController, List<String>>(
      SearchHistoryController.new,
    );
