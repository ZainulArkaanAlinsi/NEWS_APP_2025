/// Publication window offered by the filter sheet.
enum DateRangeFilter { any, last24h, last7d, last30d, custom }

enum SortMode { latest, relevance }

/// Filters sent to the ZERNEWS API. Immutable; use [copyWith].
class NewsFilters {
  const NewsFilters({
    this.country,
    this.language,
    this.category,
    this.section,
    this.date = DateRangeFilter.any,
    this.from,
    this.to,
    this.sort = SortMode.latest,
    this.domains = const [],
  });

  static const NewsFilters none = NewsFilters();

  /// The API accepts at most this many publisher domains.
  static const int maxDomains = 5;

  final String? country;
  final String? language;
  final String? category;
  final String? section;
  final DateRangeFilter date;
  final DateTime? from;
  final DateTime? to;
  final SortMode sort;
  final List<String> domains;

  /// Number of filters that narrow the result set (sort is not counted).
  int get activeCount =>
      (country != null ? 1 : 0) +
      (language != null ? 1 : 0) +
      (category != null ? 1 : 0) +
      (date != DateRangeFilter.any ? 1 : 0) +
      (domains.isNotEmpty ? 1 : 0);

  bool get hasAny => activeCount > 0;

  NewsFilters copyWith({
    Object? country = _keep,
    Object? language = _keep,
    Object? category = _keep,
    Object? section = _keep,
    DateRangeFilter? date,
    Object? from = _keep,
    Object? to = _keep,
    SortMode? sort,
    List<String>? domains,
  }) {
    return NewsFilters(
      country: identical(country, _keep) ? this.country : country as String?,
      language: identical(language, _keep)
          ? this.language
          : language as String?,
      category: identical(category, _keep)
          ? this.category
          : category as String?,
      section: identical(section, _keep) ? this.section : section as String?,
      date: date ?? this.date,
      from: identical(from, _keep) ? this.from : from as DateTime?,
      to: identical(to, _keep) ? this.to : to as DateTime?,
      sort: sort ?? this.sort,
      domains: domains ?? this.domains,
    );
  }

  /// Query parameters for the API. Only set values are included.
  /// [forSearch] controls whether `sort=relevance` may be sent.
  Map<String, String> toQuery({bool forSearch = false}) {
    final query = <String, String>{};
    if (country != null) query['country'] = country!;
    if (language != null) query['language'] = language!;
    if (category != null) query['category'] = category!;
    if (section != null) query['section'] = section!;
    switch (date) {
      case DateRangeFilter.any:
        break;
      case DateRangeFilter.last24h:
        query['date'] = '24h';
      case DateRangeFilter.last7d:
        query['date'] = '7d';
      case DateRangeFilter.last30d:
        query['date'] = '30d';
      case DateRangeFilter.custom:
        if (from != null && to != null) {
          query['date'] = 'custom';
          query['from'] = _ymd(from!);
          query['to'] = _ymd(to!);
        }
    }
    if (forSearch && sort == SortMode.relevance) query['sort'] = 'relevance';
    if (domains.isNotEmpty) query['domains'] = domains.join(',');
    return query;
  }

  static String _ymd(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  @override
  bool operator ==(Object other) =>
      other is NewsFilters &&
      country == other.country &&
      language == other.language &&
      category == other.category &&
      section == other.section &&
      date == other.date &&
      from == other.from &&
      to == other.to &&
      sort == other.sort &&
      _sameList(domains, other.domains);

  @override
  int get hashCode => Object.hash(
    country,
    language,
    category,
    section,
    date,
    from,
    to,
    sort,
    domains.join(','),
  );

  static bool _sameList(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

const Object _keep = Object();
