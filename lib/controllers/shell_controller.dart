import 'package:get/get.dart';

/// Which tab of the root shell is open, plus one-shot requests from one tab
/// to another (Beranda -> Cari, Beranda -> a Nusantara section).
class ShellController extends GetxController {
  static const int home = 0;
  static const int search = 1;
  static const int nusantara = 2;
  static const int saved = 3;

  final currentTab = home.obs;

  /// Section key Nusantara should open; the page clears it once handled.
  final requestedSection = RxnString();

  /// Incremented to ask the search field for focus.
  final searchFocusRequest = 0.obs;

  void goTo(int tab) => currentTab.value = tab;

  void openSearch() {
    currentTab.value = search;
    searchFocusRequest.value++;
  }

  void openNusantara(String sectionKey) {
    requestedSection.value = sectionKey;
    currentTab.value = nusantara;
  }
}
