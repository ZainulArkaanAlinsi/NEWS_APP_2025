import '../models/news_page.dart';

/// "5 menit lalu", "2 jam lalu"... Returns null for a null date so callers
/// show nothing instead of inventing a time.
String? relativeTime(DateTime? date, {DateTime? now}) {
  if (date == null) return null;
  final diff = (now ?? DateTime.now()).difference(date);
  if (diff.isNegative || diff.inMinutes < 1) return 'Baru saja';
  if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
  if (diff.inHours < 24) return '${diff.inHours} jam lalu';
  if (diff.inDays < 7) return '${diff.inDays} hari lalu';
  if (diff.inDays < 30) return '${(diff.inDays / 7).floor()} minggu lalu';
  if (diff.inDays < 365) return '${(diff.inDays / 30).floor()} bulan lalu';
  return '${(diff.inDays / 365).floor()} tahun lalu';
}

/// Badge text for a [Freshness].
String freshnessLabel(Freshness f, {DateTime? now}) {
  switch (f.kind) {
    case FreshnessKind.live:
      return 'Live';
    case FreshnessKind.cache:
      return 'Cache';
    case FreshnessKind.fallback:
      return 'Fallback RSS';
    case FreshnessKind.saved:
      final t = relativeTime(f.fetchedAt, now: now);
      return t == null ? 'Tersimpan' : 'Tersimpan • $t';
  }
}

const _countryNames = {
  'id': 'Indonesia', 'ar': 'Argentina', 'am': 'Armenia', 'au': 'Australia',
  'at': 'Austria', 'by': 'Belarus', 'be': 'Belgia', 'bo': 'Bolivia',
  'br': 'Brasil', 'bg': 'Bulgaria', 'ca': 'Kanada', 'cl': 'Chili',
  'cn': 'Tiongkok', 'co': 'Kolombia', 'hr': 'Kroasia', 'cz': 'Ceko',
  'ec': 'Ekuador', 'eg': 'Mesir', 'fr': 'Prancis', 'de': 'Jerman',
  'gr': 'Yunani', 'hn': 'Honduras', 'hk': 'Hong Kong', 'in': 'India',
  'ir': 'Iran', 'ie': 'Irlandia', 'il': 'Israel', 'it': 'Italia',
  'jp': 'Jepang', 'kr': 'Korea Selatan', 'mx': 'Meksiko', 'nl': 'Belanda',
  'nz': 'Selandia Baru', 'ni': 'Nikaragua', 'pk': 'Pakistan', 'pa': 'Panama',
  'pe': 'Peru', 'pl': 'Polandia', 'pt': 'Portugal', 'qa': 'Qatar',
  'ro': 'Rumania', 'ru': 'Rusia', 'sa': 'Arab Saudi', 'za': 'Afrika Selatan',
  'es': 'Spanyol', 'ch': 'Swiss', 'sy': 'Suriah', 'tw': 'Taiwan',
  'th': 'Thailand', 'tr': 'Turki', 'ua': 'Ukraina', 'gb': 'Inggris',
  'us': 'Amerika Serikat', 'uy': 'Uruguay', 've': 'Venezuela',
};

const _languageNames = {
  'id': 'Indonesia', 'en': 'Inggris', 'ar': 'Arab', 'bg': 'Bulgaria',
  'bn': 'Bengali', 'cs': 'Ceko', 'da': 'Denmark', 'de': 'Jerman',
  'el': 'Yunani', 'es': 'Spanyol', 'et': 'Estonia', 'fa': 'Persia',
  'fi': 'Finlandia', 'fr': 'Prancis', 'he': 'Ibrani', 'hi': 'Hindi',
  'hr': 'Kroasia', 'hu': 'Hungaria', 'it': 'Italia', 'ja': 'Jepang',
  'ko': 'Korea', 'lt': 'Lituania', 'nl': 'Belanda', 'no': 'Norwegia',
  'pl': 'Polandia', 'pt': 'Portugis', 'ro': 'Rumania', 'ru': 'Rusia',
  'sk': 'Slovakia', 'sv': 'Swedia', 'ta': 'Tamil', 'tr': 'Turki',
  'uk': 'Ukraina', 'vi': 'Vietnam', 'zh': 'Mandarin',
};

/// Readable country name; falls back to the upper-case code.
String countryName(String code) => _countryNames[code] ?? code.toUpperCase();

String languageName(String code) => _languageNames[code] ?? code.toUpperCase();

const _monthShort = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

/// Compact time for lists: "5 mnt lalu", "2 jam lalu", "Kemarin", "9 Des".
/// Null for a null date.
String? shortTime(DateTime? date, {DateTime? now}) {
  if (date == null) return null;
  final current = now ?? DateTime.now();
  final diff = current.difference(date);
  if (diff.isNegative || diff.inMinutes < 1) return 'Baru saja';
  if (diff.inMinutes < 60) return '${diff.inMinutes} mnt lalu';
  if (diff.inHours < 24) return '${diff.inHours} jam lalu';
  final local = date.toLocal();
  final today = DateTime(current.year, current.month, current.day);
  final day = DateTime(local.year, local.month, local.day);
  if (today.difference(day).inDays == 1) return 'Kemarin';
  final base = '${local.day} ${_monthShort[local.month - 1]}';
  return local.year == current.year ? base : '$base ${local.year}';
}

/// Detail page time: the relative time plus the exact publish moment, so a
/// saved article still says when it came out. "3 mnt lalu · 10 Des 2026,
/// 11.20"; older items show only the exact moment.
String detailTime(DateTime date, {DateTime? now}) {
  final local = date.toLocal();
  final hh = local.hour.toString().padLeft(2, '0');
  final mm = local.minute.toString().padLeft(2, '0');
  final exact =
      '${local.day} ${_monthShort[local.month - 1]} ${local.year}, $hh.$mm';
  final rel = shortTime(date, now: now)!;
  final isRelative =
      rel.endsWith('lalu') || rel == 'Baru saja' || rel == 'Kemarin';
  return isRelative ? '$rel · $exact' : exact;
}

/// Badge text per design doc: Live, Cache, "Tersimpan · 5 mnt lalu", RSS.
String freshnessBadgeLabel(Freshness f, {DateTime? now}) {
  switch (f.kind) {
    case FreshnessKind.live:
      return 'Live';
    case FreshnessKind.cache:
      return 'Cache';
    case FreshnessKind.fallback:
      return 'RSS';
    case FreshnessKind.saved:
      final t = shortTime(f.fetchedAt, now: now);
      return t == null ? 'Tersimpan' : 'Tersimpan · $t';
  }
}

const _dayNames = [
  'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu',
];
const _monthNames = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];

/// "Rabu, 9 Desember".
String longDate(DateTime d) =>
    '${_dayNames[d.weekday - 1]}, ${d.day} ${_monthNames[d.month - 1]}';
