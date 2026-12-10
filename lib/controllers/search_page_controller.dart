import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../models/article.dart';
import '../models/capabilities.dart';
import '../models/news_filters.dart';
import '../models/news_page.dart';
import '../services/zernews_api.dart';
import '../utils/topics.dart';
import 'news_controller.dart';

enum SearchStatus { idle, tooShort, typing, loading, results, empty, error }

/// Search + filter screen state.
///
/// Requests are debounced, need at least [minQueryLength] characters, and
/// only the most recent request may update the screen (a slow, older answer
/// is ignored).
class SearchPageController extends GetxController {
  SearchPageController({
    NewsApi? api,
    GetStorage? storage,
    this.debounce = const Duration(milliseconds: 500),
    List<String> Function()? headlineTitles,
  }) : _api = api ?? Get.find<NewsApi>(),
       _storage = storage ?? GetStorage(),
       _headlineTitles = headlineTitles;

  static const int minQueryLength = 2;
  static const int maxRecent = 10;
  static const _recentKey = 'recent_searches';
  static const _saveHistoryKey = 'save_search_history';

  final NewsApi _api;
  final GetStorage _storage;
  final Duration debounce;
  final List<String> Function()? _headlineTitles;

  final TextEditingController textController = TextEditingController();
  final FocusNode focusNode = FocusNode();

  final status = SearchStatus.idle.obs;
  final filters = NewsFilters.none.obs;
  final results = <Article>[].obs;
  final isLoadingMore = false.obs;
  final hasMore = false.obs;
  final found = RxnInt();
  final freshness = Rxn<Freshness>();
  final error = Rxn<NewsApiException>();
  final recentSearches = <String>[].obs;

  /// User preference: keep a local list of past searches (default on).
  final saveHistory = true.obs;
  final suggestions = <String>[].obs;
  final capabilities = Rxn<Capabilities>();
  final capabilitiesFailed = false.obs;
  final capabilitiesLoading = false.obs;

  Timer? _timer;
  int _seq = 0;
  int _page = 1;

  String get query => textController.text.trim();
  bool get _canSearch => query.length >= minQueryLength;
  bool get _canBrowse => query.isEmpty && filters.value.hasAny;

  @override
  void onInit() {
    super.onInit();
    saveHistory(_storage.read<bool>(_saveHistoryKey) ?? true);
    _loadRecent();
    refreshSuggestions();
    loadCapabilities();
  }

  @override
  void onClose() {
    _timer?.cancel();
    textController.dispose();
    focusNode.dispose();
    super.onClose();
  }

  // ---------------------------------------------------------------------------
  // Capabilities
  // ---------------------------------------------------------------------------

  Future<void> loadCapabilities({bool refresh = false}) async {
    if (capabilitiesLoading.value) return;
    capabilitiesLoading(true);
    capabilitiesFailed(false);
    try {
      capabilities.value = await _api.sources(refresh: refresh);
    } catch (e) {
      debugPrint('SearchPageController: capabilities failed: $e');
      capabilitiesFailed(true);
    } finally {
      capabilitiesLoading(false);
    }
  }

  // ---------------------------------------------------------------------------
  // Query handling
  // ---------------------------------------------------------------------------

  void onQueryChanged(String _) {
    _timer?.cancel();
    if (_canSearch) {
      _invalidateInFlight();
      status(SearchStatus.typing);
      _timer = Timer(debounce, _run);
    } else if (_canBrowse) {
      _invalidateInFlight();
      status(SearchStatus.typing);
      _timer = Timer(debounce, _run);
    } else {
      _invalidateInFlight();
      _clearResults();
      status(query.isEmpty ? SearchStatus.idle : SearchStatus.tooShort);
    }
  }

  /// Enter key / search button: skip the debounce.
  void submit() {
    _timer?.cancel();
    if (!_canSearch && !_canBrowse) {
      onQueryChanged(query);
      return;
    }
    if (_canSearch) _saveRecent(query);
    focusNode.unfocus();
    _run();
  }

  void useRecent(String text) {
    textController.text = text;
    textController.selection = TextSelection.collapsed(offset: text.length);
    submit();
  }

  void clearQuery() {
    textController.clear();
    onQueryChanged('');
  }

  /// Called when the user opens a result: that search was useful.
  void onResultOpened() {
    if (_canSearch) _saveRecent(query);
  }

  void _invalidateInFlight() {
    _seq++;
    isLoadingMore(false);
  }

  void _clearResults() {
    results.clear();
    hasMore(false);
    found.value = null;
    freshness.value = null;
    error.value = null;
  }

  // ---------------------------------------------------------------------------
  // Filters
  // ---------------------------------------------------------------------------

  void applyFilters(NewsFilters next) {
    if (next == filters.value) return;
    filters(next);
    _timer?.cancel();
    if (_canSearch || _canBrowse) {
      _run();
    } else {
      _invalidateInFlight();
      _clearResults();
      status(query.isEmpty ? SearchStatus.idle : SearchStatus.tooShort);
    }
  }

  void clearFilters() => applyFilters(NewsFilters.none);

