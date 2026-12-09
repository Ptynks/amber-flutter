import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../sources/models/movie.dart';
import '../../sources/movie_repository.dart';
import '../../sources/movie_source.dart' show slugify;
import '../../sources/phimapi_source.dart';
import '../shared/app_scaffold.dart';
import '../shared/error_view.dart';
import '../shared/movie_card.dart';
import '../search/search_history.dart';
import '../shared/skeleton.dart';
import '../settings/settings_controller.dart';

/// Từ khoá đang tìm + kết quả — gộp từ trang Tìm kiếm cũ vào tab Phim.
final searchQueryProvider = StateProvider.autoDispose<String>((_) => '');

final searchResultsProvider = FutureProvider.autoDispose<List<MovieLite>>(
  (ref) =>
      ref.watch(movieRepositoryProvider).search(ref.watch(searchQueryProvider)),
);

/// Nguồn phimapi nếu đang bật — tab Phim là màn của riêng nó vì chỉ nguồn
/// này có endpoint lọc (`/v1/api/the-loai/...`).
final phimapiSourceProvider = Provider<PhimapiSource?>((ref) {
  for (final s in ref.watch(activeSourcesProvider)) {
    if (s is PhimapiSource) return s;
  }
  return null;
});

final browseFiltersProvider =
    FutureProvider.autoDispose<(List<CategoryEntry>, List<CategoryEntry>)>((
      ref,
    ) async {
      final source = ref.watch(phimapiSourceProvider);
      if (source == null) {
        return (const <CategoryEntry>[], const <CategoryEntry>[]);
      }
      final results = await Future.wait([
        source.fetchCategories(),
        source.fetchCountries(),
      ]);
      return (results[0], results[1]);
    });

class BrowsePage extends ConsumerStatefulWidget {
  const BrowsePage({super.key});

  @override
  ConsumerState<BrowsePage> createState() => _BrowsePageState();
}

