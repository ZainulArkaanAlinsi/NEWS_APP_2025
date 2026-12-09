import 'package:flutter/cupertino.dart';

import '../theme/tokens.dart';
import 'pressable.dart';

/// iOS search field: `fill` background, magnifier, clear button.
class SearchField extends StatelessWidget {
  const SearchField({
    super.key,
    required this.controller,
    this.focusNode,
    this.onChanged,
    this.onSubmitted,
    this.height = Z.fieldHeight,
    this.placeholder = 'Cari berita, topik, atau penerbit',
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final double height;
  final String placeholder;

  @override
  Widget build(BuildContext context) {
    final t = context.zer;
    return SizedBox(
      height: height,
      child: CupertinoSearchTextField(
        controller: controller,
        focusNode: focusNode,
        placeholder: placeholder,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        style: t.callout.copyWith(fontSize: 17),
        placeholderStyle: t.callout.copyWith(
          fontSize: 17,
          color: t.tertiaryLabel,
        ),
        backgroundColor: t.fill,
        itemColor: t.secondaryLabel,
        borderRadius: BorderRadius.circular(Z.rField),
        padding: const EdgeInsetsDirectional.symmetric(horizontal: Z.md),
        prefixInsets: const EdgeInsetsDirectional.only(start: Z.xs),
        suffixInsets: const EdgeInsetsDirectional.only(end: Z.xs),
        itemSize: 20,
        suffixMode: OverlayVisibilityMode.editing,
        autocorrect: false,
      ),
    );
  }
}

/// Looks like a [SearchField] but only opens the search tab.
class SearchPill extends StatelessWidget {
  const SearchPill({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.zer;
    return Pressable(
      onTap: onTap,
      semanticLabel: 'Cari berita',
      child: Container(
        height: Z.fieldHeight,
        padding: const EdgeInsets.symmetric(horizontal: Z.md),
        decoration: BoxDecoration(
          color: t.fill,
          borderRadius: BorderRadius.circular(Z.rField),
        ),
        child: Row(
          children: [
            Icon(CupertinoIcons.search, size: 20, color: t.secondaryLabel),
            const SizedBox(width: Z.sm),
            Expanded(
              child: Text(
                'Cari berita, topik, atau penerbit',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.callout.copyWith(
                  fontSize: 17,
                  color: t.tertiaryLabel,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
