import 'package:flutter/cupertino.dart';

import '../models/news_page.dart';
import '../theme/tokens.dart';
import '../utils/formatting.dart';
import 'pressable.dart';

/// Small pill with a dot: Live / Cache / Tersimpan / RSS.
class FreshnessBadge extends StatelessWidget {
  const FreshnessBadge(this.freshness, {super.key, this.now});

  final Freshness freshness;

  /// Fixed clock for tests.
  final DateTime? now;

  Color _color(ZerTokens t) {
    switch (freshness.kind) {
      case FreshnessKind.live:
        return t.success;
      case FreshnessKind.cache:
        return t.secondaryLabel;
      case FreshnessKind.saved:
      case FreshnessKind.fallback:
        return t.warning;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.zer;
    final color = _color(t);
    final label = freshnessBadgeLabel(freshness, now: now);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Z.sm + 2, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(Z.rPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: Z.xs + 2),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.footnote.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _explain(Freshness f) {
  switch (f.kind) {
    case FreshnessKind.live:
      return 'Berita diambil langsung dari penerbit.';
    case FreshnessKind.cache:
      return 'Berita dari cache server, bisa tertinggal beberapa menit.';
    case FreshnessKind.saved:
      return 'Menampilkan berita yang tersimpan karena data terbaru belum '
          'bisa diambil.';
    case FreshnessKind.fallback:
      return 'Sumber utama tidak tersedia, jadi berita diambil dari RSS '
          'penerbit.';
  }
}

/// Badge plus "Diperbarui 2 mnt lalu". Tapping opens the backend notice.
class FreshnessLine extends StatelessWidget {
  const FreshnessLine(this.freshness, {super.key, this.resultCount});

  final Freshness freshness;

  /// Shown only when the backend reported a total (`found`).
  final int? resultCount;

  @override
  Widget build(BuildContext context) {
    final t = context.zer;
    final updated = shortTime(freshness.fetchedAt);
    final parts = <String>[
      if (resultCount != null) '$resultCount hasil',
      // The saved badge already carries the time ("Tersimpan · 3 mnt lalu").
      if (updated != null && freshness.kind != FreshnessKind.saved)
        'Diperbarui ${updated == 'Baru saja' ? 'baru saja' : updated}',
    ];
    return Pressable(
      semanticLabel: 'Status data: ${freshnessBadgeLabel(freshness)}',
      onTap: () => showCupertinoModalPopup<void>(
        context: context,
        builder: (ctx) => CupertinoActionSheet(
          title: Text(freshnessBadgeLabel(freshness)),
          message: Text(
            [
              _explain(freshness),
              if (freshness.notice != null) freshness.notice!,
            ].join('\n\n'),
          ),
          cancelButton: CupertinoActionSheetAction(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: Z.minTouch),
        child: Row(
          children: [
            Flexible(flex: 0, child: FreshnessBadge(freshness)),
            if (parts.isNotEmpty) ...[
              const SizedBox(width: Z.sm),
              Expanded(
                child: Text(
                  parts.join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.footnote,
                ),
              ),
            ] else
              const Spacer(),
            Icon(CupertinoIcons.info, size: 16, color: t.secondaryLabel),
          ],
        ),
      ),
    );
  }
}
