import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';

import '../controllers/search_page_controller.dart';
import '../controllers/shell_controller.dart';
import '../models/news_filters.dart';
import '../theme/glass_surface.dart';
import '../theme/tokens.dart';
import '../utils/error_text.dart';
import '../utils/formatting.dart';
import '../widgets/article_row.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/freshness_badge.dart';
import '../widgets/inset_group.dart';
import '../widgets/pill.dart';
import '../widgets/pressable.dart';
import '../widgets/search_field.dart';
import '../widgets/search_filter_sheet.dart';
import '../widgets/section_header.dart';
import '../widgets/settings_sheet.dart';
import '../widgets/skeletons.dart';
import '../widgets/slow_load_notice.dart';
import '../widgets/state_view.dart';
import '../widgets/zer_nav_bar.dart';
import 'detail_page.dart';

/// Search and filter screen. Results come from the ZERNEWS API; every row
/// opens the detail page, which links to the original article.
class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  late final SearchPageController c = searchController();
  final ScrollController _scroll = ScrollController();
  final List<Worker> _workers = [];

  @override
  void initState() {
    super.initState();
    c.refreshSuggestions();
    _scroll.addListener(() {
      if (_scroll.hasClients &&
          _scroll.position.pixels > _scroll.position.maxScrollExtent - 600) {
        c.loadMore();
      }
    });
    if (Get.isRegistered<ShellController>()) {
      final shell = Get.find<ShellController>();
      _workers.add(
        ever<int>(shell.currentTab, (tab) {
          if (tab == ShellController.search) c.refreshSuggestions();
        }),
      );
      _workers.add(
        ever<int>(shell.searchFocusRequest, (_) {
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => c.focusNode.requestFocus(),
          );
        }),
      );
      if (shell.searchFocusRequest.value > 0) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => c.focusNode.requestFocus(),
        );
      }
    }
  }

  @override
  void dispose() {
    for (final w in _workers) {
      w.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _openFilters() async {
    c.focusNode.unfocus();
    final result = await showSearchFilterSheet(
      context,
      initial: c.filters.value,
      capabilities: c.capabilities.value,
      capabilitiesFailed: c.capabilitiesFailed.value,
      isSearch: c.query.length >= SearchPageController.minQueryLength,
      onRetryCapabilities: () => c.loadCapabilities(refresh: true),
    );
    if (result != null) c.applyFilters(result);
  }

  void _confirmClearHistory() {
    showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        message: const Text('Hapus semua riwayat pencarian di perangkat ini?'),
        actions: [
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () {
              Navigator.pop(ctx);
              c.clearRecent();
            },
            child: const Text('Hapus riwayat'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Batal'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.zer;
    return ColoredBox(
      color: t.background,
      child: CustomScrollView(
        controller: _scroll,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          const ZerSliverBar(title: 'Cari'),
          SliverPersistentHeader(
            pinned: true,
            delegate: _SearchHeaderDelegate(
              child: _header(context),
            ),
          ),
          SliverToBoxAdapter(child: Obx(() => _scope(context))),
          SliverToBoxAdapter(child: Obx(() => _body(context))),
          SliverToBoxAdapter(
            child: Obx(
              () => c.isLoadingMore.value
                  ? const Padding(
                      padding: EdgeInsets.all(Z.xl),
                      child: CupertinoActivityIndicator(),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(height: Z.tabBarClearance(context)),
          ),
        ],
      ),
    );
  }

  Widget _header(BuildContext context) {
    final t = context.zer;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Z.pageInset),
      child: Row(
        children: [
          Expanded(
            child: SearchField(
              controller: c.textController,
              focusNode: c.focusNode,
              height: Z.searchHeaderField,
              onChanged: c.onQueryChanged,
              onSubmitted: (_) => c.submit(),
            ),
          ),
          const SizedBox(width: Z.sm),
          Obx(() {
            final n = c.filters.value.activeCount;
            return Pressable(
              semanticLabel: n == 0 ? 'Filter' : 'Filter, $n aktif',
              onTap: _openFilters,
              child: SizedBox(
                width: Z.searchHeaderField,
                height: Z.searchHeaderField,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: Z.searchHeaderField,
                      height: Z.searchHeaderField,
                      decoration: BoxDecoration(
                        color: n > 0 ? t.accentFill : t.fill,
                        borderRadius: BorderRadius.circular(Z.rField),
                      ),
                      child: Icon(
                        CupertinoIcons.slider_horizontal_3,
                        color: n > 0 ? t.onAccent : t.secondaryLabel,
                      ),
                    ),
                    if (n > 0)
                      Positioned(
                        top: 2,
                        right: 2,
                        child: Container(
                          constraints: const BoxConstraints(
                            minWidth: 18,
                            minHeight: 18,
                          ),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: t.label,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '$n',
                            style: t.caption.copyWith(
                              color: t.background,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  /// Active filters as removable chips plus "Hapus filter".
  Widget _scope(BuildContext context) {
    final t = context.zer;
    final f = c.filters.value;
    if (!f.hasAny) return const SizedBox.shrink();
    final caps = c.capabilities.value;
    final chips = <(String, NewsFilters)>[
      if (f.country != null)
        (countryName(f.country!), f.copyWith(country: null)),
      if (f.language != null)
        (languageName(f.language!), f.copyWith(language: null)),
      if (f.category != null)
        (
          caps?.categories
                  .where((e) => e.key == f.category)
                  .map((e) => e.label)
                  .firstOrNull ??
              f.category!,
          f.copyWith(category: null),
        ),
      if (f.date != DateRangeFilter.any)
        (
          switch (f.date) {
            DateRangeFilter.last24h => '24 jam',
            DateRangeFilter.last7d => '7 hari',
            DateRangeFilter.last30d => '30 hari',
            _ => 'Rentang tanggal',
          },
          f.copyWith(date: DateRangeFilter.any, from: null, to: null),
        ),
      for (final d in f.domains)
        (
          caps?.publishers.where((p) => p.domain == d).map((p) => p.name).firstOrNull ?? d,
          f.copyWith(domains: [...f.domains]..remove(d)),
        ),
    ];
    return SizedBox(
      height: Z.minTouch,
      child: ListView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: Z.pageInset),
        children: [
          for (final chip in chips)
            Padding(
              padding: const EdgeInsets.only(right: Z.sm),
              child: Pill(
                label: chip.$1,
                selected: true,
                icon: CupertinoIcons.xmark,
                onTap: () => c.applyFilters(chip.$2),
              ),
            ),
          CupertinoButton(
            minimumSize: const Size(Z.minTouch, Z.minTouch),
            padding: const EdgeInsets.symmetric(horizontal: Z.sm),
            onPressed: c.clearFilters,
            child: Text(
              'Hapus filter',
              style: t.callout.copyWith(color: t.accent),
            ),
          ),
        ],
      ),
    );
  }

  Widget _body(BuildContext context) {
    final status = c.status.value;
    switch (status) {
      case SearchStatus.idle:
        return _idle(context);
      case SearchStatus.tooShort:
        return StateView.empty(
          icon: CupertinoIcons.text_cursor,
          title: 'Ketik sedikit lagi',
          message:
              'Masukkan minimal ${SearchPageController.minQueryLength} huruf '
              'untuk mulai mencari.',
        );
      case SearchStatus.typing:
      case SearchStatus.loading:
        if (c.results.isNotEmpty) {
          return Opacity(opacity: 0.5, child: _results(context));
        }
        return const Padding(
          padding: EdgeInsets.only(top: Z.sm),
          child: Column(children: [SlowLoadNotice(), RowsSkeleton(count: 4)]),
        );
      case SearchStatus.results:
        return _results(context);
      case SearchStatus.empty:
        return StateView.noResults(
          query: c.query,
          actionLabel: c.filters.value.hasAny ? 'Hapus filter' : null,
          onAction: c.filters.value.hasAny ? c.clearFilters : null,
        );
      case SearchStatus.error:
        final e = c.error.value;
        return StateView.error(
          kind: e?.kind,
          message: e == null ? 'Terjadi kesalahan. Coba lagi.' : describeNewsError(e),
          onRetry: c.submit,
        );
    }
  }

  Widget _results(BuildContext context) {
    final items = c.results.toList();
    final freshness = c.freshness.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (freshness != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Z.pageInset),
            child: FreshnessLine(freshness, resultCount: c.found.value),
          ),
        InsetGroup(
          children: [
            for (var i = 0; i < items.length; i++)
              FadeSlideIn(
                key: ValueKey(items[i].url),
                index: i,
                child: ArticleRow(
                  article: items[i],
                  showExcerpt: true,
                  onTap: () {
                    c.onResultOpened();
                    openArticleDetail(context, items[i]);
                  },
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _idle(BuildContext context) {
    final t = context.zer;
    final recent = c.recentSearches.toList();
    final topics = c.suggestions.toList();
    if (recent.isEmpty && topics.isEmpty) {
      return const StateView.empty(
        icon: CupertinoIcons.search,
        title: 'Cari berita',
        message:
            'Ketik topik, tokoh, atau penerbit. Saring menurut lokasi, bahasa, '
            'kategori, dan tanggal lewat tombol filter.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (recent.isNotEmpty) ...[
          const SizedBox(height: Z.sm),
          SectionHeader(
            'Pencarian terakhir',
            actionLabel: 'Hapus',
            onAction: _confirmClearHistory,
          ),
          InsetGroup(
            children: [
              for (final r in recent)
                Pressable(
                  onTap: () => c.useRecent(r),
                  child: Padding(
                    padding: const EdgeInsets.only(left: Z.lg),
                    child: Row(
                      children: [
                        Icon(
                          CupertinoIcons.clock,
                          size: 18,
                          color: t.secondaryLabel,
                        ),
                        const SizedBox(width: Z.md),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: Z.md,
                            ),
                            child: Text(
                              r,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.callout.copyWith(color: t.label),
                            ),
                          ),
                        ),
                        Semantics(
                          button: true,
                          label: 'Hapus "$r" dari riwayat',
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => c.removeRecent(r),
                            child: SizedBox(
                              width: Z.minTouch,
                              height: Z.minTouch,
                              child: Icon(
                                CupertinoIcons.xmark,
                                size: 16,
                                color: t.tertiaryLabel,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
        if (topics.isNotEmpty) ...[
          const SizedBox(height: Z.sectionGap),
          const SectionHeader('Topik dari berita terkini'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Z.pageInset),
            child: Wrap(
              spacing: Z.sm,
              children: [
                for (final topic in topics)
                  Pill(label: topic, onTap: () => c.useRecent(topic)),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Pinned glass header that holds the search field and the filter button.
class _SearchHeaderDelegate extends SliverPersistentHeaderDelegate {
  _SearchHeaderDelegate({required this.child});

  final Widget child;

  static const double _height = Z.searchHeaderField + Z.lg;

  @override
  double get minExtent => _height;
  @override
  double get maxExtent => _height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) {
    final t = context.zer;
    final content = Align(alignment: Alignment.center, child: child);
    if (!overlaps) return content;
    return GlassSurface(
      border: false,
      child: Stack(
        children: [
          content,
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(height: Z.hairline, color: t.separator),
          ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _SearchHeaderDelegate old) => true;
}
