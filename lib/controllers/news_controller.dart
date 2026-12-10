import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../models/article.dart';
import '../models/news_category.dart';
import '../models/news_filters.dart';
import '../models/news_page.dart';
import '../services/zernews_api.dart';
import '../utils/article_actions.dart';
import '../utils/error_text.dart';

/// Home feed, category browsing and favorites.
///
/// The home feed makes ONE request on open (`/latest`, cached by the
/// backend) and shows locally stored articles until it answers.
class NewsController extends GetxController {
  NewsController({NewsApi? api, GetStorage? storage})
    : _api = api ?? _defaultApi(),
      _storage = storage ?? GetStorage();

  static NewsApi _defaultApi() {
    if (Get.isRegistered<NewsApi>()) return Get.find<NewsApi>();
    final api = ZernewsApi();
    Get.put<NewsApi>(api, permanent: true);
    return api;
  }

  static const Duration cacheTtl = Duration(minutes: 20);
  static const String defaultCategory = 'general';

  static const _favoritesKey = 'favorite_articles';
  static const _lastFetchKey = 'last_fetch_time';
  static const _cachedArticlesKey = 'cached_articles';
  static const _cachedFetchedAtKey = 'cached_fetched_at';

  final NewsApi _api;
  final GetStorage _storage;

  /// Shared with other pages that need the same backend (search, regions).
  NewsApi get api => _api;

  // UI state
  final isLoading = false.obs;
  final isLoadingMore = false.obs;
  final isRefreshing = false.obs;
  final articles = <Article>[].obs;
  final topArticles = <Article>[].obs;
  final favoriteArticles = <Article>[].obs;
  final errorMessage = ''.obs;
  final hasError = false.obs;
  final errorKind = Rxn<NewsErrorKind>();
  final categories = <NewsCategory>[].obs;
  final selectedCategory = defaultCategory.obs;
  final currentPage = 1.obs;
  final hasMore = false.obs;
  final found = RxnInt();
  final lastFetchTime = DateTime.fromMillisecondsSinceEpoch(0).obs;

  /// Freshness of the list on screen (null before the first load).
  final freshness = Rxn<Freshness>();

  @override
  void onInit() {
    super.onInit();
    categories.assignAll(NewsCategory.getAllCategories());
    _loadFavorites();
    _loadLastFetchTime();
    _loadCachedArticles();

    if (articles.isEmpty || _isCacheStale) {
      fetchHeadlines();
    }
  }

  @override
  void onClose() {
    _saveFavorites();
    super.onClose();
  }

  // ---------------------------------------------------------------------------
  // Fetching
  // ---------------------------------------------------------------------------

  Future<void> fetchHeadlines({bool loadMore = false}) {
    if (!loadMore) selectedCategory(defaultCategory);
    return _loadPage(
      loadMore: loadMore,
      request: (page) => _api.latest(page: page),
      emptyMessage: 'Belum ada berita saat ini.',
      cacheResult: true,
    );
  }

  Future<void> fetchNewsByCategory(String category, {bool loadMore = false}) {
    if (category == defaultCategory) return fetchHeadlines(loadMore: loadMore);
    final previous = selectedCategory.value;
    if (!loadMore) selectedCategory(category);
    return _loadPage(
      loadMore: loadMore,
      request: (page) => _api.latest(
        filters: NewsFilters(category: category),
        page: page,
      ),
      emptyMessage: 'Belum ada berita untuk kategori ini.',
      onRejected: () => selectedCategory(previous),
    );
  }

  /// Loads the next page of whatever list is currently shown.
  Future<void> loadMoreArticles() {
    if (selectedCategory.value != defaultCategory) {
      return fetchNewsByCategory(selectedCategory.value, loadMore: true);
    }
    return fetchHeadlines(loadMore: true);
  }

  /// Reloads page 1 of whatever list is currently shown.
  Future<void> refreshNews({bool force = false}) async {
    if (isRefreshing.value && !force) return;
    isRefreshing(true);
    try {
      if (selectedCategory.value != defaultCategory) {
        await fetchNewsByCategory(selectedCategory.value);
      } else {
        await fetchHeadlines();
      }
    } finally {
      isRefreshing(false);
    }
  }

