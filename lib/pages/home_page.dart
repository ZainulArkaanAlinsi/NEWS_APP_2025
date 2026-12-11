import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';

import '../controllers/news_controller.dart';
import '../controllers/nusantara_controller.dart';
import '../controllers/shell_controller.dart';
import '../models/article.dart';
import '../models/news_category.dart';
import '../theme/tokens.dart';
import '../utils/error_text.dart';
import '../utils/formatting.dart';
import '../widgets/article_row.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/freshness_badge.dart';
import '../widgets/hero_card.dart';
import '../widgets/inset_group.dart';
import '../widgets/pill.dart';
import '../widgets/pressable.dart';
import '../widgets/search_field.dart';
import '../widgets/section_header.dart';
import '../widgets/settings_sheet.dart';
import '../widgets/skeletons.dart';
import '../widgets/slow_load_notice.dart';
import '../widgets/state_view.dart';
import '../widgets/zer_nav_bar.dart';

/// Beranda: hero story, latest rows, categories, regional tiles and an
/// endless list.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final NewsController c = Get.find<NewsController>();
  final ScrollController _scroll = ScrollController();

  /// Rows right under the hero before the category pills.
  static const int _latestCount = 5;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.hasClients &&
          _scroll.position.pixels > _scroll.position.maxScrollExtent - 600) {
        c.loadMoreArticles();
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.zer;
    return ColoredBox(
      color: t.background,
      child: CustomScrollView(
        controller: _scroll,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          ZerSliverBar(
            title: 'Beranda',
            eyebrow: longDate(DateTime.now()),
            trailing: const _AvatarButton(),
          ),
          CupertinoSliverRefreshControl(onRefresh: () => c.refreshNews()),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                Z.pageInset,
                Z.xs,
                Z.pageInset,
                0,
              ),
              child: SearchPill(
                onTap: () => Get.find<ShellController>().openSearch(),
              ),
            ),
          ),
          SliverToBoxAdapter(child: Obx(() => _content(context))),
          SliverToBoxAdapter(
            child: Obx(
              () => c.isLoadingMore.value
                  ? const Padding(
                      padding: EdgeInsets.all(Z.xl),
                      child: CupertinoActivityIndicator(),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(height: Z.tabBarClearance(context)),
          ),
        ],
      ),
    );
  }

  Widget _content(BuildContext context) {
    final list = c.articles.toList();
    final loading = c.isLoading.value;
    final freshness = c.freshness.value;

    if (list.isEmpty && loading) {
      return const Padding(
        padding: EdgeInsets.only(top: Z.lg),
        child: Column(
          children: [
            SlowLoadNotice(),
            HeroSkeleton(),
            SizedBox(height: Z.sectionGap),
            RowsSkeleton(),
          ],
        ),
      );
    }
    if (list.isEmpty) {
      return StateView.error(
        kind: c.errorKind.value,
        message: c.errorMessage.value.isEmpty
            ? 'Belum ada berita saat ini. Tarik layar ke bawah untuk memuat ulang.'
            : c.errorMessage.value,
        onRetry: () => c.refreshNews(),
      );
    }

    // Lead story: first article with a photo among the first five.
    final head = list.take(5).toList();
    final hero = head.firstWhere(
      (a) => a.imageUrl != null,
      orElse: () => list.first,
    );
    final rest = list.where((a) => !identical(a, hero)).toList();
    final latest = rest.take(_latestCount).toList();
    final more = rest.skip(_latestCount).toList();
    final category = c.categories.firstWhereOrNull(
      (e) => e.id == c.selectedCategory.value,
    );
    final isGeneral =
        c.selectedCategory.value == NewsController.defaultCategory;

    return AnimatedOpacity(
      opacity: loading ? 0.5 : 1,
      duration: context.motion(Z.state),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The category pills filter everything below, so they sit on top.
          const SizedBox(height: Z.sm),
          _categoryPills(),
          if (freshness != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Z.pageInset),
              child: FreshnessLine(freshness),
            )
          else
            const SizedBox(height: Z.md),
          FadeSlideIn(index: 0, child: HeroCard(article: hero)),
          const SizedBox(height: Z.sectionGap),
          SectionHeader(
            isGeneral ? 'Terkini' : category?.displayName ?? 'Terkini',
          ),
          const SizedBox(height: Z.xs),
          _group(latest),
          const SizedBox(height: Z.sectionGap),
          const SectionHeader('Jelajah Nusantara'),
          const SizedBox(height: Z.xs),
          const _NusantaraTiles(),
          if (more.isNotEmpty) ...[
            const SizedBox(height: Z.sectionGap),
            const SectionHeader('Berita lainnya'),
            const SizedBox(height: Z.xs),
            _group(more),
          ],
        ],
      ),
    );
  }

  Widget _group(List<Article> items) => InsetGroup(
    children: [
      for (var i = 0; i < items.length; i++)
        FadeSlideIn(
          key: ValueKey(items[i].url),
          index: i,
          child: ArticleRow(article: items[i]),
        ),
    ],
  );

  Widget _categoryPills() {
    return SizedBox(
      height: Z.minTouch,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: Z.pageInset),
        itemCount: c.categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: Z.sm),
        itemBuilder: (_, i) {
          final NewsCategory cat = c.categories[i];
          return Pill(
            label: cat.displayName,
            selected: c.selectedCategory.value == cat.id,
            onTap: () => cat.id == NewsController.defaultCategory
                ? c.fetchHeadlines()
                : c.fetchNewsByCategory(cat.id),
          );
        },
      ),
    );
  }
}

class _AvatarButton extends StatelessWidget {
  const _AvatarButton();

  @override
  Widget build(BuildContext context) {
    final t = context.zer;
    return Pressable(
      semanticLabel: 'Pengaturan',
      onTap: () => showSettingsSheet(context),
      child: SizedBox(
        width: Z.minTouch,
        height: Z.minTouch,
        child: Center(
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(color: t.fill, shape: BoxShape.circle),
            child: Icon(
              CupertinoIcons.person_fill,
              size: 18,
              color: t.secondaryLabel,
            ),
          ),
        ),
      ),
    );
  }
}

class _NusantaraTiles extends StatelessWidget {
  const _NusantaraTiles();

  static const _icons = {
    'indonesia': CupertinoIcons.flag,
    'nusantara': CupertinoIcons.map,
    'asean': CupertinoIcons.compass,
    'dunia': CupertinoIcons.globe,
    'internasional': CupertinoIcons.news,
  };

  @override
  Widget build(BuildContext context) {
    final t = context.zer;
    return SizedBox(
      height: 124,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: Z.pageInset),
        itemCount: nusantaraSections.length,
        separatorBuilder: (_, _) => const SizedBox(width: Z.md),
        itemBuilder: (_, i) {
          final s = nusantaraSections[i];
          return Pressable(
            semanticLabel: s.label,
            onTap: () => Get.find<ShellController>().openNusantara(s.key),
            child: Container(
              width: 140,
              padding: const EdgeInsets.all(Z.lg),
              decoration: BoxDecoration(
                color: t.surface,
                borderRadius: BorderRadius.circular(Z.rCard),
                boxShadow: t.cardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(_icons[s.key], size: 26, color: t.label),
                  Text(
                    s.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.headline.copyWith(fontSize: 15),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
