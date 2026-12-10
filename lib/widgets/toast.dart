import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Material, MaterialType;

import '../theme/glass_surface.dart';
import '../theme/tokens.dart';
import '../utils/article_actions.dart';

/// Shows `showAppMessage` toasts as a glass capsule above the tab bar.
/// Mount once, above the Navigator (MaterialApp.builder).
class ToastHost extends StatefulWidget {
  const ToastHost({super.key, required this.child});

  final Widget child;

  @override
  State<ToastHost> createState() => _ToastHostState();
}

class _ToastHostState extends State<ToastHost> {
  ToastMessage? _current;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    toastNotifier.addListener(_onToast);
  }

  void _onToast() {
    final next = toastNotifier.value;
    _timer?.cancel();
    setState(() => _current = next);
    if (next != null) {
      // A toast with an action stays longer so there is time to undo.
      final shown = Duration(seconds: next.onAction == null ? 3 : 5);
      _timer = Timer(shown, () {
        if (mounted) setState(() => _current = null);
      });
    }
  }

  @override
  void dispose() {
    toastNotifier.removeListener(_onToast);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.zer;
    final bottom =
        MediaQuery.paddingOf(context).bottom +
        Z.tabBarGap +
        Z.tabBarHeight +
        Z.md;
    final toast = _current;
    return Stack(
      children: [
        widget.child,
        Positioned(
          left: Z.pageInset,
          right: Z.pageInset,
          bottom: bottom,
          // The host sits above the Navigator, so no route gives it a text
          // style; without this Material the toast text falls back to the
          // debug monospace font.
          child: Material(
            type: MaterialType.transparency,
            child: IgnorePointer(
              ignoring: toast?.onAction == null,
              child: AnimatedSwitcher(
                duration: context.motion(Z.sheet),
                reverseDuration: context.motion(Z.state),
                switchInCurve: Z.curve,
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position: Tween(
                      begin: const Offset(0, 0.5),
                      end: Offset.zero,
                    ).animate(anim),
                    child: child,
                  ),
                ),
                child: toast == null
                    ? const SizedBox.shrink(key: ValueKey('none'))
                    : Align(
                        key: ValueKey(toast.id),
                        alignment: Alignment.bottomCenter,
                        child: Semantics(
                          liveRegion: true,
                          child: GlassSurface(
                            radius: Z.rPill,
                            // Same dense tint as the tab bar: on pages without
                            // a tab bar the toast floats over body text, which
                            // must not show through.
                            tint: t.barTint,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: Z.lg,
                                vertical: Z.md,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    toast.isError
                                        ? CupertinoIcons
                                              .exclamationmark_circle_fill
                                        : CupertinoIcons.checkmark_circle_fill,
                                    size: 18,
                                    color: toast.isError ? t.danger : t.success,
                                  ),
                                  const SizedBox(width: Z.sm),
                                  Flexible(
                                    child: Text(
                                      toast.text,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: t.callout.copyWith(
                                        color: t.label,
                                        decoration: TextDecoration.none,
                                      ),
                                    ),
                                  ),
                                  if (toast.onAction != null) ...[
                                    const SizedBox(width: Z.sm),
                                    CupertinoButton(
                                      minimumSize: const Size(
                                        Z.minTouch,
                                        Z.minTouch - Z.md,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: Z.sm,
                                      ),
                                      onPressed: () {
                                        toast.onAction!();
                                        toastNotifier.value = null;
                                      },
                                      child: Text(
                                        toast.actionLabel ?? 'Urungkan',
                                        style: t.callout.copyWith(
                                          color: t.accent,
                                          fontWeight: FontWeight.w600,
                                          decoration: TextDecoration.none,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