  /// Shared pagination flow for headlines and category.
  ///
  /// A fresh load (page 1) keeps the current list on screen until the new
  /// result arrives, so a failed refresh never wipes visible articles.
  Future<void> _loadPage({
    required bool loadMore,
    required Future<NewsPage> Function(int page) request,
    required String emptyMessage,
    bool cacheResult = false,
    void Function()? onRejected,
  }) async {
    if (loadMore) {
      if (!hasMore.value || isLoadingMore.value || isLoading.value) return;
      isLoadingMore(true);
    } else {
      if (isLoading.value) return;
      isLoading(true);
      errorMessage('');
      hasError(false);
      errorKind.value = null;
    }

    final page = loadMore ? currentPage.value + 1 : 1;

    try {
      final result = await request(page);
      _syncFavoriteFlags(result.articles);

      if (loadMore) {
        // Dedupe by id and by url across pages.
        final seenIds = articles.map((a) => a.id).toSet();
        final seenUrls = articles.map((a) => a.url).toSet();
        articles.addAll(
          result.articles.where(
            (a) => !seenIds.contains(a.id) && seenUrls.add(a.url),
          ),
        );
      } else {
        articles.assignAll(_dedupe(result.articles));
        freshness.value = result.freshness;
        found.value = result.found;
      }

      currentPage(page);
      hasMore(result.hasMore);
      _updateTopArticles();

      if (!loadMore) {
        if (result.articles.isEmpty) {
          errorMessage(emptyMessage);
          hasError(true);
        } else if (cacheResult) {
          _saveCache(result);
        }
      }
    } catch (e) {
      _handleError(e, loadMore: loadMore, onRejected: onRejected);
    } finally {
      if (loadMore) {
        isLoadingMore(false);
      } else {
        isLoading(false);
      }
    }
  }

  List<Article> _dedupe(List<Article> list) {
    final ids = <String>{};
    final urls = <String>{};
    return list
        .where((a) => !ids.contains(a.id) && urls.add(a.url) && ids.add(a.id))
        .toList();
  }

  void _handleError(
    Object error, {
    required bool loadMore,
    void Function()? onRejected,
  }) {
    final message = describeNewsError(error);
    debugPrint('NewsController: request failed: $error');
    errorKind.value = error is NewsApiException ? error.kind : null;

    // A failed next page leaves the loaded list valid: only tell the user.
    if (loadMore) {
      showAppMessage(message, isError: true);
      return;
    }

    // The requested category cannot be served: keep what was on screen.
    if (error is NewsApiException &&
        (error.kind == NewsErrorKind.notConfigured ||
            error.kind == NewsErrorKind.validation) &&
        onRejected != null) {
      onRejected();
      errorKind.value = null;
      showAppMessage(message, isError: true);
      return;
    }

    if (articles.isEmpty) _loadCachedArticles();

    if (articles.isNotEmpty) {
      errorMessage('Menampilkan berita tersimpan. $message');
      showAppMessage(message, isError: true);
    } else {
      errorMessage(message);
      hasError(true);
    }
  }

  void _updateTopArticles() {
    topArticles.assignAll(articles.where((a) => a.imageUrl != null).take(8));
  }

  // ---------------------------------------------------------------------------
  // Favorites
  // ---------------------------------------------------------------------------

  bool isFavorite(Article article) =>
      favoriteArticles.any((item) => item.url == article.url);

  void toggleFavorite(Article article) {
    if (isFavorite(article)) {
      removeFromFavorites(article);
    } else {
      addToFavorites(article);
    }
  }

  void addToFavorites(Article article) {
    if (isFavorite(article)) return;
    favoriteArticles.add(article.copyWith(isFavorite: true));
    _setFavoriteFlag(article, true);
    _saveFavorites();
    showAppMessage('Disimpan');
  }

