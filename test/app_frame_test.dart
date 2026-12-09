import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zernews/theme/app_theme.dart';
import 'package:zernews/theme/tokens.dart';
import 'package:zernews/widgets/app_frame.dart';

Future<Size> _probe(WidgetTester tester, Size window) async {
  tester.view.physicalSize = window;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  late Size seen;
  await tester.pumpWidget(
    MaterialApp(
      theme: ZerTheme.light,
      builder: (context, child) => AppFrame(child: child!),
      home: Builder(
        builder: (context) {
          seen = MediaQuery.sizeOf(context);
          return const SizedBox.expand(key: Key('page'));
        },
      ),
    ),
  );
  expect(seen.width, tester.getSize(find.byKey(const Key('page'))).width);
  return seen;
}

void main() {
  testWidgets('wide window: app is a centered max-width column', (tester) async {
    final seen = await _probe(tester, const Size(1400, 900));
    expect(seen.width, Z.maxContentWidth);
    expect(seen.height, 900);
    final left = tester.getTopLeft(find.byKey(const Key('page'))).dx;
    expect(left, (1400 - Z.maxContentWidth) / 2);
  });

  testWidgets('phone window: untouched, full width', (tester) async {
    final seen = await _probe(tester, const Size(390, 844));
    expect(seen.width, 390);
  });
}
