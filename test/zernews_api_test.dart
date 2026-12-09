import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:zernews/models/news_filters.dart';
import 'package:zernews/services/zernews_api.dart';

// Synthetic responses; not real news.
http.Response _json(Object body, [int status = 200, Map<String, String>? h]) =>
    http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json', ...?h},
    );

Map<String, Object?> _okBody() => {
  'data': [
    {'id': '1', 'title': 'T', 'url': 'https://example.test/1'},
  ],
  'meta': {'page': 1, 'has_more': false, 'origin': 'live'},
};

ZernewsApi _api(MockClient client) =>
    ZernewsApi(client: client, baseUrl: 'http://api.test/');

Future<NewsApiException> _failure(Future<Object?> Function() call) async {
  try {
    await call();
  } on NewsApiException catch (e) {
    return e;
  }
  fail('expected NewsApiException');
}

void main() {
  test('search sends q, filters and page to /api/news/search', () async {
    late Uri seen;
    final api = _api(
      MockClient((req) async {
        seen = req.url;
        return _json(_okBody());
      }),
    );
    final page = await api.search(
      'jakarta',
      filters: const NewsFilters(country: 'id', sort: SortMode.relevance),
      page: 3,
    );
    expect(seen.path, '/api/news/search');
    expect(seen.queryParameters, {
      'q': 'jakarta',
      'country': 'id',
      'sort': 'relevance',
      'page': '3',
    });
    expect(page.articles, hasLength(1));
  });

  test('latest sends section; no credentials in the request', () async {
    late http.BaseRequest seen;
    final api = _api(
      MockClient((req) async {
        seen = req;
        return _json(_okBody());
      }),
    );
    await api.latest(filters: const NewsFilters(section: 'asean'));
    expect(seen.url.path, '/api/news/latest');
    expect(seen.url.queryParameters['section'], 'asean');
    expect(seen.headers.keys.map((k) => k.toLowerCase()),
        isNot(contains('authorization')));
    expect(seen.url.queryParameters.keys, isNot(contains('api_token')));
  });

  group('error mapping', () {
    Future<NewsApiException> failWith(http.Response r) =>
        _failure(() => _api(MockClient((_) async => r)).latest());

    test('429 rate_limited', () async {
      final e = await failWith(_json({
        'error': {'code': 'rate_limited', 'message': 'slow down'},
      }, 429, {'retry-after': '30'}));
      expect(e.kind, NewsErrorKind.rateLimited);
      expect(e.retryAfter, const Duration(seconds: 30));
      expect(e.message, 'slow down');
    });

    test('429 from Laravel throttle (no error code) is rateLimited', () async {
      final e = await failWith(_json({'message': 'Too Many Attempts.'}, 429));
      expect(e.kind, NewsErrorKind.rateLimited);
    });

    test('429 quota_exhausted is different from rate_limited', () async {
      final e = await failWith(_json({
        'error': {'code': 'quota_exhausted', 'message': 'quota'},
      }, 429));
      expect(e.kind, NewsErrorKind.quotaExhausted);
    });

    test('503 not_configured vs provider_unavailable', () async {
      final a = await failWith(_json({
        'error': {'code': 'not_configured', 'message': 'no provider'},
      }, 503));
      final b = await failWith(_json({
        'error': {'code': 'provider_unavailable', 'message': 'down'},
      }, 503));
      expect(a.kind, NewsErrorKind.notConfigured);
      expect(a.message, 'no provider');
      expect(b.kind, NewsErrorKind.providerUnavailable);
    });

    test('422 validation uses the Laravel message', () async {
      final e = await failWith(_json({
        'message': 'The q field must be at least 2 characters.',
        'errors': {'q': ['x']},
      }, 422));
      expect(e.kind, NewsErrorKind.validation);
      expect(e.message, contains('at least 2'));
    });

    test('non-JSON error body is unknown, not a crash', () async {
      final e = await failWith(http.Response('<html>oops</html>', 404));
      expect(e.kind, NewsErrorKind.unknown);
    });

    test('socket, client and timeout failures are offline', () async {
      for (final error in <Object>[
        const SocketException('no route'),
        http.ClientException('failed'),
      ]) {
        final e = await _failure(
          () => _api(MockClient((_) async => throw error)).latest(),
        );
        expect(e.kind, NewsErrorKind.offline, reason: '$error');
      }
      final slow = ZernewsApi(
        client: MockClient((_) => Completer<http.Response>().future),
        baseUrl: 'http://api.test',
        timeout: const Duration(milliseconds: 20),
      );
      expect((await _failure(slow.latest)).kind, NewsErrorKind.offline);
    });
  });

  test('sources is cached in memory after the first success', () async {
    var hits = 0;
    final api = _api(
      MockClient((_) async {
        hits++;
        return _json({'data': [], 'capabilities': {}});
      }),
    );
    await api.sources();
    await api.sources();
    expect(hits, 1);
    await api.sources(refresh: true);
    expect(hits, 2);
  });

  test('a failed sources call is not cached', () async {
    var fail = true;
    final api = _api(
      MockClient((_) async => fail
          ? throw http.ClientException('x')
          : _json({'data': [], 'capabilities': {}})),
    );
    await expectLater(api.sources(), throwsA(isA<NewsApiException>()));
    fail = false;
    expect(await api.sources(), isNotNull);
  });
}
