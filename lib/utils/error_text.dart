import '../services/zernews_api.dart';

/// Short Indonesian message for an error, shown to the user.
String describeNewsError(Object error) {
  if (error is NewsApiException) {
    switch (error.kind) {
      case NewsErrorKind.offline:
        return 'Tidak ada koneksi. Periksa internet lalu coba lagi.';
      case NewsErrorKind.rateLimited:
        final wait = error.retryAfter;
        return wait == null
            ? 'Terlalu banyak permintaan. Tunggu sebentar lalu coba lagi.'
            : 'Terlalu banyak permintaan. Coba lagi dalam ${wait.inSeconds} detik.';
      case NewsErrorKind.quotaExhausted:
        return 'Kuota berita harian habis. Coba lagi besok.';
      case NewsErrorKind.notConfigured:
        return 'Butuh provider global — belum dikonfigurasi. ${error.message}';
      case NewsErrorKind.providerUnavailable:
        return 'Sumber berita sedang tidak tersedia. ${error.message}';
      case NewsErrorKind.validation:
        return 'Filter tidak valid. ${error.message}';
      case NewsErrorKind.unknown:
        return 'Terjadi kesalahan. Coba lagi.';
    }
  }
  return 'Terjadi kesalahan. Coba lagi.';
}
