import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../models/article.dart';
import '../models/news_filters.dart';
import '../models/news_page.dart';
import '../services/zernews_api.dart';
import 'news_controller.dart';

/// Regional sections served by `/api/news/latest?section=<key>`.
const List<({String key, String label})> nusantaraSections = [
  (key: 'indonesia', label: 'Kabar Indonesia'),
  (key: 'nusantara', label: 'Kabar Nusantara'),
  (key: 'asean', label: 'ASEAN'),
  (key: 'dunia', label: 'Dunia'),
  (key: 'internasional', label: 'Internasional'),
];

/// State of one section's list.
class SectionFeed {
  final articles = <Article>[].obs;
  final isLoading = false.obs;
  final isLoadingMore = false.obs;
  final hasMore = false.obs;
  final loaded = false.obs;
  final found = RxnInt();
  final freshness = Rxn<Freshness>();
  final error = Rxn<NewsApiException>();
  int page = 1;
}

/// Loads each section only when its tab is first opened.
class NusantaraController extends GetxController {
  NusantaraController({NewsApi? api})
    : _api = api ?? Get.find<NewsApi>();

  final NewsApi _api;
  final Map<String, SectionFeed> feeds = {
    for (final s in nusantaraSections) s.key: SectionFeed(),
  };

  /// Section keys that have made a request, for tests.
  final requested = <String>[];

  SectionFeed feed(String key) => feeds[key]!;

  /// First visit of a tab: load page 1 unless already loaded or loading.
  Future<void> ensureLoaded(String key) {
    final f = feed(key);
    if (f.loaded.value || f.isLoading.value) return Future.value();
    return refreshSection(key);
  }

  Future<void> refreshSection(String key) async {
    final f = feed(key);
    if (f.isLoading.value) return;
    f.isLoading(true);
    f.error.value = null;
    requested.add(key);
    try {
      final page = await _api.latest(filters: NewsFilters(section: key));
      f.page = 1;
      f.articles.assignAll(_unique(const [], page.articles));
      _markFavorites(f.articles);
      f.hasMore(page.hasMore);
      f.found.value = page.found;
      f.freshness.value = page.freshness;
      f.loaded(true);
    } catch (e) {
      debugPrint('NusantaraController[$key]: $e');
      f.error.value = e is NewsApiException
          ? e
          : const NewsApiException(NewsErrorKind.unknown, '');
    } finally {
      f.isLoading(false);
    }
  }

  Future<void> loadMore(String key) async {
    final f = feed(key);
    if (!f.hasMore.value || f.isLoadingMore.value || f.isLoading.value) return;
    f.isLoadingMore(true);
    try {
      final page = await _api.latest(
        filters: NewsFilters(section: key),
        page: f.page + 1,
      );
      f.page += 1;
      final fresh = _unique(f.articles, page.articles);
      _markFavorites(fresh);
      f.articles.addAll(fresh);
      f.hasMore(page.hasMore);
    } catch (e) {
      debugPrint('NusantaraController[$key] more: $e');
      f.error.value = e is NewsApiException
          ? e
          : const NewsApiException(NewsErrorKind.unknown, '');
    } finally {
      f.isLoadingMore(false);
    }
  }

  List<Article> _unique(List<Article> existing, List<Article> incoming) {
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
}
