import 'article.dart';

/// How trustworthy/fresh a list of articles is, for the freshness badge.
enum FreshnessKind { live, cache, fallback, saved }

/// Freshness information shown next to a list of articles.
class Freshness {
  const Freshness({
    required this.kind,
    this.notice,
    this.fetchedAt,
  });

  final FreshnessKind kind;
  final String? notice;
  final DateTime? fetchedAt;
}

/// One page of articles plus the API's `meta` block.
class NewsPage {
  const NewsPage({
    required this.articles,
    required this.page,
    required this.hasMore,
    this.found,
    this.origin = 'live',
    this.stale = false,
    this.notice,
    this.fetchedAt,
  });

  final List<Article> articles;
  final int page;

  /// From `meta.has_more`. The only signal for "load another page".
  final bool hasMore;

  /// Total matches, only when the provider reports one.
  final int? found;

  /// `live`, `cache`, `stale_cache` or `fallback`.
  final String origin;
  final bool stale;
  final String? notice;
  final DateTime? fetchedAt;

  Freshness get freshness {
    final FreshnessKind kind;
    if (origin == 'fallback') {
      kind = FreshnessKind.fallback;
    } else if (origin == 'stale_cache' || stale) {
      kind = FreshnessKind.saved;
    } else if (origin == 'cache') {
      kind = FreshnessKind.cache;
    } else {
      kind = FreshnessKind.live;
    }
    return Freshness(kind: kind, notice: notice, fetchedAt: fetchedAt);
  }

  factory NewsPage.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    final meta = json['meta'] is Map
        ? Map<String, dynamic>.from(json['meta'] as Map)
        : <String, dynamic>{};
    final articles = <Article>[];
    if (data is List) {
      for (final item in data) {
        if (item is! Map) continue;
        final article = Article.fromJson(Map<String, dynamic>.from(item));
        // An article without a title or link cannot be shown or opened.
        if (article.title.isEmpty || article.url.isEmpty) continue;
        articles.add(article);
      }
    }
    final notice = meta['notice']?.toString().trim();
    return NewsPage(
      articles: articles,
      page: _int(meta['page']) ?? 1,
      hasMore: meta['has_more'] == true,
      found: _int(meta['found']),
      origin: meta['origin']?.toString() ?? 'live',
      stale: meta['stale'] == true,
      notice: notice == null || notice.isEmpty ? null : notice,
      fetchedAt: DateTime.tryParse(meta['fetched_at']?.toString() ?? ''),
    );
  }

  static int? _int(Object? v) => v is num ? v.toInt() : int.tryParse('$v');
}
