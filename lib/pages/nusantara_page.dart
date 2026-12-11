import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';

import '../controllers/nusantara_controller.dart';
import '../controllers/shell_controller.dart';
import '../theme/tokens.dart';
import '../utils/error_text.dart';
import '../widgets/article_row.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/freshness_badge.dart';
import '../widgets/inset_group.dart';
import '../widgets/pill.dart';
import '../widgets/skeletons.dart';
import '../widgets/slow_load_notice.dart';
import '../widgets/state_view.dart';
import '../widgets/zer_nav_bar.dart';

const _segmentLabels = {
  'indonesia': 'Indonesia',
  'nusantara': 'Nusantara',
  'asean': 'ASEAN',
  'dunia': 'Dunia',
  'internasional': 'Internasional',
};

/// Regional news. Each section loads only when first opened.
class NusantaraPage extends StatefulWidget {
  const NusantaraPage({super.key});

  @override
  State<NusantaraPage> createState() => _NusantaraPageState();
}

class _NusantaraPageState extends State<NusantaraPage> {
  late final NusantaraController c;
  final ScrollController _scroll = ScrollController();
  String _section = nusantaraSections.first.key;
  Worker? _worker;

  @override
  void initState() {
    super.initState();
    c = Get.isRegistered<NusantaraController>()
        ? Get.find<NusantaraController>()
        : Get.put(NusantaraController());
    if (Get.isRegistered<ShellController>()) {
      final shell = Get.find<ShellController>();
      _consume(shell.requestedSection.value, shell);
      _worker = ever<String?>(
        shell.requestedSection,
        (key) => _consume(key, shell),
      );
    }
    c.ensureLoaded(_section);
    _scroll.addListener(() {
      if (_scroll.hasClients &&
          _scroll.position.pixels > _scroll.position.maxScrollExtent - 600) {
        c.loadMore(_section);
      }
    });
  }

  void _consume(String? key, ShellController shell) {
    if (key == null || !_segmentLabels.containsKey(key)) return;
    shell.requestedSection.value = null;
    _select(key);
  }

  void _select(String key) {
    if (!mounted) {
      _section = key;
      return;
    }
    setState(() => _section = key);
    c.ensureLoaded(key);
  }

  @override
  void dispose() {
    _worker?.dispose();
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
          const ZerSliverBar(title: 'Nusantara'),
          CupertinoSliverRefreshControl(
            onRefresh: () => c.refreshSection(_section),
          ),
          // Five sections do not fit a segmented control at phone width
          // (the last ones were cut off), so they scroll as pills.
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: Z.xs, bottom: Z.sm),
              child: SizedBox(
                height: Z.minTouch,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: Z.pageInset),
                  itemCount: _segmentLabels.length,
                  separatorBuilder: (_, _) => const SizedBox(width: Z.sm),
                  itemBuilder: (_, i) {
                    final key = _segmentLabels.keys.elementAt(i);
                    return Pill(
                      label: _segmentLabels[key]!,
                      selected: key == _section,
                      onTap: () => _select(key),
                    );
                  },
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(child: Obx(() => _feed(context))),
          SliverToBoxAdapter(
            child: Obx(
              () => c.feed(_section).isLoadingMore.value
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

  Widget _feed(BuildContext context) {
    final f = c.feed(_section);
    final items = f.articles.toList();
    final error = f.error.value;
    final loading = f.isLoading.value;
    final freshness = f.freshness.value;

    if (items.isEmpty && (loading || !f.loaded.value) && error == null) {
      return const Padding(
        padding: EdgeInsets.only(top: Z.sm),
        child: Column(children: [SlowLoadNotice(), RowsSkeleton(count: 5)]),
      );
    }
    if (items.isEmpty && error != null) {
      return StateView.error(
        kind: error.kind,
        message: describeNewsError(error),
        onRetry: () => c.refreshSection(_section),
      );
    }
    if (items.isEmpty) {
      return const StateView.empty(
        message:
            'Belum ada berita di bagian ini. Tarik layar ke bawah untuk '
            'memuat ulang.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (freshness != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Z.pageInset),
            child: FreshnessLine(freshness, resultCount: f.found.value),
          ),
        InsetGroup(
          children: [
            for (var i = 0; i < items.length; i++)
              FadeSlideIn(
                key: ValueKey('$_section-${items[i].url}'),
                index: i,
                child: ArticleRow(article: items[i]),
              ),
          ],
        ),
      ],
    );
  }
}
