import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:zernews/controllers/news_controller.dart';
import 'package:zernews/controllers/shell_controller.dart';
import 'package:zernews/pages/shell_page.dart';
import 'package:zernews/services/zernews_api.dart';
import 'package:zernews/theme/app_theme.dart';

import 'support/fakes.dart';

// Uses the synthetic FakeNewsApi: no network, no real articles.

void main() {
  final storage = StorageHarness();
  late FakeNewsApi api;

  setUpAll(storage.setUpAll);
  setUp(() async {
    await storage.init();
    Get.testMode = true;
    api = FakeNewsApi();
    Get.put<NewsApi>(api, permanent: true);
    Get.put(NewsController(api: api, storage: await storage.newBox()));
  });
  tearDown(() {
    Get.reset();
  });
  tearDownAll(storage.dispose);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
  }

  testWidgets('tabs keep their state and load lazily', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      GetMaterialApp(theme: ZerTheme.light, home: const ShellPage()),
    );
    await settle(tester);

    // Beranda is open; the other tabs are not built yet.
    expect(find.text('Test headline 0'), findsWidgets);
    expect(api.searchCalls, isEmpty);
    expect(api.latestCalls.where((c) => c.filters.section != null), isEmpty);

    // Cari: type a query.
    await tester.tap(find.bySemanticsLabel('Cari').last);
    await settle(tester);
    final field = find.byType(CupertinoSearchTextField);
    expect(field, findsOneWidget);
    await tester.enterText(field, 'jakarta');
    await tester.pump(const Duration(milliseconds: 700));
    await settle(tester);
    expect(api.searchCalls.single.q, 'jakarta');

    // Away to Beranda and back: query and results are still there.
    await tester.tap(find.bySemanticsLabel('Beranda').last);
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Cari').last);
    await settle(tester);
    expect(
      tester.widget<CupertinoSearchTextField>(field).controller!.text,
      'jakarta',
    );
    expect(api.searchCalls.length, 1);

    // Nusantara loads only when it is first opened.
    await tester.tap(find.bySemanticsLabel('Nusantara').last);
    await settle(tester);
    expect(
      api.latestCalls.where((c) => c.filters.section == 'indonesia').length,
      1,
    );
    expect(Get.find<ShellController>().currentTab.value, 2);
    expect(tester.takeException(), isNull);
  });
}
