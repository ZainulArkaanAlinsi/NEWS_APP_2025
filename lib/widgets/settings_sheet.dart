import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/search_page_controller.dart';
import '../controllers/theme_controller.dart';
import '../theme/tokens.dart';
import '../utils/haptics.dart';
import 'segmented_control.dart';

enum _ThemeChoice { system, light, dark }

/// Settings sheet opened from the avatar button on Beranda.
Future<void> showSettingsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _SettingsSheet(),
  );
}

/// Shared by the sheet and the search tab; created on first use.
SearchPageController searchController() => Get.isRegistered<SearchPageController>()
    ? Get.find<SearchPageController>()
    : Get.put(SearchPageController());

class _SettingsSheet extends StatelessWidget {
  const _SettingsSheet();

  @override
  Widget build(BuildContext context) {
    final t = context.zer;
    final theme = Get.find<ThemeController>();
    final search = searchController();
    return SafeArea(
      bottom: false,
      child: Container(
        decoration: BoxDecoration(
          color: t.sheetBackground,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(Z.rSheet),
          ),
        ),
        padding: EdgeInsets.only(
          bottom: MediaQuery.paddingOf(context).bottom + Z.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: Z.sm),
            Container(
              width: 36,
              height: 5,
              decoration: BoxDecoration(
                color: t.tertiaryLabel,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(Z.xl, Z.xs, Z.sm, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text('Pengaturan', style: t.title3),
                  ),
                  CupertinoButton(
                    minimumSize: const Size(Z.minTouch, Z.minTouch),
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      'Selesai',
                      style: t.callout.copyWith(
                        color: t.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            CupertinoListSection.insetGrouped(
              backgroundColor: Colors.transparent,
              separatorColor: t.separator,
              header: Text('Tampilan', style: t.footnote),
              children: [
                CupertinoListTile(
                  backgroundColor: t.sheetGroup,
                  padding: const EdgeInsets.symmetric(
                    horizontal: Z.lg,
                    vertical: Z.md,
                  ),
                  title: Obx(() {
                    final mode = theme.currentThemeMode;
                    final value = switch (mode) {
                      ThemeMode.system => _ThemeChoice.system,
                      ThemeMode.light => _ThemeChoice.light,
                      ThemeMode.dark => _ThemeChoice.dark,
                    };
                    return SegmentedControl<_ThemeChoice>(
                      value: value,
                      options: const {
                        _ThemeChoice.system: 'Sistem',
                        _ThemeChoice.light: 'Terang',
                        _ThemeChoice.dark: 'Gelap',
                      },
                      onChanged: (v) => switch (v) {
                        _ThemeChoice.system => theme.setTheme(
                          false,
                          useSystemTheme: true,
                        ),
                        _ThemeChoice.light => theme.setTheme(false),
                        _ThemeChoice.dark => theme.setTheme(true),
                      },
                    );
                  }),
                ),
              ],
            ),
            CupertinoListSection.insetGrouped(
              backgroundColor: Colors.transparent,
              separatorColor: t.separator,
              header: Text('Pencarian', style: t.footnote),
              footer: Text(
                'Riwayat hanya disimpan di perangkat ini. Mematikannya juga '
                'menghapus riwayat yang ada.',
                style: t.caption,
              ),
              children: [
                CupertinoListTile(
                  backgroundColor: t.sheetGroup,
                  title: Text('Simpan riwayat pencarian', style: t.callout),
                  trailing: Obx(
                    () => CupertinoSwitch(
                      value: search.saveHistory.value,
                      activeTrackColor: t.accent,
                      onChanged: (v) {
                        tick();
                        search.setSaveHistory(v);
                      },
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