  // ---------------------------------------------------------------------------
  // Requests
  // ---------------------------------------------------------------------------

  Future<NewsPage> _fetch(int page) {
    return _canSearch
        ? _api.search(query, filters: filters.value, page: page)
        : _api.latest(filters: filters.value, page: page);
  }

  Future<void> _run() async {
    if (!_canSearch && !_canBrowse) return;
    final seq = ++_seq;
    isLoadingMore(false);
    status(SearchStatus.loading);
    error.value = null;
    try {
      final page = await _fetch(1);
      if (seq != _seq) return; // a newer request replaced this one
      _page = 1;
      results.assignAll(_dedupe(const [], page.articles));
      hasMore(page.hasMore);
      found.value = page.found;
      freshness.value = page.freshness;
      status(results.isEmpty ? SearchStatus.empty : SearchStatus.results);
      _markFavorites(results);
    } catch (e) {
      if (seq != _seq) return;
      debugPrint('SearchPageController: request failed: $e');
      _clearResults();
      error.value = e is NewsApiException
          ? e
          : const NewsApiException(NewsErrorKind.unknown, '');
      status(SearchStatus.error);
    }
  }

  Future<void> loadMore() async {
    if (status.value != SearchStatus.results ||
        !hasMore.value ||
        isLoadingMore.value) {
      return;
    }
    final seq = _seq;
    isLoadingMore(true);
    try {
      final page = await _fetch(_page + 1);
      if (seq != _seq) return;
      _page += 1;
      final fresh = _dedupe(results, page.articles);
      _markFavorites(fresh);
      results.addAll(fresh);
      hasMore(page.hasMore);
    } catch (e) {
      if (seq != _seq) return;
      debugPrint('SearchPageController: load more failed: $e');
      error.value = e is NewsApiException
          ? e
          : const NewsApiException(NewsErrorKind.unknown, '');
    } finally {
      if (seq == _seq) isLoadingMore(false);
    }
  }

  /// Articles in [incoming] not already in [existing], by id and url.
  List<Article> _dedupe(List<Article> existing, List<Article> incoming) {
    final ids = existing.map((a) => a.id).toSet();
    final urls = existing.map((a) => a.url).toSet();
    final out = <Article>[];
    for (final a in incoming) {
      if (ids.contains(a.id) || urls.contains(a.url)) continue;
      ids.add(a.id);
      urls.add(a.url);
      out.add(a);
    }
    return out;
  }

  void _markFavorites(Iterable<Article> list) {
    if (!Get.isRegistered<NewsController>()) return;
    final news = Get.find<NewsController>();
    for (final a in list) {
      a.isFavorite(news.isFavorite(a));
    }
  }

  // ---------------------------------------------------------------------------
  // Recent searches (stored on this device only)
  // ---------------------------------------------------------------------------

  void _loadRecent() {
    final stored = _storage.read<List>(_recentKey);
    recentSearches.assignAll(stored?.map((e) => e.toString()) ?? const []);
  }

  void _saveRecent(String text) {
    if (!saveHistory.value) return;
    recentSearches.removeWhere((e) => e.toLowerCase() == text.toLowerCase());
    recentSearches.insert(0, text);
    if (recentSearches.length > maxRecent) {
      recentSearches.removeRange(maxRecent, recentSearches.length);
    }
    _storage.write(_recentKey, recentSearches.toList());
  }

  /// Turning history off also deletes what was already stored.
  void setSaveHistory(bool value) {
    saveHistory(value);
    _storage.write(_saveHistoryKey, value);
    if (!value) clearRecent();
  }

  void removeRecent(String text) {
    recentSearches.remove(text);
    _storage.write(_recentKey, recentSearches.toList());
  }

  void clearRecent() {
    recentSearches.clear();
    _storage.remove(_recentKey);
  }

  // ---------------------------------------------------------------------------
  // Suggestions: frequent words in the headlines the app has loaded
  // ---------------------------------------------------------------------------

  void refreshSuggestions() {
    final titles =
        _headlineTitles?.call() ??
        (Get.isRegistered<NewsController>()
            ? suggestionTitles(
                Get.find<NewsController>().articles,
                Get.find<NewsController>().freshness.value,
              )
            : const <String>[]);
    suggestions.assignAll(suggestTopics(titles));
  }
}

/// Headline titles that topic chips may come from.
///
/// Search only reaches the articles the backend holds right now, so a topic
/// taken from an old list can lead to "Tidak ada hasil". Titles stored on the
/// device, or fetched longer than [NewsController.cacheTtl] ago, are skipped.
List<String> suggestionTitles(
  List<Article> articles,
  Freshness? freshness, {
  DateTime? now,
}) {
  if (freshness == null || freshness.kind == FreshnessKind.saved) {
    return const [];
  }
  final fetchedAt = freshness.fetchedAt;
  if (fetchedAt != null &&
      (now ?? DateTime.now()).difference(fetchedAt) > NewsController.cacheTtl) {
    return const [];
  }
  return articles.map((a) => a.title).toList();
}
