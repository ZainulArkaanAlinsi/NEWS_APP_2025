import 'package:flutter/cupertino.dart';

import '../theme/tokens.dart';

/// `title3` heading with an optional trailing text button.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.actionLabel, this.onAction});

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final t = context.zer;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Z.pageInset, 0, Z.sm, Z.xs),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title, style: t.title3),
            ),
          ),
          if (actionLabel != null)
            CupertinoButton(
              minimumSize: const Size(Z.minTouch, Z.minTouch),
              padding: const EdgeInsets.symmetric(horizontal: Z.md),
              onPressed: onAction,
              child: Text(
                actionLabel!,
                style: t.callout.copyWith(color: t.accent),
              ),
            ),
        ],
      ),
    );
  }
}
