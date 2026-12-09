import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_storage/get_storage.dart';
import 'package:zernews/models/article.dart';
import 'package:zernews/models/capabilities.dart';
import 'package:zernews/models/news_filters.dart';
import 'package:zernews/models/news_page.dart';
import 'package:zernews/services/zernews_api.dart';

// All data in these tests is SYNTHETIC test data, not real news.

Article fakeArticle(String id, {String? image, String? title}) => Article(
  id: id,
  title: title ?? 'Test headline $id',
  url: 'https://example.test/$id',
  imageUrl: image,
  publisher: const Publisher(name: 'Test Publisher', domain: 'example.test'),
);

NewsPage fakePage(
  int start,
  int count, {
  int page = 1,
  bool hasMore = false,
  String origin = 'live',
}) => NewsPage(
  articles: List.generate(count, (i) => fakeArticle('${start + i}')),
  page: page,
  hasMore: hasMore,
  origin: origin,
);

/// Scriptable [NewsApi]. Each call records its arguments and awaits the
/// handler, which may delay (to test out-of-order answers) or throw.
class FakeNewsApi implements NewsApi {
  final calls = <String>[];
  final searchCalls = <({String q, NewsFilters filters, int page})>[];
  final latestCalls = <({NewsFilters filters, int page})>[];

  Future<NewsPage> Function(String q, NewsFilters f, int page)? onSearch;
  Future<NewsPage> Function(NewsFilters f, int page)? onLatest;
  Capabilities? capabilities;
  int sourcesCalls = 0;

  @override
  Future<NewsPage> search(
    String query, {
    NewsFilters filters = NewsFilters.none,
    int page = 1,
  }) {
    calls.add('search');
    searchCalls.add((q: query, filters: filters, page: page));
    return onSearch?.call(query, filters, page) ??
        Future.value(fakePage(0, 1));
  }

  @override
  Future<NewsPage> latest({
    NewsFilters filters = NewsFilters.none,
    int page = 1,
  }) {
    calls.add('latest');
    latestCalls.add((filters: filters, page: page));
    return onLatest?.call(filters, page) ?? Future.value(fakePage(0, 1));
  }

  @override
  Future<NewsPage> top({NewsFilters filters = NewsFilters.none, int page = 1}) {
    calls.add('top');
    return Future.value(fakePage(0, 1));
  }

  @override
  Future<Capabilities> sources({bool refresh = false}) async {
    sourcesCalls++;
    return capabilities ?? fakeCapabilities();
  }
}

Capabilities fakeCapabilities({bool primaryConfigured = false}) =>
    Capabilities.fromJson({
      'data': [
        {'name': 'Test Wire', 'domain': 'wire.example.test'},
      ],
      'capabilities': {
        'primary': {
          'configured': primaryConfigured,
          'countries': ['us', 'id', 'jp'],
          'languages': ['en', 'id'],
        },
        'rss': {
          'countries': ['id'],
          'languages': ['id'],
          'sections': [
            {'key': 'indonesia', 'label': 'Kabar Indonesia'},
          ],
        },
        'categories': [
          {'key': 'general', 'label': 'General', 'providers': ['rss']},
          {
            'key': 'sports',
            'label': 'Sports',
            'providers': primaryConfigured ? ['thenewsapi'] : <String>[],
          },
        ],
      },
    });

/// Points GetStorage at a temp dir and hands out a fresh box per test.
class StorageHarness {
  late Directory _dir;
  var _n = 0;

  void setUpAll() {
    TestWidgetsFlutterBinding.ensureInitialized();
    TestWidgetsFlutterBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => _dir.path,
        );
  }

  Future<void> init() async {
    _dir = await Directory.systemTemp.createTemp('zernews_test');
  }

  Future<GetStorage> newBox() async {
    final name = 'box${_n++}';
    await GetStorage.init(name);
    return GetStorage(name);
  }

  void dispose() =>
      _dir.delete(recursive: true).catchError((_) => _dir);
}
