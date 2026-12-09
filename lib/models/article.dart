import 'package:get/get.dart';

/// A news article as returned by the ZERNEWS API.
///
/// Nothing here is invented: a missing publisher name, date or image stays
/// null so the UI can simply leave it out.
class Article {
  Article({
    required this.id,
    required this.title,
    required this.url,
    this.excerpt,
    this.imageUrl,
    this.publisher,
    this.author,
    this.country,
    this.language,
    this.publishedAt,
    this.categories = const [],
    this.copyright,
    this.section,
    this.provider,
  });

  final String id;
  final String title;
  final String url;

  /// Short summary supplied by the publisher. It is NOT the full article.
  final String? excerpt;
  final String? imageUrl;
  final Publisher? publisher;
  final String? author;
  final String? country;
  final String? language;
  final DateTime? publishedAt;
  final List<String> categories;
  final String? copyright;
  final String? section;
  final String? provider;

  /// Favorite state shared by every card showing this article.
  final RxBool isFavorite = false.obs;

  /// Display name of the publisher, or null when the API gave none.
  String? get publisherName {
    final name = publisher?.name;
    if (name != null && name.isNotEmpty) return name;
    final domain = publisher?.domain;
    return domain != null && domain.isNotEmpty ? domain : null;
  }

  /// Reads either the ZERNEWS API shape or the old NewsAPI shape that earlier
  /// app versions stored in GetStorage (favorites and cached articles).
  factory Article.fromJson(Map<String, dynamic> json) {
    final isLegacy =
        json.containsKey('urlToImage') ||
        json.containsKey('publishedAt') ||
        (json['source'] != null && !json.containsKey('publisher'));
    return isLegacy ? Article._fromLegacy(json) : Article._fromApi(json);
  }

  factory Article._fromApi(Map<String, dynamic> json) {
    final url = _text(json['url']) ?? '';
    final publisherJson = json['publisher'];
    return Article(
      id: _text(json['id']) ?? url,
      title: _text(json['title']) ?? '',
      url: url,
      excerpt: _text(json['excerpt']),
      imageUrl: _text(json['image_url']),
      publisher: publisherJson is Map
          ? Publisher.fromJson(Map<String, dynamic>.from(publisherJson))
          : null,
      author: _text(json['author']),
      country: _text(json['country']),
      language: _text(json['language']),
      publishedAt: _date(json['published_at']),
      categories: (json['categories'] is List)
          ? (json['categories'] as List).map((e) => e.toString()).toList()
          : const [],
      copyright: _text(json['copyright']),
      section: _text(json['section']),
      provider: _text(json['provider']),
    );
  }

  factory Article._fromLegacy(Map<String, dynamic> json) {
    final source = json['source'];
    String? sourceName;
    if (source is String) {
      sourceName = source;
    } else if (source is Map) {
      sourceName = _text(source['name']);
    }
    // The old code stored this placeholder when a source had no name.
    if (sourceName == 'Unknown Source') sourceName = null;
    final url = _text(json['url']) ?? '';
    return Article(
      id: url,
      title: _text(json['title']) ?? '',
      url: url,
      excerpt: _text(json['description']),
      imageUrl: _text(json['urlToImage']),
      publisher: sourceName == null ? null : Publisher(name: sourceName),
      author: _text(json['author']),
      publishedAt: _date(json['publishedAt']),
    );
  }

  /// Always written in the ZERNEWS API shape.
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'excerpt': excerpt,
    'url': url,
    'image_url': imageUrl,
    'publisher': publisher?.toJson(),
    'author': author,
    'country': country,
    'language': language,
    'published_at': publishedAt?.toUtc().toIso8601String(),
    'categories': categories,
    'copyright': copyright,
    'section': section,
    'provider': provider,
  };

  Article copyWith({bool? isFavorite}) {
    final article = Article(
      id: id,
      title: title,
      url: url,
      excerpt: excerpt,
      imageUrl: imageUrl,
      publisher: publisher,
      author: author,
      country: country,
      language: language,
      publishedAt: publishedAt,
      categories: categories,
      copyright: copyright,
      section: section,
      provider: provider,
    );
    article.isFavorite.value = isFavorite ?? this.isFavorite.value;
    return article;
  }

  /// Two articles are the same story when their URLs match.
  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is Article && url == other.url;

  @override
  int get hashCode => url.hashCode;

  static String? _text(Object? value) {
    final text = value?.toString().trim();
    return text == null || text.isEmpty ? null : text;
  }

  static DateTime? _date(Object? value) {
    if (value is DateTime) return value;
    final text = _text(value);
    return text == null ? null : DateTime.tryParse(text);
  }
}

class Publisher {
  const Publisher({this.name, this.domain});

  final String? name;
  final String? domain;

  factory Publisher.fromJson(Map<String, dynamic> json) {
    String? clean(Object? v) {
      final t = v?.toString().trim();
      return t == null || t.isEmpty ? null : t;
    }

    return Publisher(name: clean(json['name']), domain: clean(json['domain']));
  }

  Map<String, dynamic> toJson() => {'name': name, 'domain': domain};
}
