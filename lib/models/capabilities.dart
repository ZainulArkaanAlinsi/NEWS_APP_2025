/// What the backend can serve, from `GET /api/news/sources`.
///
/// The UI uses this to disable filters the active providers cannot answer,
/// instead of sending a request that is sure to fail.
class Capabilities {
  const Capabilities({
    required this.primaryConfigured,
    required this.primaryCountries,
    required this.primaryLanguages,
    required this.rssCountries,
    required this.rssLanguages,
    required this.categories,
    required this.publishers,
    required this.sections,
  });

  /// True when the global provider has a token on the server.
  final bool primaryConfigured;
  final List<String> primaryCountries;
  final List<String> primaryLanguages;
  final List<String> rssCountries;
  final List<String> rssLanguages;

  /// Category key -> label, and whether any provider can serve it.
  final List<CategoryCapability> categories;
  final List<PublisherInfo> publishers;
  final List<NewsSection> sections;

  /// Country codes to list, enabled ones first.
  List<String> get countries => _merge(rssCountries, primaryCountries);
  List<String> get languages => _merge(rssLanguages, primaryLanguages);

  bool countryEnabled(String code) =>
      rssCountries.contains(code) ||
      (primaryConfigured && primaryCountries.contains(code));

  bool languageEnabled(String code) =>
      rssLanguages.contains(code) ||
      (primaryConfigured && primaryLanguages.contains(code));

  bool categoryEnabled(String key) =>
      categories.any((c) => c.key == key && c.enabled);

  /// Relevance sorting is only offered by the global provider.
  bool get relevanceSortEnabled => primaryConfigured;

  static List<String> _merge(List<String> first, List<String> second) {
    final seen = <String>{};
    return [...first, ...second].where(seen.add).toList();
  }

  factory Capabilities.fromJson(Map<String, dynamic> json) {
    List<String> strings(Object? v) =>
        v is List ? v.map((e) => e.toString()).toList() : <String>[];
    Map<String, dynamic> map(Object? v) =>
        v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

    final caps = map(json['capabilities']);
    final primary = map(caps['primary']);
    final rss = map(caps['rss']);
    final categoriesJson = caps['categories'];
    final sectionsJson = rss['sections'];
    final publishersJson = json['data'];

    return Capabilities(
      primaryConfigured: primary['configured'] == true,
      primaryCountries: strings(primary['countries']),
      primaryLanguages: strings(primary['languages']),
      rssCountries: strings(rss['countries']),
      rssLanguages: strings(rss['languages']),
      categories: categoriesJson is List
          ? categoriesJson
                .whereType<Map>()
                .map(
                  (c) => CategoryCapability(
                    key: c['key'].toString(),
                    label: c['label']?.toString() ?? c['key'].toString(),
                    enabled: strings(c['providers']).isNotEmpty,
                  ),
                )
                .toList()
          : const [],
      sections: sectionsJson is List
          ? sectionsJson
                .whereType<Map>()
                .map(
                  (s) => NewsSection(
                    key: s['key'].toString(),
                    label: s['label']?.toString() ?? s['key'].toString(),
                  ),
                )
                .toList()
          : const [],
      publishers: publishersJson is List
          ? publishersJson
                .whereType<Map>()
                .where((p) => (p['domain']?.toString() ?? '').isNotEmpty)
                .map(
                  (p) => PublisherInfo(
                    name: p['name']?.toString() ?? p['domain'].toString(),
                    domain: p['domain'].toString(),
                  ),
                )
                .toList()
          : const [],
    );
  }
}

class CategoryCapability {
  const CategoryCapability({
    required this.key,
    required this.label,
    required this.enabled,
  });

  final String key;
  final String label;
  final bool enabled;
}

class PublisherInfo {
  const PublisherInfo({required this.name, required this.domain});

  final String name;
  final String domain;
}

class NewsSection {
  const NewsSection({required this.key, required this.label});

  final String key;
  final String label;
}
