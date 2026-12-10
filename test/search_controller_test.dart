import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:zernews/controllers/search_page_controller.dart';
import 'package:zernews/models/news_filters.dart';
import 'package:zernews/models/news_page.dart';
import 'package:zernews/services/zernews_api.dart';

import 'support/fakes.dart';

void main() {
  final harness = StorageHarness();
  late GetStorage box;
  late FakeNewsApi api;

  setUpAll(harness.setUpAll);
  tearDownAll(harness.dispose);

  setUp(() async {
    Get.testMode = true;
    await harness.init();
    box = await harness.newBox();
    api = FakeNewsApi();
  });
  tearDown(Get.reset);

  SearchPageController build({List<String>? titles}) => Get.put(
    SearchPageController(
      api: api,
      storage: box,
      debounce: const Duration(milliseconds: 30),
      headlineTitles: () => titles ?? const [],
    ),
  );

  Future<void> wait([int ms = 80]) =>
      Future<void>.delayed(Duration(milliseconds: ms));

  void type(SearchPageController c, String text) {
    c.textController.text = text;
    c.onQueryChanged(text);
  }

  test('typing quickly sends ONE request after the debounce', () async {
    final c = build();
    for (final t in ['ja', 'jak', 'jaka', 'jakar', 'jakarta']) {
      type(c, t);
      await wait(5);
    }
    expect(api.searchCalls, isEmpty);
    expect(c.status.value, SearchStatus.typing);

    await wait();
    expect(api.searchCalls.map((x) => x.q), ['jakarta']);
    expect(c.status.value, SearchStatus.results);
  });

  test('queries under 2 characters never hit the API', () async {
    final c = build();
    type(c, 'j');
    await wait();

    expect(api.calls, isEmpty);
    expect(c.status.value, SearchStatus.tooShort);

    type(c, '');
    expect(c.status.value, SearchStatus.idle);
  });

  test('submit skips the debounce and saves the search', () async {
    final c = build();
    type(c, 'banjir');
    c.submit();
    await wait(5);

    expect(api.searchCalls, hasLength(1));
    expect(c.recentSearches, ['banjir']);
    expect(box.read<List>('recent_searches'), ['banjir']);
  });

  test('an older, slower response never overwrites a newer one', () async {
    final slow = Completer<NewsPage>();
    api.onSearch = (q, _, _) =>
        q == 'first' ? slow.future : Future.value(fakePage(100, 2));
    final c = build();

    type(c, 'first');
    c.submit();
    await wait(5);
    type(c, 'second');
    c.submit();
    await wait(5);
    expect(c.results.map((a) => a.id), ['100', '101']);

    // The first request finally answers: it must be ignored.
    slow.complete(fakePage(0, 5));
    await wait(5);
    expect(c.results.map((a) => a.id), ['100', '101']);
    expect(c.status.value, SearchStatus.results);
  });

  test('an old response is also ignored when the query was cleared', () async {
    final slow = Completer<NewsPage>();
    api.onSearch = (_, _, _) => slow.future;
    final c = build();

    type(c, 'first');
    c.submit();
    await wait(5);
    c.clearQuery();
    slow.complete(fakePage(0, 5));
    await wait(5);

    expect(c.results, isEmpty);
    expect(c.status.value, SearchStatus.idle);
  });

  test('infinite scroll uses has_more and never duplicates', () async {
    api.onSearch = (_, _, page) async => page == 1
        ? fakePage(0, 3, hasMore: true)
        : fakePage(2, 3, page: 2, hasMore: false); // overlaps on id 2
    final c = build();
    type(c, 'flutter');
    c.submit();
    await wait(5);

    await c.loadMore();
    expect(c.results.map((a) => a.id), ['0', '1', '2', '3', '4']);
    expect(c.hasMore.value, isFalse);

    await c.loadMore();
    expect(api.searchCalls.map((x) => x.page), [1, 2]);
  });

  test('error kinds reach the UI state', () async {
    api.onSearch = (_, _, _) async =>
        throw const NewsApiException(NewsErrorKind.quotaExhausted, 'q');
    final c = build();
    type(c, 'flutter');
    c.submit();
    await wait(5);

    expect(c.status.value, SearchStatus.error);
    expect(c.error.value?.kind, NewsErrorKind.quotaExhausted);
  });

  test('no results gives the empty state', () async {
    api.onSearch = (_, _, _) async => fakePage(0, 0);
    final c = build();
    type(c, 'zzzz');
    c.submit();
    await wait(5);
    expect(c.status.value, SearchStatus.empty);
  });

  test('filters are sent; filter-only browsing uses latest', () async {
    final c = build();
    c.applyFilters(const NewsFilters(country: 'id'));
    await wait(5);
    expect(api.latestCalls.single.filters.country, 'id');
    expect(api.searchCalls, isEmpty);

    type(c, 'jakarta');
    c.submit();
    await wait(5);
    expect(api.searchCalls.single.filters.country, 'id');

    c.clearFilters();
    await wait(5);
    expect(api.searchCalls.last.filters, NewsFilters.none);
  });

  test(
    'recent searches: max 10, newest first, remove one, clear all',
    () async {
      final c = build();
      for (var i = 0; i < 12; i++) {
        type(c, 'query$i');
        c.submit();
        await wait(2);
      }
      expect(c.recentSearches, hasLength(10));
      expect(c.recentSearches.first, 'query11');

      c.removeRecent('query11');
      expect(c.recentSearches.first, 'query10');
      c.clearRecent();
      expect(c.recentSearches, isEmpty);
      expect(box.read<List>('recent_searches'), isNull);
    },
  );

  test(
    'capabilities load once and suggestions come from real titles',
    () async {
      final c = build(
        titles: ['Banjir Jakarta meluas', 'Warga Jakarta siaga banjir'],
      );
      await wait(5);

      expect(api.sourcesCalls, 1);
      expect(c.capabilities.value?.countryEnabled('us'), isFalse);
      // Names from the loaded headlines; the sentence-initial word is skipped.
      expect(c.suggestions, ['Jakarta']);
    },
  );

  test('suggestions skip stored or old headlines that search may not find', () {
    final now = DateTime(2026, 12, 10, 12);
    final articles = fakePage(0, 1).articles;
    final titles = articles.map((a) => a.title).toList();

    Freshness fresh(FreshnessKind kind, Duration age) =>
        Freshness(kind: kind, fetchedAt: now.subtract(age));

    expect(suggestionTitles(articles, null, now: now), isEmpty);
    expect(
      suggestionTitles(
        articles,
        fresh(FreshnessKind.saved, const Duration(minutes: 1)),
        now: now,
      ),
      isEmpty,
    );
    expect(
      suggestionTitles(
        articles,
        fresh(FreshnessKind.live, const Duration(hours: 1)),
        now: now,
      ),
      isEmpty,
    );
    for (final kind in [
      FreshnessKind.live,
      FreshnessKind.cache,
      FreshnessKind.fallback,
    ]) {
      expect(
        suggestionTitles(
          articles,
          fresh(kind, const Duration(minutes: 5)),
          now: now,
        ),
        titles,
        reason: kind.name,
      );
    }
  });

  test('history toggle off clears history and stops saving', () async {
    final c = build();
    type(c, 'banjir');
    c.submit();
    await wait(5);
    expect(c.recentSearches, ['banjir']);

    c.setSaveHistory(false);
    expect(c.recentSearches, isEmpty);
    expect(box.read<List>('recent_searches'), isNull);

    type(c, 'gempa');
    c.submit();
    await wait(5);
    expect(c.recentSearches, isEmpty);
    expect(api.searchCalls.last.q, 'gempa'); // search itself still works

    // The preference survives a new controller.
    Get.reset();
    Get.testMode = true;
    expect(build().saveHistory.value, isFalse);
  });
}
