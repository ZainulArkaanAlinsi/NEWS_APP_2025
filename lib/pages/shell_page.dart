import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/shell_controller.dart';
import '../theme/glass_surface.dart';
import '../theme/tokens.dart';
import '../utils/haptics.dart';
import 'favorites_page.dart';
import 'home_page.dart';
import 'nusantara_page.dart';
import 'search_page.dart';

/// Root of the app: four tabs that keep their state, with a floating glass
/// tab bar above the content.
class ShellPage extends StatefulWidget {
  const ShellPage({super.key});

  @override
  State<ShellPage> createState() => _ShellPageState();
}

class _ShellPageState extends State<ShellPage> {
  late final ShellController shell;
  late final bool _ownsShell;
  final _visited = <int>{ShellController.home};

  @override
  void initState() {
    super.initState();
    _ownsShell = !Get.isRegistered<ShellController>();
    shell = _ownsShell
        ? Get.put(ShellController())
        : Get.find<ShellController>();
    ever<int>(shell.currentTab, (i) {
      if (mounted) setState(() => _visited.add(i));
    });
  }

  @override
  void dispose() {
    if (_ownsShell) Get.delete<ShellController>();
    super.dispose();
  }

  Widget _page(int i) {
    if (!_visited.contains(i)) return const SizedBox.shrink();
    return switch (i) {
      ShellController.home => const HomePage(),
      ShellController.search => const SearchPage(),
      ShellController.nusantara => const NusantaraPage(),
      _ => const FavoritesPage(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final t = context.zer;
    return Obx(() {
      final tab = shell.currentTab.value;
      return PopScope(
        canPop: tab == ShellController.home,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) shell.goTo(ShellController.home);
        },
        child: Scaffold(
          backgroundColor: t.background,
          resizeToAvoidBottomInset: false,
          body: Stack(
            children: [
              IndexedStack(
                index: tab,
                children: [for (var i = 0; i < 4; i++) _page(i)],
              ),
              Positioned(
                left: Z.xl,
                right: Z.xl,
                bottom: Z.tabBarGap + MediaQuery.paddingOf(context).bottom,
                child: _TabBar(current: tab, onSelect: shell.goTo),
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _TabBar extends StatelessWidget {
  const _TabBar({required this.current, required this.onSelect});

  final int current;
  final ValueChanged<int> onSelect;

  static const _items = [
    (CupertinoIcons.house, CupertinoIcons.house_fill, 'Beranda'),
    (CupertinoIcons.search, CupertinoIcons.search, 'Cari'),
    (CupertinoIcons.map, CupertinoIcons.map_fill, 'Nusantara'),
    (CupertinoIcons.bookmark, CupertinoIcons.bookmark_fill, 'Disimpan'),
  ];

  @override
  Widget build(BuildContext context) {
    final t = context.zer;
    return Container(
      height: Z.tabBarHeight,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Z.rTabBar),
        boxShadow: t.tabBarShadow,
      ),
      child: GlassSurface(
        radius: Z.rTabBar,
        tint: t.barTint,
        child: Row(
          children: [
            for (var i = 0; i < _items.length; i++)
              Expanded(
                child: _TabItem(
                  icon: i == current ? _items[i].$2 : _items[i].$1,
                  label: _items[i].$3,
                  selected: i == current,
                  onTap: () {
                    if (i != current) tick();
                    onSelect(i);
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.zer;
    final color = selected ? t.accent : t.secondaryLabel;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Z.xs),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 24, color: color),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    maxLines: 1,
                    style: t.caption.copyWith(
                      color: color,
                      fontSize: 11,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