class _BrowsePageState extends ConsumerState<BrowsePage>
    with WidgetsBindingObserver {
  String? _categorySlug;
  String? _countrySlug;
  String? _year;

  final List<MovieLite> _items = [];
  int _page = 1;
  bool _hasMore = false;
  bool _loading = false;
  final _scrollController = ScrollController();

  /// Độ cuộn của lưới — chỉ thanh thể loại nghe để mờ dần, không dựng lại
  /// cả trang (lưới poster khá nặng).
  final _scrollY = ValueNotifier<double>(0);

  /// Cuộn chừng này (dp) thì thanh thể loại biến mất hẳn.
  static const _filterFadeAt = 56.0;

  /// Ô tìm kiếm ngay trong tab: gõ là lưới đổi thành kết quả tìm.
  final _searchText = TextEditingController();
  final _searchFocus = FocusNode();
  Timer? _searchDebounce;
  bool _keyboardUp = false;

  static final _years = [
    for (var y = DateTime.now().year; y >= 2015; y--) '$y',
  ];

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    // Mất/chuyển focus đổi hẳn nội dung thân trang (lịch sử ↔ lưới) nên phải
    // dựng lại.
    _searchFocus.addListener(_onSearchFocusChanged);
    WidgetsBinding.instance.addObserver(this);
  }

  void _onSearchFocusChanged() => setState(() {});

  /// Back chỉ ẩn bàn phím chứ không bỏ focus → phải xét cả bàn phím, không thì
  /// người dùng kẹt ở danh sách lịch sử. Đọc thẳng View vì Scaffold đã trừ
  /// viewInsets khỏi body nên MediaQuery trong body luôn là 0.
  @override
  void didChangeMetrics() {
    final up = View.of(context).viewInsets.bottom > 0;
    if (up != _keyboardUp) setState(() => _keyboardUp = up);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scrollController.dispose();
    _scrollY.dispose();
    _searchText.dispose();
    _searchFocus.dispose();
    _searchDebounce?.cancel();
    super.dispose();
  }

  /// Gõ tới đâu tìm tới đó, chờ 400ms sau phím cuối để khỏi bắn request liên tục.
  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      ref.read(searchQueryProvider.notifier).state = value;
    });
  }

  void _onSearchSubmitted(String value) {
    _searchDebounce?.cancel();
    ref.read(searchQueryProvider.notifier).state = value;
    ref.read(searchHistoryProvider.notifier).add(value);
  }

  /// Bấm 1 từ khoá trong lịch sử: đổ vào ô tìm + tìm ngay.
  void _pickSearch(String query) {
    _searchDebounce?.cancel();
    _searchText.text = query;
    ref.read(searchQueryProvider.notifier).state = query;
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchText.clear();
    ref.read(searchQueryProvider.notifier).state = '';
  }

  void _onScroll() {
    _scrollY.value = _scrollController.position.pixels;
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 400 &&
        !_loading &&
        _hasMore) {
      _load(append: true);
    }
  }

  void _select({
    String? category,
    String? country,
    String? year,
    bool all = false,
  }) {
    // API lọc theo đúng 1 loại mỗi request → chọn cái này thì bỏ cái kia.
    setState(() {
      if (all) {
        // Chọn "Tất cả" → bỏ cả 2 bộ lọc, giữ nguyên năm.
        _categorySlug = null;
        _countrySlug = null;
      } else {
        if (category != null) {
          _categorySlug = category;
          _countrySlug = null;
        }
        if (country != null) {
          _countrySlug = country;
          _categorySlug = null;
        }
      }
      _year = year;
      _items.clear();
      _page = 1;
      _hasMore = false;
    });
    _load();
  }

  Future<void> _load({bool append = false}) async {
    final source = ref.read(phimapiSourceProvider);
    if (source == null || _loading) return;
    setState(() => _loading = true);
    if (append) _page++;
    // Tải lại từ đầu (đổi filter / kéo làm mới) thì lưới về đỉnh → thanh thể
    // loại phải hiện lại, nếu không nó kẹt ở trạng thái đã mờ.
    if (!append) _scrollY.value = 0;
    try {
      final result = await source.fetchFiltered(
        categorySlug: _categorySlug,
        countrySlug: _countrySlug,
        year: _year,
        page: _page,
      );
      if (!mounted) return;
      setState(() {
        if (append) {
          _items.addAll(result.items);
        } else {
          _items
            ..clear()
            ..addAll(result.items);
        }
        _hasMore = result.hasMore;
        _loading = false;
      });
    } catch (e) {
      if (append) _page--; // rollback để thử lại được
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Lỗi tải danh sách: $e')));
    }
  }

  /// Kéo xuống để tải lại từ trang 1 — trước đây phải kill app khi request hỏng.
  Future<void> _refresh() {
    setState(() => _page = 1);
    return _load();
  }

  /// Bỏ cả 3 filter một phát. Trước đây phải mở từng dropdown chọn "Tất cả".
  void _clearFilters() {
    setState(() {
      _categorySlug = null;
      _countrySlug = null;
      _year = null;
      _items.clear();
      _page = 1;
      _hasMore = false;
    });
    _load();
  }

  Widget _browseGrid(double spacing) {
    if (_items.isEmpty) {
      return _loading
          ? const SkeletonGrid()
          : Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Không có phim nào'),
                  const SizedBox(height: 16),
                  FilledButton.tonalIcon(
                    onPressed: _clearFilters,
                    icon: const Icon(Icons.close),
                    label: const Text('Xóa bộ lọc'),
                  ),
                ],
              ),
            );
    }
    return RefreshIndicator(
      onRefresh: _refresh,
      child: GridView.builder(
        controller: _scrollController,
        // đáy 90 để hàng cuối không nằm dưới pill kính (extendBody).
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
        gridDelegate: movieGridDelegate(spacing),
        itemCount: _items.length + (_loading ? 3 : 0),
        itemBuilder: (context, index) {
          if (index >= _items.length) {
            return const SkeletonBox(radius: 12);
          }
          final movie = _items[index];
          return MovieCard(
            movie: movie,
            onTap: () =>
                context.push('/movie/${movie.slug}?source=${movie.source}'),
          );
        },
      ),
    );
  }

  /// Ô tìm kiếm gộp trong tab — trước đây phải mở trang Tìm kiếm riêng.
  Widget _searchField() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      // Chỉ nghe controller cho nút X hiện/ẩn ngay khi gõ, không dựng lại cả
      // trang (lưới poster khá nặng).
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: _searchText,
        builder: (context, value, _) => TextField(
          controller: _searchText,
          focusNode: _searchFocus,
          onTapOutside: (_) => _searchFocus.unfocus(),
          onChanged: _onSearchChanged,
          onSubmitted: _onSearchSubmitted,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Tìm phim...',
            isDense: true,
            prefixIcon: const Icon(Icons.search, size: 20),
            suffixIcon: value.text.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    tooltip: 'Xoá từ khoá',
                    onPressed: _clearSearch,
                  ),
          ),
        ),
      ),
    );
  }

  Widget _searchBody(String query) {
    return switch (ref.watch(searchResultsProvider)) {
      AsyncData(:final value) when value.isEmpty => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Không tìm thấy phim nào'),
            const SizedBox(height: 16),
            FilledButton.tonalIcon(
              onPressed: _clearSearch,
              icon: const Icon(Icons.close),
              label: const Text('Xóa từ khoá'),
            ),
          ],
        ),
      ),
      AsyncData(:final value) => RefreshIndicator(
        onRefresh: () => ref.refresh(searchResultsProvider.future),
        child: SearchResults(movies: value, query: query),
      ),
      AsyncError(:final error) => ErrorView(
        error: error,
        onRetry: () => ref.invalidate(searchResultsProvider),
      ),
      _ => const SkeletonGrid(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final source = ref.watch(phimapiSourceProvider);
    final filters = ref.watch(browseFiltersProvider);
    final spacing = ref.watch(settingsProvider.select((s) => s.gridSpacing));

    // Danh sách filter tải xong → chọn thể loại đầu tiên làm mặc định
    // và tải phim (tránh mở tab ra màn trống).
    ref.listen(browseFiltersProvider, (prev, next) {
      final loaded = next.value;
      if (loaded != null &&
          loaded.$1.isNotEmpty &&
          prev?.value == null &&
          _categorySlug == null &&
          _countrySlug == null) {
        _categorySlug = loaded.$1.first.slug;
        _load();
      }
    });

    if (source == null) {
      return AppScaffold(
        title: 'Phim',
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Bật nguồn Phimapi trong Cài đặt để dùng tab Phim.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton.tonalIcon(
                  onPressed: () => context.push('/settings'),
                  icon: const Icon(Icons.settings_outlined),
                  label: const Text('Mở Cài đặt'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Đang tìm thì lưới duyệt phim (và hàng filter) nhường chỗ cho kết quả;
    // ô tìm còn trống mà đang gõ thì hiện lịch sử tìm kiếm.
    final query = ref.watch(searchQueryProvider).trim();
    final searching = query.isNotEmpty;
    final inSearchMode = searching || (_searchFocus.hasFocus && _keyboardUp);

    return AppScaffold(
      title: 'Phim',
      // Tiêu đề nằm trên hàng toolbar thay vì vùng lớn: ngay dưới nó là ô tìm
      // kiếm, để tiêu đề lớn thì thành một mảng trống.
      largeTitle: false,
      actions: [
        if (!inSearchMode &&
            (_categorySlug != null || _countrySlug != null || _year != null))
          IconButton(
            icon: const Icon(Icons.close),
            tooltip: 'Xoá bộ lọc',
            onPressed: _clearFilters,
          ),
      ],
      // Ô tìm kiếm + hàng filter đứng yên dưới header nên đệm thay vì để lưới
      // chui lên.
      body: Padding(
        padding: EdgeInsets.only(
          top: AppScaffold.topInset(context, largeTitle: false),
        ),
        child: Column(
          children: [
            _searchField(),
            if (!inSearchMode)
              ValueListenableBuilder<double>(
                valueListenable: _scrollY,
                // Cuộn lên: thanh thể loại mờ dần rồi thu chiều cao về 0 để
                // lưới poster trượt lên chiếm chỗ, không để lại mảng trống.
                builder: (context, y, child) {
                  final f = (1 - y / _filterFadeAt).clamp(0.0, 1.0);
                  return ClipRect(
                    child: Align(
                      alignment: Alignment.topCenter,
                      heightFactor: f,
                      // f*f: mờ nhanh hơn lúc chiều cao còn thu, để không thấy
                      // cảnh nhãn còn mà hàng chip đã bị cắt cụt.
                      child: Opacity(opacity: f * f, child: child),
                    ),
                  );
                },
                child: filters.when(
                  data: (f) => _FilterBar(
                    categories: f.$1,
                    countries: f.$2,
                    years: _years,
                    categorySlug: _categorySlug,
                    countrySlug: _countrySlug,
                    year: _year,
                    onCategory: (slug) => slug == null
                        ? _select(all: true)
                        : _select(category: slug),
                    onCountry: (slug) => slug == null
                        ? _select(all: true)
                        : _select(country: slug),
                    onYear: (value) => _select(year: value),
                  ),
                  loading: () => const SizedBox(height: 8),
                  error: (e, _) => ErrorView(
                    error: e,
                    onRetry: () => ref.invalidate(browseFiltersProvider),
                  ),
                ),
              ),
            Expanded(
              child: searching
                  ? _searchBody(query)
                  : inSearchMode
                  ? _RecentSearches(onPick: _pickSearch)
                  : _browseGrid(spacing),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.categories,
    required this.countries,
    required this.years,
    required this.categorySlug,
    required this.countrySlug,
    required this.year,
    required this.onCategory,
    required this.onCountry,
    required this.onYear,
  });

  final List<CategoryEntry> categories;
  final List<CategoryEntry> countries;
  final List<String> years;
  final String? categorySlug;
  final String? countrySlug;
  final String? year;
  final ValueChanged<String?> onCategory;
  final ValueChanged<String?> onCountry;
  final ValueChanged<String?> onYear;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Row(
        children: [
          Expanded(
            child: _FilterField(
              label: 'Thể loại',
              value: _name(categories, categorySlug),
              onTap: () => _openSheet(
                context,
                title: 'Chọn thể loại',
                // Thể loại lọc theo loại trừ với quốc gia (API chỉ nhận 1) →
                // "Tất cả" xoá luôn quốc gia, đúng như logic _select(all: true).
                options: [
                  (value: null, label: 'Tất cả'),
                  for (final c in categories) (value: c.slug, label: c.name),
                ],
                selected: categorySlug,
                searchable: true,
                onPick: onCategory,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _FilterField(
              label: 'Quốc gia',
              value: _name(countries, countrySlug),
              onTap: () => _openSheet(
                context,
                title: 'Chọn quốc gia',
                options: [
                  (value: null, label: 'Tất cả'),
                  for (final c in countries) (value: c.slug, label: c.name),
                ],
                selected: countrySlug,
                searchable: true,
                onPick: onCountry,
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 92,
            child: _FilterField(
              label: 'Năm',
              value: year ?? 'Tất cả',
              onTap: () => _openSheet(
                context,
                title: 'Chọn năm',
                options: [
                  (value: null, label: 'Tất cả'),
                  for (final y in years) (value: y, label: y),
                ],
                selected: year,
                searchable: false,
                onPick: onYear,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Mở bottom sheet thay cho popup của `DropdownButton`: danh sách thể loại dài
  /// ~20-30 dòng nên popup không search được và row quá nhỏ để bấm.
  Future<void> _openSheet(
    BuildContext context, {
    required String title,
    required List<({String? value, String label})> options,
    required String? selected,
    required bool searchable,
    required ValueChanged<String?> onPick,
  }) async {
    final picked = await showModalBottomSheet<({String? value})>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => FilterSheet(
        title: title,
        options: options,
        selected: selected,
        searchable: searchable,
      ),
    );
    // null = đóng sheet; record `(value: null)` = chọn "Tất cả".
    if (picked != null) onPick(picked.value);
  }

  /// Tên hiển thị từ slug; slug lạ (nguồn đổi dữ liệu) thì trả slug gốc.
  static String _name(List<CategoryEntry> list, String? slug) {
    if (slug == null) return 'Tất cả';
    for (final c in list) {
      if (c.slug == slug) return c.name;
    }
    return slug;
  }
}

/// Ô bấm mở sheet — trông như field nhưng là button thật (có viền + mũi tên).
class _FilterField extends StatelessWidget {
  const _FilterField({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final active = value != 'Tất cả';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 4),
          child: Text(label, style: text.labelSmall),
        ),
        Material(
          color: active
              ? scheme.primary.withValues(alpha: 0.10)
              : scheme.surfaceContainerHighest.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(10),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Container(
              height: 44,
              padding: const EdgeInsets.only(left: 10, right: 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: active ? scheme.primary : Colors.transparent,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyMedium?.copyWith(
                        fontWeight: active ? FontWeight.w600 : null,
                        color: active ? scheme.primary : null,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.arrow_drop_down,
                    size: 20,
                    color: scheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Danh sách chọn trong bottom sheet: có search (bỏ dấu, không phân biệt
/// hoa/thường), dòng đang chọn có dấu ✓, row cao 48 để bấm bằng ngón cái.
class FilterSheet extends StatefulWidget {
  const FilterSheet({
    super.key,
    required this.title,
    required this.options,
    required this.selected,
    required this.searchable,
  });

  final String title;
  final List<({String? value, String label})> options;
  final String? selected;
  final bool searchable;

  @override
  State<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<FilterSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    // Bỏ dấu hai phía để "hanh dong" khớp "Hành động".
    final key = slugify(_query.trim());
    final options = key.isEmpty
        ? widget.options
        : [
            for (final o in widget.options)
              if (o.value == null || slugify(o.label).contains(key)) o,
          ];

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.7,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                widget.title,
                style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          if (widget.searchable)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                autofocus: false,
                onChanged: (v) => setState(() => _query = v),
                decoration: const InputDecoration(
                  hintText: 'Tìm...',
                  prefixIcon: Icon(Icons.search, size: 20),
                  isDense: true,
                ),
              ),
            ),
          if (options.length <= 1)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Không tìm thấy mục nào khớp "$_query"',
                style: text.bodySmall,
              ),
            ),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.only(bottom: 8),
              itemCount: options.length,
              itemBuilder: (context, i) {
                final o = options[i];
                final isSelected = o.value == widget.selected;
                return ListTile(
                  minVerticalPadding: 12,
                  title: Text(
                    o.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: isSelected
                        ? TextStyle(
                            color: scheme.primary,
                            fontWeight: FontWeight.w600,
                          )
                        : null,
                  ),
                  trailing: isSelected
                      ? Icon(Icons.check, color: scheme.primary, size: 20)
                      : null,
                  onTap: () => Navigator.of(context).pop((value: o.value)),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Gom kết quả theo từng nguồn — mỗi nguồn một mục, như bản RN.
class SearchResults extends ConsumerWidget {
  const SearchResults({super.key, required this.movies, required this.query});

  final List<MovieLite> movies;

  /// Từ khoá đang tìm — ghi vào lịch sử khi người dùng mở 1 phim.
  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final registry = ref.watch(activeSourcesProvider);
    final spacing = ref.watch(settingsProvider.select((s) => s.gridSpacing));
    final labels = {for (final s in registry) s.id: s.label};
    final groups = <String, List<MovieLite>>{};
    for (final movie in movies) {
      groups.putIfAbsent(movie.source, () => []).add(movie);
    }

    // Dùng CustomScrollView + sliver thay vì lồng GridView trong ListView.
    // ScrollView lồng ScrollView khiến GridView nhận height vô hạn → viewport
    // không xác định được kích thước và không vẽ gì (trang chủ cũng làm vậy).
    return CustomScrollView(
      // Luôn cuộn được để RefreshIndicator bắt được kéo khi ít kết quả.
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        for (final entry in groups.entries) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Text(
                labels[entry.key] ?? entry.key,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(12),
            sliver: SliverGrid(
              gridDelegate: movieGridDelegate(spacing),
              delegate: SliverChildBuilderDelegate((context, index) {
                final movie = entry.value[index];
                return MovieCard(
                  movie: movie,
                  onTap: () {
                    // Mở phim từ kết quả = từ khoá hữu ích → ghi lịch sử.
                    ref.read(searchHistoryProvider.notifier).add(query);
                    context.push('/movie/${movie.slug}?source=${movie.source}');
                  },
                );
              }, childCount: entry.value.length),
            ),
          ),
        ],
      ],
    );
  }
}

/// Từ khoá tìm gần đây — hiện ngay trong tab khi ô tìm còn trống.
class _RecentSearches extends ConsumerWidget {
  const _RecentSearches({required this.onPick});

  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(searchHistoryProvider);
    if (history.isEmpty) {
      return const Center(child: Text('Nhập tên phim để tìm kiếm'));
    }

    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 4, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Tìm kiếm gần đây',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: 'Xóa lịch sử tìm kiếm',
                onPressed: () => _confirmClear(context, ref),
              ),
            ],
          ),
        ),
        for (final q in history)
          ListTile(
            dense: true,
            leading: Icon(
              Icons.history,
              size: 20,
              color: scheme.onSurfaceVariant,
            ),
            title: Text(q, maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: IconButton(
              icon: const Icon(Icons.close, size: 18),
              tooltip: 'Xóa mục này',
              onPressed: () =>
                  ref.read(searchHistoryProvider.notifier).remove(q),
            ),
            onTap: () => onPick(q),
          ),
      ],
    );
  }

  Future<void> _confirmClear(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa lịch sử tìm kiếm?'),
        content: const Text('Xóa toàn bộ từ khóa tìm gần đây?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      ref.read(searchHistoryProvider.notifier).clear();
    }
  }
}
