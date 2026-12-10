import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:zernews/models/article.dart';
import 'package:zernews/models/capabilities.dart';
import 'package:zernews/models/news_filters.dart';
import 'package:zernews/models/news_page.dart';
import 'package:zernews/utils/formatting.dart';
import 'package:zernews/utils/topics.dart';

import 'support/fakes.dart';

// Synthetic fixture shaped like the backend response; not real news.
const _fixture = '''
{
  "data": [
    {"id":"a1","title":"Full article","excerpt":"Short summary","url":"https://example.test/a1",
     "image_url":"https://example.test/a1.jpg","publisher":{"name":"Test Wire","domain":"wire.example.test"},
     "author":"A. Writer","country":"id","language":"id","published_at":"2026-12-08T16:48:09+00:00",
     "categories":["world"],"copyright":"Copyright Test","section":"asean","provider":"rss"},
    {"id":"a2","title":"Sparse article","excerpt":null,"url":"https://example.test/a2",
     "image_url":null,"publisher":{"name":null,"domain":"wire.example.test"},
     "author":null,"country":null,"language":null,"published_at":null,
     "categories":[],"copyright":null,"section":null,"provider":"rss"},
    {"id":"a3","title":"","url":"https://example.test/a3"},
    {"id":"a4","title":"No link","url":""}
  ],
  "meta": {"provider":"rss","page":2,"per_page":20,"returned":2,"found":null,"has_more":true,
           "fetched_at":"2026-12-09T07:15:54+00:00","origin":"fallback","stale":false,
           "notice":"Test notice"}
}
''';

