import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zernews/models/article.dart';
import 'package:zernews/models/news_page.dart';
import 'package:zernews/services/zernews_api.dart';
import 'package:zernews/theme/app_theme.dart';
import 'package:zernews/utils/formatting.dart';
import 'package:zernews/utils/onboarding_store.dart';
import 'package:zernews/widgets/article_row.dart';
import 'package:zernews/widgets/freshness_badge.dart';
import 'package:zernews/widgets/slow_load_notice.dart';
import 'package:zernews/widgets/state_view.dart';

// All articles and times here are SYNTHETIC test data.

Widget host(Widget child, {double textScale = 1, bool dark = false}) {
  return MaterialApp(
    theme: dark ? ZerTheme.dark : ZerTheme.light,
    builder: (context, c) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(textScale),
      ),
      child: c!,
    ),
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );
}

void main() {
  contextMenuTests();
  group('ArticleRow', () {
    test('meta names only countries other than the Indonesian edition', () {
      final now = DateTime(2026, 12, 10, 12);
      Article at(String country) => Article(
        id: country,
        title: 'Synthetic',
        url: 'https://example.test/$country',
        country: country,
        publishedAt: now.subtract(const Duration(minutes: 5)),
      );
      expect(articleMeta(at('id'), now: now), '5 mnt lalu');
      expect(articleMeta(at('us'), now: now), '5 mnt lalu · Amerika Serikat');
    });

    testWidgets('without image and without date shows no thumbnail or time', (
      tester,
    ) async {
      final article = Article(
        id: '1',
        title: 'Synthetic headline without image',
        url: 'https://example.test/1',
        publisher: const Publisher(name: 'Test Publisher'),
      );
      await tester.pumpWidget(host(ArticleRow(article: article)));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Synthetic headline without image'), findsOneWidget);
      expect(find.text('TEST PUBLISHER'), findsOneWidget);
      expect(find.byType(Image), findsNothing);
      expect(articleMeta(article), isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('long headline at text scale 1.3 does not overflow', (
      tester,
    ) async {
      final article = Article(
        id: '2',
        title:
            'Synthetic very long headline that keeps going and going so that '
            'it must wrap over several lines and then be cut off by the cap',
        url: 'https://example.test/2',
        excerpt: 'Synthetic excerpt. ' * 12,
        imageUrl: 'https://example.test/none.jpg',
        publisher: const Publisher(name: 'A Publisher With A Rather Long Name'),
        country: 'id',
        language: 'id',
        publishedAt: DateTime.now().subtract(const Duration(minutes: 5)),
      );
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        host(ArticleRow(article: article, showExcerpt: true), textScale: 1.3),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      expect(find.text('5 mnt lalu'), findsOneWidget);
    });

    testWidgets('more button is at least 44x44', (tester) async {
      await tester.pumpWidget(
        host(
          ArticleRow(
            article: Article(id: '3', title: 'T', url: 'https://example.test/3'),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      final size = tester.getSize(
        find.bySemanticsLabel('Opsi artikel').first,
      );
      expect(size.width, greaterThanOrEqualTo(44));
      expect(size.height, greaterThanOrEqualTo(44));
    });
  });

  group('StateView', () {
    testWidgets('error variants name the problem and offer a retry', (
      tester,
    ) async {
      var retried = 0;
      for (final (kind, title) in [
        (NewsErrorKind.offline, 'Tidak ada koneksi'),
        (NewsErrorKind.rateLimited, 'Terlalu banyak permintaan'),
        (NewsErrorKind.quotaExhausted, 'Kuota harian habis'),
        (NewsErrorKind.providerUnavailable, 'Sumber tidak tersedia'),
        (NewsErrorKind.unknown, 'Terjadi kesalahan'),
      ]) {
        await tester.pumpWidget(
          host(
            StateView.error(
              kind: kind,
              message: 'Pesan untuk $title.',
              onRetry: () => retried++,
            ),
          ),
        );
        expect(find.text(title), findsOneWidget);
        expect(find.text('Pesan untuk $title.'), findsOneWidget);
        await tester.tap(find.text('Coba lagi'));
      }
      expect(retried, 5);
    });

    testWidgets('empty and no-results variants', (tester) async {
      await tester.pumpWidget(host(const StateView.empty()));
      expect(find.text('Belum ada berita'), findsOneWidget);
      expect(find.byType(CupertinoButton), findsNothing);

      await tester.pumpWidget(
        host(
          StateView.noResults(
            query: 'xyz',
            actionLabel: 'Hapus filter',
            onAction: () {},
          ),
        ),
      );
      expect(find.text('Tidak ada hasil'), findsOneWidget);
      expect(find.textContaining('"xyz"'), findsOneWidget);
      expect(find.text('Hapus filter'), findsOneWidget);
    });
  });

  group('SlowLoadNotice', () {
    testWidgets('stays hidden at first, explains the wait after 5 seconds', (
      tester,
    ) async {
      await tester.pumpWidget(host(const SlowLoadNotice()));
      expect(find.text(SlowLoadNotice.message), findsNothing);

      await tester.pump(const Duration(milliseconds: 4900));
      expect(find.text(SlowLoadNotice.message), findsNothing);

      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text(SlowLoadNotice.message), findsOneWidget);
    });

    testWidgets('removed before the delay never shows and leaves no timer', (
      tester,
    ) async {
      await tester.pumpWidget(host(const SlowLoadNotice()));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpWidget(host(const SizedBox()));
      await tester.pump(const Duration(seconds: 10));
      expect(find.text(SlowLoadNotice.message), findsNothing);
    });
  });

  group('FreshnessBadge', () {
    final now = DateTime(2026, 12, 9, 12);
    String label(Freshness f) => freshnessBadgeLabel(f, now: now);

    test('labels follow the design doc', () {
      expect(label(const Freshness(kind: FreshnessKind.live)), 'Live');
      expect(label(const Freshness(kind: FreshnessKind.cache)), 'Cache');
      expect(label(const Freshness(kind: FreshnessKind.fallback)), 'RSS');
      expect(label(const Freshness(kind: FreshnessKind.saved)), 'Tersimpan');
      expect(
        label(
          Freshness(
            kind: FreshnessKind.saved,
            fetchedAt: now.subtract(const Duration(minutes: 5)),
          ),
        ),
        'Tersimpan · 5 mnt lalu',
      );
    });

    testWidgets('renders its label', (tester) async {
      await tester.pumpWidget(
        host(const FreshnessBadge(Freshness(kind: FreshnessKind.fallback))),
      );
      expect(find.text('RSS'), findsOneWidget);
    });

    test('shortTime', () {
      expect(shortTime(null, now: now), isNull);
      expect(shortTime(now.subtract(const Duration(hours: 2)), now: now),
          '2 jam lalu');
      expect(shortTime(DateTime(2026, 12, 8, 9), now: now), 'Kemarin');
      expect(shortTime(DateTime(2026, 12, 1, 9), now: now), '1 Des');
    });

    test('detailTime adds the exact moment, without repeating the date', () {
      final recent = now.subtract(const Duration(hours: 2));
      expect(detailTime(recent, now: now), startsWith('2 jam lalu · '));
      expect(detailTime(DateTime(2026, 12, 1, 9, 5), now: now),
          '1 Des 2026, 09.05');
    });
  });

  group('OnboardingStore', () {
    test('finishing is remembered; the old key is honored', () async {
      SharedPreferences.setMockInitialValues({});
      expect(await OnboardingStore.isDone(), isFalse);
      await OnboardingStore.markDone();
      expect(await OnboardingStore.isDone(), isTrue);

      SharedPreferences.setMockInitialValues({'hasSeenOnboarding': true});
      expect(await OnboardingStore.isDone(), isTrue);
    });
  });
}

void contextMenuTests() {
  testWidgets('long press opens the context menu with its three actions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final article = Article(
      id: 'cm',
      title: 'Synthetic headline for the context menu',
      url: 'https://example.test/cm',
      excerpt: 'Synthetic excerpt.',
      publisher: const Publisher(name: 'Test Publisher'),
    );
    await tester.pumpWidget(
      host(ArticleRow(article: article, showExcerpt: true, onTap: () {})),
    );
    await tester.pump(const Duration(milliseconds: 300));
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Synthetic headline for the context menu')),
    );
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 700));
    expect(tester.takeException(), isNull);
    expect(find.text('Simpan'), findsOneWidget);
    expect(find.text('Bagikan'), findsOneWidget);
    expect(find.text('Buka sumber'), findsOneWidget);
  });
}
