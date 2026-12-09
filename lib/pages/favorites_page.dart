import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';

import '../controllers/news_controller.dart';
import '../controllers/shell_controller.dart';
import '../theme/tokens.dart';
import '../widgets/article_row.dart';
import '../widgets/inset_group.dart';
import '../widgets/state_view.dart';
import '../widgets/zer_nav_bar.dart';

/// Disimpan: articles the user saved on this device.
class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key});

  Future<bool> _confirmRemove(BuildContext context) async {
    final ok = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Hapus dari Disimpan?'),
        content: const Text('Berita ini tidak lagi ada di daftar simpanan.'),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  void _confirmClearAll(BuildContext context, NewsController c) {
    showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        message: const Text('Hapus semua berita yang tersimpan?'),
        actions: [
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () {
              Navigator.pop(ctx);
              c.clearAllFavorites();
            },
            child: const Text('Hapus semua'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Batal'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.zer;
    final c = Get.find<NewsController>();
    return ColoredBox(
      color: t.background,
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          ZerSliverBar(
            title: 'Disimpan',
            trailing: Obx(
              () => c.favoriteArticles.isEmpty
                  ? const SizedBox(width: Z.pageInset - Z.sm)
                  : CupertinoButton(
                      minimumSize: const Size(Z.minTouch, Z.minTouch),
                      padding: const EdgeInsets.symmetric(horizontal: Z.md),
                      onPressed: () => _confirmClearAll(context, c),
                      child: Text(
                        'Hapus semua',
                        style: t.callout.copyWith(color: t.accent),
                      ),
                    ),
            ),
          ),
          SliverToBoxAdapter(
            child: Obx(() {
              final items = c.favoriteArticles.toList();
              if (items.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.only(top: Z.xxxl),
                  child: StateView.empty(
                    icon: CupertinoIcons.bookmark,
                    title: 'Belum ada berita tersimpan',
                    message:
                        'Ketuk ikon tanda di sebuah berita untuk menyimpannya '
                        'dan membacanya nanti.',
                    actionLabel: 'Jelajahi Beranda',
                    onAction: () =>
                        Get.find<ShellController>().goTo(ShellController.home),
                  ),
                );
              }
              return Padding(
                padding: const EdgeInsets.only(top: Z.sm),
                child: InsetGroup(
                  children: [
                    for (final a in items)
                      Dismissible(
                        key: ValueKey(a.url),
                        direction: DismissDirection.endToStart,
                        confirmDismiss: (_) => _confirmRemove(context),
                        onDismissed: (_) => c.removeFromFavorites(a),
                        background: Container(
                          color: t.danger,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: Z.xl),
                          child: Semantics(
                            label: 'Hapus',
                            child: Icon(
                              CupertinoIcons.trash,
                              color: t.onAccent,
                            ),
                          ),
                        ),
                        child: ColoredBox(
                          color: t.surface,
                          child: ArticleRow(article: a),
                        ),
                      ),
                  ],
                ),
              );
            }),
          ),
          SliverToBoxAdapter(
            child: SizedBox(height: Z.tabBarClearance(context)),
          ),
        ],
      ),
    );
  }
}