void main() {
  group('NewsPage.fromJson', () {
    final page = NewsPage.fromJson(
      jsonDecode(_fixture) as Map<String, dynamic>,
    );

    test('maps the full article', () {
      final a = page.articles.first;
      expect(a.id, 'a1');
      expect(a.publisherName, 'Test Wire');
      expect(a.imageUrl, 'https://example.test/a1.jpg');
      expect(a.publishedAt, DateTime.utc(2026, 12, 8, 16, 48, 9));
      expect(a.copyright, 'Copyright Test');
    });

    test('keeps missing fields null instead of inventing them', () {
      final a = page.articles[1];
      expect(a.imageUrl, isNull);
      expect(a.excerpt, isNull);
      expect(a.publishedAt, isNull);
      expect(a.publisher?.name, isNull);
      // Falls back to the domain, never to a made-up name.
      expect(a.publisherName, 'wire.example.test');
    });

    test('drops items without a title or link', () {
      expect(page.articles.map((a) => a.id), ['a1', 'a2']);
    });

    test('reads meta: has_more, null found, freshness', () {
      expect(page.page, 2);
      expect(page.hasMore, isTrue);
      expect(page.found, isNull);
      expect(page.notice, 'Test notice');
      expect(page.freshness.kind, FreshnessKind.fallback);
      expect(page.fetchedAt, isNotNull);
    });

    test('origin and stale map to freshness kinds', () {
      FreshnessKind kind(String origin, {bool stale = false}) => NewsPage(
        articles: const [],
        page: 1,
        hasMore: false,
        origin: origin,
        stale: stale,
      ).freshness.kind;
      expect(kind('live'), FreshnessKind.live);
      expect(kind('cache'), FreshnessKind.cache);
      expect(kind('stale_cache'), FreshnessKind.saved);
      expect(kind('cache', stale: true), FreshnessKind.saved);
    });
  });

  group('Article storage compatibility', () {
    test('reads the old NewsAPI shape used by stored favorites', () {
      final a = Article.fromJson({
        'title': 'Old favorite',
        'description': 'old desc',
        'url': 'https://example.test/old',
        'urlToImage': 'https://example.test/old.png',
        'publishedAt': '2025-01-02T03:04:05Z',
        'source': {'id': null, 'name': 'Old Source'},
        'author': 'Someone',
        'content': 'truncated [+100 chars]',
      });
      expect(a.title, 'Old favorite');
      expect(a.excerpt, 'old desc');
      expect(a.imageUrl, 'https://example.test/old.png');
      expect(a.publisherName, 'Old Source');
      expect(a.publishedAt, DateTime.utc(2025, 1, 2, 3, 4, 5));
      expect(a.id, 'https://example.test/old');
    });

    test('old placeholder source and empty date do not become fake data', () {
      final a = Article.fromJson({
        'title': 'T',
        'url': 'https://example.test/x',
        'publishedAt': '',
        'source': {'name': 'Unknown Source'},
      });
      expect(a.publisherName, isNull);
      expect(a.publishedAt, isNull);
    });

    test('toJson round-trips in the new shape', () {
      final original = NewsPage.fromJson(
        jsonDecode(_fixture) as Map<String, dynamic>,
      ).articles.first;
      final copy = Article.fromJson(
        jsonDecode(jsonEncode(original.toJson())) as Map<String, dynamic>,
      );
      expect(copy.toJson(), original.toJson());
    });
  });

  group('NewsFilters', () {
    test('toQuery sends only set values', () {
      expect(NewsFilters.none.toQuery(), isEmpty);
      final q = const NewsFilters(
        country: 'id',
        date: DateRangeFilter.custom,
        sort: SortMode.relevance,
        domains: ['a.test', 'b.test'],
      ).copyWith(from: DateTime(2026, 12, 1), to: DateTime(2026, 12, 5));
      expect(q.toQuery(forSearch: true), {
        'country': 'id',
        'date': 'custom',
        'from': '2026-12-01',
        'to': '2026-12-05',
        'sort': 'relevance',
        'domains': 'a.test,b.test',
      });
      // relevance sort is for search only
      expect(q.toQuery().containsKey('sort'), isFalse);
    });

    test('copyWith can clear a value', () {
      final f = const NewsFilters(country: 'id').copyWith(country: null);
      expect(f.country, isNull);
      expect(f.hasAny, isFalse);
    });
  });

  group('Capabilities', () {
    test('without a global provider only Indonesia is enabled', () {
      final caps = fakeCapabilities();
      expect(caps.countryEnabled('id'), isTrue);
      expect(caps.countryEnabled('us'), isFalse);
      expect(caps.languageEnabled('en'), isFalse);
      expect(caps.languageEnabled('id'), isTrue);
      expect(caps.categoryEnabled('general'), isTrue);
      expect(caps.categoryEnabled('sports'), isFalse);
      expect(caps.relevanceSortEnabled, isFalse);
    });

    test('with the global provider its countries are enabled', () {
      final caps = fakeCapabilities(primaryConfigured: true);
      expect(caps.countryEnabled('us'), isTrue);
      expect(caps.countryEnabled('fr'), isFalse); // not in the list
      expect(caps.categoryEnabled('sports'), isTrue);
      expect(caps.relevanceSortEnabled, isTrue);
      expect(caps.publishers.single.domain, 'wire.example.test');
    });
  });

  group('formatting and topics', () {
    test('relativeTime returns null for a missing date', () {
      expect(relativeTime(null), isNull);
      final now = DateTime(2026, 12, 9, 12);
      expect(
        relativeTime(now.subtract(const Duration(minutes: 5)), now: now),
        '5 menit lalu',
      );
      expect(
        relativeTime(now.subtract(const Duration(hours: 3)), now: now),
        '3 jam lalu',
      );
    });

    // Synthetic headlines in wire-style sentence case (test data only).
    test('suggestTopics keeps names and drops verbs and job titles', () {
      final topics = suggestTopics([
        'Banjir rendam Jakarta Pusat sejak pagi',
        'Warga Jakarta Pusat siapkan perahu karet',
        'KPK periksa saksi kasus proyek di Jakarta',
        'Presiden Prabowo resmikan pabrik di Karawang',
        'Kemendag siapkan aturan impor kedelai',
      ]);

      // Repeated phrase wins and is not duplicated by its own words.
      expect(topics.first, 'Jakarta Pusat');
      expect(topics.where((t) => t == 'Jakarta'), isEmpty);
      // Acronym in first position still counts.
      expect(topics, contains('KPK'));
      expect(topics, containsAll(['Prabowo', 'Karawang']));
      // Sentence-initial words, verbs and job titles never qualify.
      for (final bad in [
        'Banjir',
        'siapkan',
        'Presiden',
        'Kemendag',
        'Warga',
      ]) {
        expect(topics, isNot(contains(bad)), reason: bad);
      }
    });

    // Synthetic headlines (test data only): a quote prefix restarts the
    // sentence, and press releases come in Title Case where every verb and
    // noun is capitalized.
    test('suggestTopics ignores words that are capitalized only by style', () {
      final topics = suggestTopics([
        'Polisi: Diingatkan warga Bandung waspada banjir',
        'BMKG: Warga diminta siaga cuaca ekstrem di Bandung',
        'Bank Contoh Gelar Program Promosi Akhir Tahun di Bandung',
        'Hotel Contoh Rayakan Ulang Tahun Bersama Warga Surabaya',
        'Banjir rendam Surabaya Utara sejak pagi',
      ]);

      expect(topics, containsAll(['Bandung', 'BMKG']));
      // A name confirmed by a sentence-case headline still counts when it
      // shows up in a Title Case one.
      expect(topics, contains('Surabaya'));
      for (final bad in [
        'Diingatkan',
        'Warga',
        'Gelar',
        'Program',
        'Promosi',
        'Rayakan',
        'Tahun',
        'Contoh',
      ]) {
        expect(topics, isNot(contains(bad)), reason: bad);
      }
    });

    // Synthetic headlines (test data only).
    test('suggestTopics keeps direction words only inside a name', () {
      final topics = suggestTopics([
        'Gempa guncang Sulawesi Selatan pagi ini',
        'Banjir di Kalimantan Selatan mulai surut',
        'Delegasi RI kunjungi Korea Selatan',
        'Panen raya di Jawa Tengah melimpah',
        'Harga cabai di Jawa Tengah turun',
      ]);

      expect(topics.first, 'Jawa Tengah');
      expect(topics, containsAll(['Sulawesi', 'Kalimantan', 'Korea']));
      expect(topics, isNot(contains('Selatan')));
      expect(topics, isNot(contains('Tengah')));
    });

    test('suggestTopics returns nothing for headlines without names', () {
      expect(suggestTopics(['cuaca cerah sepanjang hari', '']), isEmpty);
    });
  });
}