  /// Removes at once and offers "Urungkan" instead of asking first: a
  /// common, undoable action gets undo, not an alert (HIG alerts.md).
  void removeFromFavorites(Article article) {
    final index = favoriteArticles.indexWhere((i) => i.url == article.url);
    if (index < 0) return;
    final removed = favoriteArticles.removeAt(index);
    _setFavoriteFlag(article, false);
    _saveFavorites();
    showAppMessage(
      'Dihapus dari Disimpan',
      actionLabel: 'Urungkan',
      onAction: () => _restoreFavorites([removed], at: index),
    );
  }

  void clearAllFavorites() {
    if (favoriteArticles.isEmpty) return;
    final removed = favoriteArticles.toList();
    favoriteArticles.clear();
    for (final article in articles) {
      article.isFavorite(false);
    }
    _saveFavorites();
    update(); // GetBuilder<NewsController> widgets do not watch Rx values.
    showAppMessage(
      'Semua berita tersimpan dihapus',
      actionLabel: 'Urungkan',
      onAction: () => _restoreFavorites(removed, at: 0),
    );
  }

  void _restoreFavorites(List<Article> items, {required int at}) {
    final missing = items.where((a) => !isFavorite(a)).toList();
    if (missing.isEmpty) return;
    favoriteArticles.insertAll(
      at.clamp(0, favoriteArticles.length),
      missing.map((a) => a.copyWith(isFavorite: true)),
    );
    for (final a in missing) {
      _setFavoriteFlag(a, true);
    }
    _saveFavorites();
  }

  void _setFavoriteFlag(Article article, bool value) {
    article.isFavorite(value);
    articles.firstWhereOrNull((a) => a.url == article.url)?.isFavorite(value);
    update(); // GetBuilder<NewsController> widgets do not watch Rx values.
  }

  void _syncFavoriteFlags(Iterable<Article> list) {
    for (final article in list) {
      article.isFavorite(isFavorite(article));
    }
  }

  // ---------------------------------------------------------------------------
  // Storage
  // ---------------------------------------------------------------------------

  bool get _isCacheStale =>
      DateTime.now().difference(lastFetchTime.value) > cacheTtl;

  /// Reads stored articles in either the current or the old NewsAPI shape.
  List<Article> _readArticles(String key) {
    final stored = _storage.read<List>(key);
    if (stored == null) return [];
    return stored
        .map((item) => Article.fromJson(Map<String, dynamic>.from(item)))
        .where((article) => article.title.isNotEmpty && article.url.isNotEmpty)
        .toList();
  }

  void _loadFavorites() {
    try {
      favoriteArticles.assignAll(_readArticles(_favoritesKey));
      _syncFavoriteFlags(favoriteArticles);
    } catch (e) {
      debugPrint('NewsController: cannot read favorites: $e');
    }
  }

  void _saveFavorites() {
    _storage.write(
      _favoritesKey,
      favoriteArticles.map((a) => a.toJson()).toList(),
    );
  }

  void _loadCachedArticles() {
    try {
      final cached = _readArticles(_cachedArticlesKey);
      if (cached.isEmpty) return;
      _syncFavoriteFlags(cached);
      articles.assignAll(cached);
      hasMore(false);
      freshness.value = Freshness(
        kind: FreshnessKind.saved,
        fetchedAt: DateTime.tryParse(
          _storage.read<String>(_cachedFetchedAtKey) ?? '',
        ),
      );
      _updateTopArticles();
    } catch (e) {
      debugPrint('NewsController: cannot read cached articles: $e');
      _storage.remove(_cachedArticlesKey);
    }
  }

  /// Stores page 1 of the home feed for offline use.
  void _saveCache(NewsPage result) {
    _storage.write(
      _cachedArticlesKey,
      articles.map((a) => a.toJson()).toList(),
    );
    final fetchedAt = result.fetchedAt ?? DateTime.now();
    _storage.write(_cachedFetchedAtKey, fetchedAt.toIso8601String());
    final now = DateTime.now();
    _storage.write(_lastFetchKey, now.toIso8601String());
    lastFetchTime(now);
  }

  void _loadLastFetchTime() {
    final stored = DateTime.tryParse(
      _storage.read<String>(_lastFetchKey) ?? '',
    );
    if (stored != null) lastFetchTime(stored);
  }
}
