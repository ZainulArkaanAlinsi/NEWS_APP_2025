/// Suggested search topics taken from real headlines.
///
/// Headlines from ANTARA and most wires are sentence case, so a capitalized
/// word after the first one is almost always a name: a person, place,
/// organization or event ("Jakarta", "KPK", "Pasar Minggu"). Those make good
/// searches; verbs and filler words ("masuk", "siapkan") never qualify.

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

  for (final title in titles) {
    final runs = _nameRuns(title);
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
      if (covered.contains(key) || !accept(c)) continue;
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

/// Runs of consecutive name-like words in [title]. The first word is
/// skipped unless it is an acronym, because sentence case capitalizes it
/// whatever it is.
List<List<String>> _nameRuns(String title) {
  final tokens = title
      .split(RegExp(r'[^\p{L}\p{N}\-]+', unicode: true))
      .where((t) => t.isNotEmpty)
      .toList();

  final runs = <List<String>>[];
  var current = <String>[];
  for (var i = 0; i < tokens.length; i++) {
    final token = tokens[i];
    final isName = (i > 0 || _isAcronym(token)) && _isNameLike(token);
    if (isName) {
      current.add(token);
    } else if (current.isNotEmpty) {
      runs.add(current);
      current = <String>[];
    }
  }
  if (current.isNotEmpty) runs.add(current);
  return runs;
}

bool _isNameLike(String token) {
  if (token.length < 3 && !_isAcronym(token)) return false;
  if (RegExp(r'\d').hasMatch(token)) return false;
  if (_notTopics.contains(token.toLowerCase())) return false;
  final first = token[0];
  return first != first.toLowerCase() && first == first.toUpperCase();
}

bool _isAcronym(String token) =>
    token.length >= 2 &&
    token.length <= 6 &&
    RegExp(r'^\p{Lu}+$', unicode: true).hasMatch(token);
