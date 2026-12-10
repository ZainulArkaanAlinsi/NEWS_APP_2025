import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import '../utils/haptics.dart';
import '../utils/onboarding_store.dart';
import 'shell_page.dart';

class _Slide {
  const _Slide(this.icon, this.title, this.message);
  final IconData icon;
  final String title;
  final String message;
}

const _slides = [
  _Slide(
    CupertinoIcons.news,
    'Kabar Indonesia dan dunia',
    'Berita terbaru dari penerbit tepercaya, dalam satu tempat.',
  ),
  _Slide(
    CupertinoIcons.search,
    'Cari lintas sumber',
    'Saring menurut lokasi, bahasa, kategori, dan tanggal.',
  ),
  _Slide(
    CupertinoIcons.checkmark_shield,
    'Selalu tahu sumbernya',
    'Setiap berita menampilkan penerbit asli dan tautan ke artikel '
        'lengkapnya.',
  ),
];

/// Three honest value statements. Finishing or skipping is remembered, so
/// it is not shown again.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _pages = PageController();
  int _index = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await OnboardingStore.markDone();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      CupertinoPageRoute<void>(builder: (_) => const ShellPage()),
    );
  }

  void _next() {
    if (_index == _slides.length - 1) {
      _finish();
      return;
    }
    tick();
    _pages.nextPage(
      duration: context.motion(Z.sheet),
      curve: Z.curve,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.zer;
    final last = _index == _slides.length - 1;
    return Scaffold(
      backgroundColor: t.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Z.xl, Z.sm, Z.sm, 0),
              child: Row(
                children: [
                  Text(
                    'ZerNews',
                    style: t.title3.copyWith(color: t.accent),
                  ),
                  const Spacer(),
                  CupertinoButton(
                    minimumSize: const Size(Z.minTouch, Z.minTouch),
                    onPressed: _finish,
                    child: Text(
                      'Lewati',
                      style: t.callout.copyWith(color: t.secondaryLabel),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pages,
                physics: const BouncingScrollPhysics(),
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (_, i) => _SlideView(_slides[i]),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _slides.length; i++)
                  AnimatedContainer(
                    duration: context.motion(Z.state),
                    curve: Z.curve,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _index ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _index ? t.accent : t.fill,
                      borderRadius: BorderRadius.circular(Z.rPill),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(Z.xl),
              child: SizedBox(
                width: double.infinity,
                child: CupertinoButton.filled(
                  color: t.accentFill,
                  minimumSize: const Size.fromHeight(Z.minTouch + 6),
                  borderRadius: BorderRadius.circular(Z.rField),
                  onPressed: _next,
                  child: Text(
                    last ? 'Mulai' : 'Lanjut',
                    style: t.headline.copyWith(color: t.onAccent),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlideView extends StatelessWidget {
  const _SlideView(this.slide);
  final _Slide slide;

  @override
  Widget build(BuildContext context) {
    final t = context.zer;
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: Z.xxxl),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: MediaQuery.sizeOf(context).height * 0.5,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: Z.xxl),
            Container(
              width: 112,
              height: 112,
              decoration: BoxDecoration(
                color: t.accentFill,
                shape: BoxShape.circle,
              ),
              child: Icon(slide.icon, size: 52, color: t.onAccent),
            ),
            const SizedBox(height: Z.xxxl),
            Semantics(
              header: true,
              child: Text(
                slide.title,
                textAlign: TextAlign.center,
                style: t.title1,
              ),
            ),
            const SizedBox(height: Z.md),
            Text(
              slide.message,
              textAlign: TextAlign.center,
              style: t.body.copyWith(color: t.secondaryLabel),
            ),
          ],
        ),
      ),
    );
  }
}
