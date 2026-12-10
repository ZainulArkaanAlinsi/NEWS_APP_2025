import 'package:flutter/cupertino.dart';

import '../services/zernews_api.dart';
import '../theme/tokens.dart';

/// One widget for every empty / error state: icon in a 64 px circle, title,
/// message and an optional button that names the next step.
class StateView extends StatelessWidget {
  const StateView({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Nothing to show yet (for example no saved articles).
  const StateView.empty({
    Key? key,
    IconData icon = CupertinoIcons.tray,
    String title = 'Belum ada berita',
    String message = 'Tarik layar ke bawah untuk memuat ulang.',
    String? actionLabel,
    VoidCallback? onAction,
  }) : this(
         key: key,
         icon: icon,
         title: title,
         message: message,
         actionLabel: actionLabel,
         onAction: onAction,
       );

  /// A search that matched nothing.
  const StateView.noResults({
    Key? key,
    required String query,
    String? actionLabel,
    VoidCallback? onAction,
  }) : this(
         key: key,
         icon: CupertinoIcons.search,
         title: 'Tidak ada hasil',
         message:
             'Tidak ada berita untuk "$query". Periksa ejaan atau longgarkan filter.',
         actionLabel: actionLabel,
         onAction: onAction,
       );

  /// Error state chosen from the API error kind.
  factory StateView.error({
    Key? key,
    NewsErrorKind? kind,
    required String message,
    VoidCallback? onRetry,
  }) {
    final (icon, title) = switch (kind) {
      NewsErrorKind.offline => (CupertinoIcons.wifi_slash, 'Tidak ada koneksi'),
      NewsErrorKind.rateLimited => (
        CupertinoIcons.clock,
        'Terlalu banyak permintaan',
      ),
      NewsErrorKind.quotaExhausted => (
        CupertinoIcons.hourglass,
        'Kuota harian habis',
      ),
      NewsErrorKind.providerUnavailable => (
        CupertinoIcons.cloud_bolt,
        'Sumber tidak tersedia',
      ),
      NewsErrorKind.notConfigured => (
        CupertinoIcons.lock,
        'Butuh provider global',
      ),
      NewsErrorKind.validation => (
        CupertinoIcons.slider_horizontal_3,
        'Filter tidak valid',
      ),
      _ => (CupertinoIcons.exclamationmark_triangle, 'Terjadi kesalahan'),
    };
    return StateView(
      key: key,
      icon: icon,
      title: title,
      message: _withoutTitle(message, title),
      actionLabel: onRetry == null ? null : 'Coba lagi',
      onAction: onRetry,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.zer;
    return Semantics(
      container: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Z.xxxl,
          vertical: Z.xxxl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(color: t.fill, shape: BoxShape.circle),
              child: Icon(icon, size: 28, color: t.secondaryLabel),
            ),
            const SizedBox(height: Z.lg),
            Text(title, style: t.title3, textAlign: TextAlign.center),
            const SizedBox(height: Z.xs + 2),
            Text(message, style: t.subhead, textAlign: TextAlign.center),
            if (actionLabel != null) ...[
              const SizedBox(height: Z.lg),
              CupertinoButton.filled(
                minimumSize: const Size(Z.minTouch, Z.minTouch),
                padding: const EdgeInsets.symmetric(horizontal: Z.xxl),
                borderRadius: BorderRadius.circular(Z.rPill),
                color: t.accentFill,
                onPressed: onAction,
                child: Text(
                  actionLabel!,
                  style: t.callout.copyWith(
                    color: t.onAccent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Error texts start with the same words as the title ("Tidak ada koneksi.
/// Periksa..."), which reads twice under the title. Drop the repeat.
String _withoutTitle(String message, String title) {
  if (!message.toLowerCase().startsWith(title.toLowerCase())) return message;
  final rest = message
      .substring(title.length)
      .replaceFirst(RegExp(r'^[\s.,:;—-]+'), '');
  if (rest.isEmpty) return message;
  return rest[0].toUpperCase() + rest.substring(1);
}
