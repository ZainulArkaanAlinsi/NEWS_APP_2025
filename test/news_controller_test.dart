import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:zernews/controllers/news_controller.dart';
import 'package:zernews/models/news_filters.dart';
import 'package:zernews/models/news_page.dart';
import 'package:zernews/services/zernews_api.dart';
import 'package:zernews/utils/article_actions.dart';

import 'support/fakes.dart';

void main() {
  final harness = StorageHarness();
  late GetStorage box;
  late FakeNewsApi api;

  setUpAll(() {
    harness.setUpAll();
  });
  tearDownAll(harness.dispose);

  setUp(() async {
    Get.testMode = true;
    await harness.init();
    box = await harness.newBox();
    api = FakeNewsApi();
  });
  tearDown(Get.reset);

  NewsController build() =>
      Get.put(NewsController(api: api, storage: box));

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test('opening the home feed makes exactly one request', () async {
    api.onLatest = (_, _) async => fakePage(0, 3);
    final c = build();
    await settle();

    expect(api.calls, ['latest']);
    expect(c.articles, hasLength(3));
    expect(c.hasError.value, isFalse);
    expect(c.freshness.value?.kind, FreshnessKind.live);
  });

  test('fresh local cache is shown without any request', () async {
    box.write('cached_articles',
        [fakeArticle('c1'), fakeArticle('c2')].map((a) => a.toJson()).toList());
    box.write('last_fetch_time', DateTime.now().toIso8601String());

    final c = build();
    await settle();

    expect(api.calls, isEmpty);
    expect(c.articles, hasLength(2));
    expect(c.freshness.value?.kind, FreshnessKind.saved);
  });

  test('pagination follows meta.has_more, not the page length', () async {
    // Page 1 is SHORT (3 items) but has_more is true: must still load more.
    api.onLatest = (_, page) async => page == 1
        ? fakePage(0, 3, hasMore: true)
        : fakePage(3, 2, page: 2, hasMore: false);
    final c = build();
    await settle();
    expect(c.hasMore.value, isTrue);

    await c.loadMoreArticles();
    expect(api.latestCalls.map((x) => x.page), [1, 2]);
    expect(c.articles, hasLength(5));
    expect(c.hasMore.value, isFalse);

    // has_more false: no further request.
    await c.loadMoreArticles();
    expect(api.latestCalls, hasLength(2));
  });

  test('a full page with has_more=false does not request another page', () async {
    api.onLatest = (_, _) async => fakePage(0, 20, hasMore: false);
    final c = build();
    await settle();

    await c.loadMoreArticles();
    expect(api.latestCalls, hasLength(1));
    expect(c.hasMore.value, isFalse);
  });

  test('next page drops duplicates by id and by url', () async {
    api.onLatest = (_, page) async => page == 1
        ? fakePage(0, 3, hasMore: true)
        : NewsPage(
            articles: [
              fakeArticle('2'), // same id and url as an existing article
              fakeArticle('other-id').copyWith(), // new
            ],
            page: 2,
            hasMore: false,
          );
    final c = build();
    await settle();
    await c.loadMoreArticles();

    expect(c.articles.map((a) => a.id), ['0', '1', '2', 'other-id']);
  });

  test('category change sends the category filter', () async {
    api.onLatest = (_, _) async => fakePage(0, 2);
    final c = build();
    await settle();

    await c.fetchNewsByCategory('world');
    expect(api.latestCalls.last.filters, const NewsFilters(category: 'world'));
    expect(c.selectedCategory.value, 'world');
  });

  test('a category the backend cannot serve reverts and keeps the list',
      () async {
    api.onLatest = (f, _) async => f.category == null
        ? fakePage(0, 2)
        : throw const NewsApiException(
            NewsErrorKind.notConfigured, 'Global news provider is not configured.');
    final c = build();
    await settle();

    await c.fetchNewsByCategory('sports');

    expect(c.selectedCategory.value, 'general');
    expect(c.articles, hasLength(2));
    expect(c.hasError.value, isFalse);
  });

  test('failed next page keeps the list and the page number', () async {
    api.onLatest = (_, page) async => page == 1
        ? fakePage(0, 3, hasMore: true)
        : throw const NewsApiException(NewsErrorKind.offline, 'x');
    final c = build();
    await settle();

    await c.loadMoreArticles();

    expect(c.articles, hasLength(3));
    expect(c.currentPage.value, 1);
    expect(c.hasError.value, isFalse);
  });

  test('failed refresh keeps the articles already shown', () async {
    api.onLatest = (_, _) async => fakePage(0, 3);
    final c = build();
    await settle();
    api.onLatest = (_, _) async =>
        throw const NewsApiException(NewsErrorKind.providerUnavailable, 'down');

    await c.refreshNews();

    expect(c.articles, hasLength(3));
    expect(c.hasError.value, isFalse);
    expect(c.errorMessage.value, contains('tidak tersedia'));
  });

  test('first load failing with no cache shows the error kind', () async {
    api.onLatest = (_, _) async =>
        throw const NewsApiException(NewsErrorKind.rateLimited, 'wait');
    final c = build();
    await settle();

    expect(c.articles, isEmpty);
    expect(c.hasError.value, isTrue);
    expect(c.errorKind.value, NewsErrorKind.rateLimited);
  });

  test('favorites toggle, sync flags, and persist', () async {
    api.onLatest = (_, _) async => fakePage(0, 2);
    final c = build();
    await settle();
    final first = c.articles.first;

    c.toggleFavorite(first);
    expect(c.isFavorite(first), isTrue);
    expect(first.isFavorite.value, isTrue);
    expect(box.read<List>('favorite_articles'), hasLength(1));

    c.toggleFavorite(first);
    expect(c.isFavorite(first), isFalse);
    expect(box.read<List>('favorite_articles'), isEmpty);
  });

  test('removing a favorite offers undo that restores its place', () async {
    api.onLatest = (_, _) async => fakePage(0, 3);
    final c = build();
    await settle();
    final [a, b, d] = c.articles.toList();
    c.addToFavorites(a);
    c.addToFavorites(b);
    c.addToFavorites(d);

    c.removeFromFavorites(b);
    expect(c.favoriteArticles.map((x) => x.url), [a.url, d.url]);
    final toast = toastNotifier.value!;
    expect(toast.actionLabel, 'Urungkan');

    toast.onAction!();
    expect(c.favoriteArticles.map((x) => x.url), [a.url, b.url, d.url]);
    expect(b.isFavorite.value, isTrue);
    expect(box.read<List>('favorite_articles'), hasLength(3));
  });

  test('clearing all favorites can be undone', () async {
    api.onLatest = (_, _) async => fakePage(0, 2);
    final c = build();
    await settle();
    for (final a in c.articles) {
      c.addToFavorites(a);
    }

    c.clearAllFavorites();
    expect(c.favoriteArticles, isEmpty);

    toastNotifier.value!.onAction!();
    expect(c.favoriteArticles, hasLength(2));
    expect(c.articles.every((a) => a.isFavorite.value), isTrue);
    expect(box.read<List>('favorite_articles'), hasLength(2));
  });

  test('favorites saved by the old app version still load', () async {
    box.write('favorite_articles', [
      {
        'title': 'Old favorite',
        'description': 'desc',
        'url': 'https://example.test/old',
        'urlToImage': null,
        'publishedAt': '2025-01-02T03:04:05Z',
        'source': {'id': null, 'name': 'Old Source'},
        'author': null,
        'content': null,
      },
    ]);
    api.onLatest = (_, _) async => fakePage(0, 1);
    final c = build();
    await settle();

    expect(c.favoriteArticles, hasLength(1));
    expect(c.favoriteArticles.first.publisherName, 'Old Source');
    expect(c.isFavorite(c.favoriteArticles.first), isTrue);
  });
}
