import 'dart:async';

import 'package:flutter/cupertino.dart';

import '../theme/tokens.dart';

/// Shown under a loading skeleton. Stays empty for [delay], then explains
/// the wait: the free Render plan sleeps when idle and the first request
/// can take close to a minute. Unmounting (data arrived) cancels it.
class SlowLoadNotice extends StatefulWidget {
  const SlowLoadNotice({super.key, this.delay = const Duration(seconds: 5)});

  final Duration delay;

  static const message =
      'Server lagi bangun, biasanya kurang dari 1 menit. Berita muncul otomatis.';

  @override
  State<SlowLoadNotice> createState() => _SlowLoadNoticeState();
}

class _SlowLoadNoticeState extends State<SlowLoadNotice> {
  Timer? _timer;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.delay, () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();
    final t = context.zer;
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Z.xxxl, Z.lg, Z.xxxl, Z.sm),
        child: Text(
          SlowLoadNotice.message,
          style: t.footnote.copyWith(color: t.secondaryLabel),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
