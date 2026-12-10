import 'dart:async';
import 'dart:convert';
import 'dart:io' show SocketException;

import 'package:http/http.dart' as http;

import '../models/capabilities.dart';
import '../models/news_filters.dart';
import '../models/news_page.dart';

/// Base URL of the ZERNEWS backend. Override at build time with
/// `--dart-define=ZERNEWS_API_URL=https://...`. The client never holds
/// provider credentials; those live on the server.
const String zernewsApiUrl = String.fromEnvironment(
  'ZERNEWS_API_URL',
  defaultValue: 'http://127.0.0.1:8010',
);

enum NewsErrorKind {
  offline,
  rateLimited,
  quotaExhausted,
  providerUnavailable,
  notConfigured,
  validation,
  unknown,
}

class NewsApiException implements Exception {
  const NewsApiException(
    this.kind,
    this.message, {
    this.statusCode,
    this.retryAfter,
  });

  final NewsErrorKind kind;

  /// Message from the backend when it sent one, otherwise a short default.
  final String message;
  final int? statusCode;
  final Duration? retryAfter;

  @override
  String toString() => 'NewsApiException($kind, $statusCode, $message)';
}

/// What the app needs from the backend. Controllers depend on this so tests
/// can supply a fake.
abstract class NewsApi {
  Future<NewsPage> search(
    String query, {
    NewsFilters filters = NewsFilters.none,
    int page = 1,
  });

  Future<NewsPage> top({NewsFilters filters = NewsFilters.none, int page = 1});

  Future<NewsPage> latest({
    NewsFilters filters = NewsFilters.none,
    int page = 1,
  });

  /// Publishers and provider capabilities. Cached in memory after success;
  /// pass [refresh] to reload.
  Future<Capabilities> sources({bool refresh = false});
}

class ZernewsApi implements NewsApi {
  ZernewsApi({
    http.Client? client,
    String? baseUrl,
    // The free Render plan sleeps when idle and can take close to a minute
    // to wake, so a shorter limit turns the first request into an error.
    this.timeout = const Duration(seconds: 60),
  }) : _client = client ?? http.Client(),
       _baseUrl = (baseUrl ?? zernewsApiUrl).replaceAll(RegExp(r'/+$'), '');

  final http.Client _client;
  final String _baseUrl;
  final Duration timeout;
  Future<Capabilities>? _capabilities;

  @override
  Future<NewsPage> search(
    String query, {
    NewsFilters filters = NewsFilters.none,
    int page = 1,
  }) async {
    final json = await _get('/api/news/search', {
      'q': query,
      ...filters.toQuery(forSearch: true),
      'page': '$page',
    });
    return NewsPage.fromJson(json);
  }

  @override
  Future<NewsPage> top({
    NewsFilters filters = NewsFilters.none,
    int page = 1,
  }) async {
    final json = await _get('/api/news/top', {
      ...filters.toQuery(),
      'page': '$page',
    });
    return NewsPage.fromJson(json);
  }

  @override
  Future<NewsPage> latest({
    NewsFilters filters = NewsFilters.none,
    int page = 1,
  }) async {
    final json = await _get('/api/news/latest', {
      ...filters.toQuery(),
      'page': '$page',
    });
    return NewsPage.fromJson(json);
  }

  @override
  Future<Capabilities> sources({bool refresh = false}) {
    if (refresh) _capabilities = null;
    final future = _capabilities ??= _get(
      '/api/news/sources',
      {},
    ).then(Capabilities.fromJson);
    // A failed load must not be cached.
    return future.catchError((Object e) {
      if (identical(_capabilities, future)) _capabilities = null;
      throw e;
    });
  }

  Future<Map<String, dynamic>> _get(
    String path,
    Map<String, String> query,
  ) async {
    final uri = Uri.parse(
      '$_baseUrl$path',
    ).replace(queryParameters: query.isEmpty ? null : query);
    final http.Response response;
    try {
      response = await _client
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(timeout);
    } on TimeoutException {
      throw const NewsApiException(
        NewsErrorKind.offline,
        'Koneksi terlalu lama.',
      );
    } on SocketException {
      throw const NewsApiException(
        NewsErrorKind.offline,
        'Tidak ada koneksi internet.',
      );
    } on http.ClientException {
      throw const NewsApiException(
        NewsErrorKind.offline,
        'Tidak bisa menghubungi server.',
      );
    }
    return parseResponse(response);
  }

  /// Turns an HTTP response into JSON or a typed [NewsApiException].
  static Map<String, dynamic> parseResponse(http.Response response) {
    Map<String, dynamic>? body;
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map) body = Map<String, dynamic>.from(decoded);
    } on FormatException {
      body = null;
    }

    final status = response.statusCode;
    if (status >= 200 && status < 300) {
      if (body == null) {
        throw NewsApiException(
          NewsErrorKind.unknown,
          'Respons server tidak valid.',
          statusCode: status,
        );
      }
      return body;
    }

    final error = body?['error'];
    final code = error is Map ? error['code']?.toString() : null;
    var message = error is Map ? error['message']?.toString() : null;
    // Laravel's own errors (throttle, validation) use a top-level message.
    message ??= body?['message']?.toString();
    final retryAfter = int.tryParse(response.headers['retry-after'] ?? '');
    final wait = retryAfter == null ? null : Duration(seconds: retryAfter);

    NewsErrorKind kind;
    switch (status) {
      case 429:
        kind = code == 'quota_exhausted'
            ? NewsErrorKind.quotaExhausted
            : NewsErrorKind.rateLimited;
      case 503:
        kind = code == 'not_configured'
            ? NewsErrorKind.notConfigured
            : NewsErrorKind.providerUnavailable;
      case 422:
        kind = NewsErrorKind.validation;
      default:
        kind = status >= 500
            ? NewsErrorKind.providerUnavailable
            : NewsErrorKind.unknown;
    }
    throw NewsApiException(
      kind,
      message ?? 'Permintaan gagal ($status).',
      statusCode: status,
      retryAfter: wait,
    );
  }
}
