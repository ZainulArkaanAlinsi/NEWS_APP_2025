import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:zernews/controllers/nusantara_controller.dart';

import 'support/fakes.dart';

void main() {
  setUp(() => Get.testMode = true);
  tearDown(Get.reset);

  test('sections load lazily, once, with their own section filter', () async {
    final api = FakeNewsApi()
      ..onLatest = (f, page) async =>
          fakePage(0, 2, hasMore: page == 1, origin: 'cache');
    final c = NusantaraController(api: api);

    await c.ensureLoaded('indonesia');
    expect(api.latestCalls.map((x) => x.filters.section), ['indonesia']);

    await c.ensureLoaded('indonesia'); // already loaded
    expect(api.latestCalls, hasLength(1));

    await c.ensureLoaded('asean');
    expect(api.latestCalls.map((x) => x.filters.section),
        ['indonesia', 'asean']);

    await c.loadMore('asean');
    expect(api.latestCalls.last.page, 2);
    expect(c.feed('dunia').loaded.value, isFalse);
  });
}
