/// Suggested search topics taken from real headlines.
///
/// Headlines from ANTARA and most wires are sentence case, so a capitalized
/// word after the first one is almost always a name: a person, place,
/// organization or event ("Jakarta", "KPK", "Pasar Minggu"). Those make good
/// searches; verbs and filler words ("masuk", "siapkan") never qualify.
///
/// Two styles break that rule, and both are handled:
/// - A quote prefix ("Polisi: Diingatkan ...") starts a new sentence, so the
///   word after it is skipped like a headline's first word.
/// - Press releases are often in Title Case, where every verb and noun is
///   capitalized. Those headlines only add acronyms and names already seen
///   capitalized mid-sentence in a sentence-case headline.

/// Capitalized words that are job titles or generic labels, not topics.
const _notTopics = {
  'presiden',
  'wapres',
  'menteri',
  'wamen',
  'gubernur',
  'wagub',
  'bupati',
  'wali',
  'wakil',
  'ketua',
  'kepala',
  'direktur',
  'dirut',
  'kapolri',
  'kapolda',
  'kapolres',
  'polda',
  'polres',
  'pemprov',
  'pemkot',
  'pemkab',
  'pemda',
  'dpr',
  'dprd',
  'hari',
  'kota',
  'kabupaten',
  'provinsi',
  'the',
  'breaking',
  'update',
  'video',
  'foto',
  'live',
  'news',
  'pj',
  'plt',
  'sekda',
  'ri',
};

/// Words that name a place only as part of a longer name ("Sulawesi
/// Selatan", "Jawa Tengah"). Alone they are too generic to search.
const _notAlone = {
  'utara',
  'selatan',
  'timur',
  'barat',
  'tengah',
  'tenggara',
  'daya',
  'laut',
  'raya',
};

class _Candidate {
  _Candidate(this.text, this.firstSeen);
  final String text;
  final int firstSeen;
  int count = 0;
}

/// Up to [limit] topics, most frequent first. Topics found in at least
/// [minCount] headlines come first; if there are fewer than [limit] of
/// those, single mentions fill the rest so the list is never padded with
/// invented words.
List<String> suggestTopics(
  Iterable<String> titles, {
  int limit = 8,
  int minCount = 2,
}) {
  final words = <String, _Candidate>{};
  final phrases = <String, _Candidate>{};
  var seen = 0;

  final parsed = titles.map(_parse).toList();
  // Names confirmed by sentence-case headlines, where capitals carry meaning.
  final confirmed = <String>{
    for (final title in parsed)
      if (!title.titleCase)
        for (final run in title.runs)
          for (final word in run) word.toLowerCase(),
  };

  for (final title in parsed) {
    final runs = title.titleCase
        ? _splitRuns(
            title.runs,
            (w) => _isAcronym(w) || confirmed.contains(w.toLowerCase()),
          )
        : title.runs;
    final wordsInTitle = <String>{};
    final phrasesInTitle = <String>{};

    for (final run in runs) {
      for (final word in run) {
        final key = word.toLowerCase();
        if (wordsInTitle.add(key)) {
          (words[key] ??= _Candidate(word, seen++)).count++;
        }
      }
      if (run.length >= 2 && run.length <= 3) {
        final text = run.join(' ');
        final key = text.toLowerCase();
        if (phrasesInTitle.add(key)) {
          (phrases[key] ??= _Candidate(text, seen++)).count++;
        }
      }
    }
  }

  // A repeated phrase ("Jakarta Pusat") ranks as high as its most frequent
  // word and wins ties, so it replaces that word instead of sitting below it.
  final repeatedPhrases = phrases.values
      .where((p) => p.count >= minCount)
      .toSet();
  int rank(_Candidate c) => !repeatedPhrases.contains(c)
      ? c.count
      : c.text
            .toLowerCase()
            .split(' ')
            .where((w) => !_notAlone.contains(w))
            .map((w) => words[w]?.count ?? 0)
            .fold(c.count, (a, b) => a > b ? a : b);

  int byRank(_Candidate a, _Candidate b) {
    final byCount = rank(b).compareTo(rank(a));
    if (byCount != 0) return byCount;
    final aPhrase = repeatedPhrases.contains(a) ? 0 : 1;
    final bPhrase = repeatedPhrases.contains(b) ? 0 : 1;
    if (aPhrase != bPhrase) return aPhrase - bPhrase;
    return a.firstSeen.compareTo(b.firstSeen);
  }

  final ranked = [...repeatedPhrases, ...words.values]..sort(byRank);

  final picked = <String>[];
  final covered = <String>{};
  void take(bool Function(_Candidate) accept) {
    for (final c in ranked) {
      if (picked.length >= limit) return;
      final key = c.text.toLowerCase();
      if (covered.contains(key) || _notAlone.contains(key) || !accept(c)) {
        continue;
      }
      picked.add(c.text);
      covered
        ..add(key)
        ..addAll(key.split(' '));
    }
  }

  take((c) => c.count >= minCount);
  take((c) => true);
  return picked;
}

