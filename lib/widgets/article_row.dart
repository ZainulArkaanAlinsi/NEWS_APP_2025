import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/news_controller.dart';
import '../models/article.dart';
import '../pages/detail_page.dart';
import '../theme/tokens.dart';
import '../utils/article_actions.dart';
import '../utils/formatting.dart';
import '../utils/haptics.dart';
import 'article_image.dart';
import 'pressable.dart';

/// Meta line: time · country · language. Only real values are shown.
String articleMeta(Article a, {DateTime? now}) {
  final parts = <String>[
    ?shortTime(a.publishedAt, now: now),
    if (a.country != null) countryName(a.country!),
    // The language is skipped when it only repeats the country (ID / ID).
    if (a.language != null && a.language != a.country)
      languageName(a.language!),
  ];
  return parts.join(' · ');
}

/// Toggles the saved state with feedback.
void toggleSaved(Article article) {
  tick();
  Get.find<NewsController>().toggleFavorite(article);
}

/// Default list item: publisher, headline, optional excerpt, meta, and an
/// 84x84 thumbnail only when the article has an image.
class ArticleRow extends StatelessWidget {
  const ArticleRow({
    super.key,
    required this.article,
    this.showExcerpt = false,
    this.onTap,
    this.contextMenu = true,
  });

  final Article article;

  /// Search results show a 2 line excerpt.
  final bool showExcerpt;
  final VoidCallback? onTap;

  /// Long-press menu (Simpan, Bagikan, Buka sumber).
  final bool contextMenu;

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.fromLTRB(Z.lg, Z.md, Z.lg, Z.xs),
      child: _RowBody(article: article, showExcerpt: showExcerpt),
    );
    final tappable = Pressable(
      onTap: onTap ?? () => openArticleDetail(context, article),
      semanticLabel: [
        ?article.publisherName,
        article.title,
        ?shortTime(article.publishedAt),
      ].join('. '),
      child: content,
    );
    if (!contextMenu) return tappable;
    return LayoutBuilder(
      builder: (context, box) => Obx(() {
        final saved = article.isFavorite.value;
        return CupertinoContextMenu.builder(
          enableHapticFeedback: true,
          actions: [
            _action(
              context,
              saved ? 'Hapus dari Disimpan' : 'Simpan',
              saved ? CupertinoIcons.bookmark_fill : CupertinoIcons.bookmark,
              () => toggleSaved(article),
            ),
            _action(
              context,
              'Bagikan',
              CupertinoIcons.share,
              () => shareArticle(article),
            ),
            _action(
              context,
              'Buka sumber',
              CupertinoIcons.arrow_up_right_square,
              () => openOriginal(article),
            ),
          ],
          // The preview is laid out unbounded: give it the row's own width.
          builder: (ctx, animation) => animation.value == 0
              ? tappable
              : _Preview(article: article, width: box.maxWidth),
        );
      }),
    );
  }

  CupertinoContextMenuAction _action(
    BuildContext context,
    String label,
    IconData icon,
    VoidCallback run,
  ) {
    return CupertinoContextMenuAction(
      trailingIcon: icon,
      onPressed: () {
        Navigator.of(context, rootNavigator: true).pop();
        run();
      },
      child: Text(label),
    );
  }
}

class _RowBody extends StatelessWidget {
  const _RowBody({required this.article, required this.showExcerpt});

  final Article article;
  final bool showExcerpt;

  @override
  Widget build(BuildContext context) {
    final t = context.zer;
    final meta = articleMeta(article);
    final publisher = article.publisherName;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (publisher != null)
                Text(
                  publisher,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.footnote.copyWith(
                    color: t.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(top: Z.xs),
                child: Text(
                  article.title,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: t.headline,
                ),
              ),
              if (showExcerpt && article.excerpt != null)
                Padding(
                  padding: const EdgeInsets.only(top: Z.xs),
                  child: Text(
                    article.excerpt!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.subhead,
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    child: meta.isEmpty
                        ? const SizedBox.shrink()
                        : Text(
                            meta,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.footnote,
                          ),
                  ),
                  _MoreButton(article: article),
                ],
              ),
            ],
          ),
        ),
        if (article.imageUrl != null) ...[
          const SizedBox(width: Z.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(Z.rImage),
            child: SizedBox(
              width: Z.thumb,
              height: Z.thumb,
              child: ArticleImage(article.imageUrl!),
            ),
          ),
        ],
      ],
    );
  }
}

class _MoreButton extends StatelessWidget {
  const _MoreButton({required this.article});
  final Article article;

  @override
  Widget build(BuildContext context) {
    final t = context.zer;
    return Semantics(
      button: true,
      label: 'Opsi artikel',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => showArticleActions(context, article),
        child: SizedBox(
          width: Z.minTouch,
          height: Z.minTouch,
          child: Align(
            alignment: Alignment.centerRight,
            child: Icon(
              CupertinoIcons.ellipsis,
              size: 20,
              color: t.secondaryLabel,
            ),
          ),
        ),
      ),
    );
  }
}

/// Action sheet with the same actions as the long-press menu.
Future<void> showArticleActions(BuildContext context, Article article) {
  final saved = article.isFavorite.value;
  return showCupertinoModalPopup<void>(
    context: context,
    builder: (ctx) => CupertinoActionSheet(
      title: Text(article.title, maxLines: 2, overflow: TextOverflow.ellipsis),
      actions: [
        CupertinoActionSheetAction(
          onPressed: () {
            Navigator.pop(ctx);
            toggleSaved(article);
          },
          child: Text(saved ? 'Hapus dari Disimpan' : 'Simpan'),
        ),
        CupertinoActionSheetAction(
          onPressed: () {
            Navigator.pop(ctx);
            shareArticle(article);
          },
          child: const Text('Bagikan'),
        ),
        CupertinoActionSheetAction(
          onPressed: () {
            Navigator.pop(ctx);
            openOriginal(article);
          },
          child: const Text('Buka sumber'),
        ),
      ],
      cancelButton: CupertinoActionSheetAction(
        onPressed: () => Navigator.pop(ctx),
        child: const Text('Batal'),
      ),
    ),
  );
}

/// What the long-press menu shows above its actions. A fixed width and no
/// Expanded children, because the menu lays its preview out unbounded.
class _Preview extends StatelessWidget {
  const _Preview({required this.article, required this.width});

  final Article article;
  final double width;

  @override
  Widget build(BuildContext context) {
    final t = context.zer;
    final publisher = article.publisherName;
    final meta = articleMeta(article);
    return SizedBox(
      width: width,
      child: Material(
        color: t.surface,
        borderRadius: BorderRadius.circular(Z.rCard),
        child: Padding(
          padding: const EdgeInsets.all(Z.lg),
          child: SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (publisher != null)
                  Text(
                    publisher,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.footnote.copyWith(
                      color: t.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                const SizedBox(height: Z.xs),
                Text(
                  article.title,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: t.headline,
                ),
                if (meta.isNotEmpty) ...[
                  const SizedBox(height: Z.sm),
                  Text(meta, style: t.footnote),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
