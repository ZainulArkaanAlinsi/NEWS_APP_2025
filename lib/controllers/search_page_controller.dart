import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:zernews/controllers/news_controller.dart';

class SearchPageController extends GetxController {
  final TextEditingController searchTextController = TextEditingController();
  final FocusNode searchFocusNode = FocusNode();

  final RxList<String> recentSearches = <String>[].obs;
  final RxBool isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    _loadRecentSearches();
  }

  void _loadRecentSearches() {
    recentSearches.assignAll(['Technology', 'Flutter', 'AI', 'Startup']);
  }

  void performSearch(String query) {
    final trimmedQuery = query.trim();
    if (trimmedQuery.isEmpty) return;

    searchTextController.text = trimmedQuery;

    // Add to recent searches
    if (!recentSearches.contains(trimmedQuery)) {
      recentSearches.insert(0, trimmedQuery);
      if (recentSearches.length > 8) {
        recentSearches.removeLast();
      }
    }

    // Perform search using NewsController
    final newsController = Get.find<NewsController>();
    newsController.searchNews(trimmedQuery);

    searchFocusNode.unfocus();
  }

  void clearSearch() {
    searchTextController.clear();
    searchFocusNode.requestFocus();
    Get.find<NewsController>().clearSearch();
  }

  void removeRecentSearch(String search) {
    recentSearches.remove(search);
  }

  @override
  void onClose() {
    searchTextController.dispose();
    searchFocusNode.dispose();
    super.onClose();
  }
}