class _Title {
  _Title(this.runs, {required this.titleCase});
  final List<List<String>> runs;
  final bool titleCase;
}

/// Splits a headline into sentences at a quote prefix or a dash, so each
/// sentence's first word gets the sentence-start treatment.
final _sentenceBreak = RegExp(r'[:|?!]|\s[-\u2013\u2014]\s|\.\s');
final _tokenSplit = RegExp(r'[^\p{L}\p{N}\-]+', unicode: true);

/// Runs of consecutive name-like words in [title], and whether the headline
/// is in Title Case. The first word of each sentence is skipped unless it is
/// an acronym, because sentence case capitalizes it whatever it is.
_Title _parse(String title) {
  final runs = <List<String>>[];
  var inner = 0;
  var innerCapitalized = 0;

  for (final sentence in title.split(_sentenceBreak)) {
    final tokens = sentence
        .split(_tokenSplit)
        .where((t) => t.isNotEmpty)
        .toList();
    var current = <String>[];
    for (var i = 0; i < tokens.length; i++) {
      final token = tokens[i];
      if (i > 0 && _isWord(token)) {
        inner++;
        if (_isCapitalized(token)) innerCapitalized++;
      }
      final isName = (i > 0 || _isAcronym(token)) && _isNameLike(token);
      if (isName) {
        current.add(token);
      } else if (current.isNotEmpty) {
        runs.add(current);
        current = <String>[];
      }
    }
    if (current.isNotEmpty) runs.add(current);
  }

  // Sentence case rarely capitalizes more than half its inner words; short
  // headlines with a name or two can look like Title Case, so they need 4.
  final titleCase = inner >= 4 && innerCapitalized / inner > 0.6;
  return _Title(runs, titleCase: titleCase);
}

/// Keeps only the words of [runs] that pass [keep], splitting a run where a
/// word is dropped so a phrase never jumps over a gap.
List<List<String>> _splitRuns(
  List<List<String>> runs,
  bool Function(String) keep,
) {
  final out = <List<String>>[];
  for (final run in runs) {
    var current = <String>[];
    for (final word in run) {
      if (keep(word)) {
        current.add(word);
      } else if (current.isNotEmpty) {
        out.add(current);
        current = <String>[];
      }
    }
    if (current.isNotEmpty) out.add(current);
  }
  return out;
}

/// A lowercase-able word that says something about the headline's style:
/// long enough, no digits, not an acronym.
bool _isWord(String token) =>
    token.length >= 3 &&
    !RegExp(r'\d').hasMatch(token) &&
    !_isAcronym(token) &&
    token.toLowerCase() != token.toUpperCase();

bool _isCapitalized(String token) {
  final first = token[0];
  return first != first.toLowerCase() && first == first.toUpperCase();
}

bool _isNameLike(String token) {
  if (token.length < 3 && !_isAcronym(token)) return false;
  if (RegExp(r'\d').hasMatch(token)) return false;
  if (_notTopics.contains(token.toLowerCase())) return false;
  return _isCapitalized(token);
}

bool _isAcronym(String token) =>
    token.length >= 2 &&
    token.length <= 6 &&
    RegExp(r'^\p{Lu}+$', unicode: true).hasMatch(token);
