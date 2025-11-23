import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:shimmer/shimmer.dart';
import '../controllers/news_controller.dart';
import '../controllers/theme_controller.dart';
import '../widgets/news_card.dart';
import '../widgets/category_chips.dart';
import 'search_page.dart';
import 'favorites_page.dart';
import 'trending_page.dart';
import 'latest_stories_page.dart';
import 'detail_page.dart';

class HomePage extends StatelessWidget {
  final NewsController newsController = Get.find<NewsController>();
  final ThemeController themeController = Get.find<ThemeController>();

  static const Color primaryColor = Color(0xFFFF6B6B);
  static const Color secondaryColor = Color(0xFF4ECDC4);
  static const Color accentColor = Color(0xFFFFD166);

  @override
  Widget build(BuildContext context) {
    final isTablet = MediaQuery.of(context).size.width > 600;
    final isDesktop = MediaQuery.of(context).size.width > 1200;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (newsController.articles.isEmpty) {
        newsController.fetchNews();
      }
    });

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async => await newsController.refreshNews(),
          color: primaryColor,
          backgroundColor: Theme.of(context).colorScheme.surface,
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              _buildModernAppBar(context, isTablet, isDesktop),
              SliverToBoxAdapter(child: SizedBox(height: isDesktop ? 24 : 16)),
              SliverToBoxAdapter(
                child: _buildBreakingNewsSection(context, isTablet, isDesktop),
              ),
              SliverToBoxAdapter(
                child: _buildQuickActions(context, isTablet, isDesktop),
              ),
              SliverToBoxAdapter(
                child: _buildCategorySection(context, isTablet, isDesktop),
              ),
              SliverToBoxAdapter(
                child: _buildLatestNewsHeader(context, isTablet, isDesktop),
              ),
              _buildNewsListSection(context, isTablet, isDesktop),
              SliverToBoxAdapter(
                child: SizedBox(height: isDesktop ? 120 : 100),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: _buildSmartFAB(),
    );
  }

  SliverAppBar _buildModernAppBar(
    BuildContext context,
    bool isTablet,
    bool isDesktop,
  ) {
    return SliverAppBar(
      expandedHeight: isDesktop ? 160 : (isTablet ? 140 : 120),
      floating: false,
      pinned: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      flexibleSpace: LayoutBuilder(
        builder: (context, constraints) {
          final top = constraints.biggest.height;
          final opacity =
              (top - kToolbarHeight) /
              ((isDesktop ? 160 : (isTablet ? 140 : 120)) - kToolbarHeight);

          return Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Theme.of(
                    context,
                  ).colorScheme.surface.withOpacity(opacity.clamp(0, 1)),
                  Theme.of(
                    context,
                  ).colorScheme.surface.withOpacity(opacity.clamp(0, 1) * 0.8),
                ],
              ),
              boxShadow: [
                if (opacity > 0.5)
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1 * opacity),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
              ],
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                isDesktop ? 32 : (isTablet ? 24 : 20),
                50 + (40 * (1 - opacity)),
                isDesktop ? 32 : (isTablet ? 24 : 20),
                16,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildBrandSection(context, opacity, isTablet, isDesktop),
                  _buildMenuButton(context, isTablet, isDesktop),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBrandSection(
    BuildContext context,
    double opacity,
    bool isTablet,
    bool isDesktop,
  ) {
    return Transform.translate(
      offset: Offset(0, -20 * (1 - opacity)),
      child: Row(
        children: [
          TweenAnimationBuilder(
            duration: const Duration(milliseconds: 800),
            tween: Tween<double>(begin: 0, end: 1),
            builder: (context, value, child) {
              return Transform.scale(
                scale: 0.8 + (0.2 * value),
                child: Container(
                  width: isDesktop ? 60 : (isTablet ? 55 : 50),
                  height: isDesktop ? 60 : (isTablet ? 55 : 50),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [primaryColor, secondaryColor],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: primaryColor.withOpacity(0.4 * value),
                        blurRadius: 15,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      'Z',
                      style: TextStyle(
                        fontSize: isDesktop ? 28 : (isTablet ? 26 : 24),
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          SizedBox(width: isDesktop ? 16 : (isTablet ? 14 : 12)),
          TweenAnimationBuilder(
            duration: const Duration(milliseconds: 600),
            tween: Tween<double>(begin: 0, end: 1),
            builder: (context, value, child) {
              return Opacity(
                opacity: value,
                child: Transform.translate(
                  offset: Offset(-20 * (1 - value), 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'ZerNews',
                        style: TextStyle(
                          fontSize: isDesktop ? 28 : (isTablet ? 26 : 24),
                          fontWeight: FontWeight.w800,
                          color: Theme.of(context).colorScheme.onSurface,
                          letterSpacing: 0.8,
                        ),
                      ),
                      Text(
                        'Stay Informed. Stay Ahead.',
                        style: TextStyle(
                          fontSize: isDesktop ? 12 : (isTablet ? 11 : 10),
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurface.withOpacity(0.6),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMenuButton(BuildContext context, bool isTablet, bool isDesktop) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.7),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: PopupMenuButton<int>(
        icon: Icon(
          Icons.menu_rounded,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          size: isDesktop ? 26 : (isTablet ? 25 : 24),
        ),
        tooltip: 'Menu',
        itemBuilder: (context) => [
          PopupMenuItem(
            value: 1,
            child: _buildMenuListItem(
              context: context,
              icon: Icons.search_rounded,
              title: 'Search News',
              color: Colors.blue,
            ),
          ),
          PopupMenuItem(
            value: 2,
            child: _buildMenuListItem(
              context: context,
              icon: Icons.favorite_rounded,
              title: 'My Favorites',
              color: Colors.pink,
            ),
          ),
          PopupMenuItem(
            value: 3,
            child: Obx(
              () => _buildMenuListItem(
                context: context,
                icon: themeController.isDarkMode.value
                    ? Icons.light_mode_rounded
                    : Icons.dark_mode_rounded,
                title: themeController.isDarkMode.value
                    ? 'Light Mode'
                    : 'Dark Mode',
                color: Colors.amber.shade700,
              ),
            ),
          ),
        ],
        onSelected: (value) {
          switch (value) {
            case 1:
              Get.to(() => SearchPage());
              break;
            case 2:
              Get.to(() => FavoritesPage());
              break;
            case 3:
              themeController.toggleTheme();
              break;
          }
        },
      ),
    );
  }

  Widget _buildMenuListItem({
    required BuildContext context,
    required IconData icon,
    required String title,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Text(
            title,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  // ADD MISSING METHODS

  Widget _buildQuickActions(
    BuildContext context,
    bool isTablet,
    bool isDesktop,
  ) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 32 : (isTablet ? 24 : 20),
        vertical: isDesktop ? 20 : (isTablet ? 16 : 12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildActionButton(
            context: context,
            icon: Icons.trending_up_rounded,
            label: 'Trending',
            color: secondaryColor,
            onTap: () => Get.to(() => TrendingPage()),
          ),
          _buildActionButton(
            context: context,
            icon: Icons.access_time_rounded,
            label: 'Latest',
            color: primaryColor,
            onTap: () => Get.to(() => LatestStoriesPage()),
          ),
          _buildActionButton(
            context: context,
            icon: Icons.bookmark_rounded,
            label: 'Saved',
            color: accentColor,
            onTap: () => Get.to(() => FavoritesPage()),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required BuildContext context,
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
              border: Border.all(color: color.withOpacity(0.3), width: 2),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategorySection(
    BuildContext context,
    bool isTablet,
    bool isDesktop,
  ) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 32 : (isTablet ? 24 : 20),
        vertical: isDesktop ? 16 : (isTablet ? 12 : 8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Categories',
            style: TextStyle(
              fontSize: isDesktop ? 20 : (isTablet ? 18 : 16),
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          CategoryChips(),
        ],
      ),
    );
  }

  Widget _buildLatestNewsHeader(
    BuildContext context,
    bool isTablet,
    bool isDesktop,
  ) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 32 : (isTablet ? 24 : 20),
        vertical: isDesktop ? 20 : (isTablet ? 16 : 12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Latest News',
            style: TextStyle(
              fontSize: isDesktop ? 22 : (isTablet ? 20 : 18),
              fontWeight: FontWeight.w800,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          GestureDetector(
            onTap: () => Get.to(() => LatestStoriesPage()),
            child: Text(
              'See All',
              style: TextStyle(
                fontSize: isDesktop ? 14 : (isTablet ? 13 : 12),
                fontWeight: FontWeight.w600,
                color: primaryColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNewsListSection(
    BuildContext context,
    bool isTablet,
    bool isDesktop,
  ) {
    return Obx(() {
      if (newsController.isLoading.value && newsController.articles.isEmpty) {
        return SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) =>
                _buildNewsShimmerItem(context, isTablet, isDesktop),
            childCount: 5,
          ),
        );
      }

      if (newsController.articles.isEmpty) {
        return SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.all(isDesktop ? 32 : (isTablet ? 24 : 20)),
            child: Column(
              children: [
                Icon(
                  Icons.article_rounded,
                  size: 64,
                  color: Colors.grey.shade400,
                ),
                const SizedBox(height: 16),
                Text(
                  'No articles found',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Try refreshing or check your connection',
                  style: TextStyle(color: Colors.grey.shade500),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        );
      }

      return SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
          final article = newsController.articles[index];
          return Padding(
            padding: EdgeInsets.fromLTRB(
              isDesktop ? 32 : (isTablet ? 24 : 20),
              0,
              isDesktop ? 32 : (isTablet ? 24 : 20),
              isDesktop ? 16 : (isTablet ? 12 : 8),
            ),
            child: NewsCard(article: article, isGrid: false),
          );
        }, childCount: newsController.articles.length),
      );
    });
  }

  Widget _buildBreakingNewsSection(
    BuildContext context,
    bool isTablet,
    bool isDesktop,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: isDesktop ? 32 : (isTablet ? 24 : 20),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildBreakingNewsBadge(context),
              Obx(() {
                if (newsController.isLoading.value) {
                  return _buildLoadingIndicator();
                }
                return const SizedBox();
              }),
            ],
          ),
        ),
        SizedBox(height: isDesktop ? 24 : (isTablet ? 20 : 16)),
        Obx(() {
          if (newsController.isLoading.value &&
              newsController.articles.isEmpty) {
            return _buildCarouselShimmer(context, isTablet, isDesktop);
          }
          if (newsController.articles.isEmpty) {
            return _buildEmptyCarousel(context, isTablet, isDesktop);
          }
          final articles = newsController.articles.take(5).toList();
          return _buildNewsCarousel(context, articles, isTablet, isDesktop);
        }),
      ],
    );
  }

  Widget _buildBreakingNewsBadge(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [primaryColor, Colors.orange],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.flash_on_rounded, color: Colors.white, size: 16),
          const SizedBox(width: 6),
          Text(
            'BREAKING NEWS',
            style: TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingIndicator() {
    return SizedBox(
      width: 20,
      height: 20,
      child: CircularProgressIndicator(
        strokeWidth: 2,
        valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
      ),
    );
  }

  Widget _buildCarouselShimmer(
    BuildContext context,
    bool isTablet,
    bool isDesktop,
  ) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 32 : (isTablet ? 24 : 20),
      ),
      child: CarouselSlider.builder(
        itemCount: 3,
        options: CarouselOptions(
          height: isDesktop ? 280 : (isTablet ? 250 : 220),
          autoPlay: true,
          viewportFraction: isDesktop ? 0.8 : (isTablet ? 0.85 : 0.9),
          enlargeCenterPage: true,
        ),
        itemBuilder: (context, index, realIndex) {
          return Shimmer.fromColors(
            baseColor: Colors.grey.shade300,
            highlightColor: Colors.grey.shade100,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyCarousel(
    BuildContext context,
    bool isTablet,
    bool isDesktop,
  ) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 32 : (isTablet ? 24 : 20),
      ),
      child: Container(
        height: isDesktop ? 280 : (isTablet ? 250 : 220),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.article_rounded, size: 48, color: Colors.grey.shade400),
            const SizedBox(height: 12),
            Text(
              'No breaking news',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNewsCarousel(
    BuildContext context,
    List<dynamic> articles,
    bool isTablet,
    bool isDesktop,
  ) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 32 : (isTablet ? 24 : 20),
      ),
      child: CarouselSlider.builder(
        itemCount: articles.length,
        options: CarouselOptions(
          height: isDesktop ? 280 : (isTablet ? 250 : 220),
          autoPlay: true,
          viewportFraction: isDesktop ? 0.8 : (isTablet ? 0.85 : 0.9),
          enlargeCenterPage: true,
        ),
        itemBuilder: (context, index, realIndex) {
          final article = articles[index];
          return GestureDetector(
            onTap: () => Get.to(() => DetailPage(article: article)),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                image: article.urlToImage != null
                    ? DecorationImage(
                        image: NetworkImage(article.urlToImage!),
                        fit: BoxFit.cover,
                      )
                    : null,
                color: article.urlToImage == null ? Colors.grey.shade300 : null,
              ),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [Colors.black.withOpacity(0.8), Colors.transparent],
                  ),
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      article.title ?? 'No Title',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      article.description ?? 'No Description',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 14,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildNewsShimmerItem(
    BuildContext context,
    bool isTablet,
    bool isDesktop,
  ) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        isDesktop ? 32 : (isTablet ? 24 : 20),
        0,
        isDesktop ? 32 : (isTablet ? 24 : 20),
        isDesktop ? 16 : (isTablet ? 12 : 8),
      ),
      child: Shimmer.fromColors(
        baseColor: Colors.grey.shade300,
        highlightColor: Colors.grey.shade100,
        child: Container(
          height: isDesktop ? 140 : (isTablet ? 130 : 120),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Widget _buildSmartFAB() {
    return Obx(() {
      final isTablet = MediaQuery.of(Get.context!).size.width > 600;
      final isDesktop = MediaQuery.of(Get.context!).size.width > 1200;

      return AnimatedSwitcher(
        duration: const Duration(milliseconds: 500),
        child: newsController.isLoading.value
            ? _buildLoadingFAB(isTablet, isDesktop)
            : _buildRefreshFAB(isTablet, isDesktop),
      );
    });
  }

  Widget _buildLoadingFAB(bool isTablet, bool isDesktop) {
    return FloatingActionButton(
      onPressed: null,
      backgroundColor: Colors.grey.shade300,
      foregroundColor: Colors.grey.shade600,
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(isDesktop ? 20 : 16),
      ),
      child: SizedBox(
        width: isDesktop ? 28 : (isTablet ? 26 : 24),
        height: isDesktop ? 28 : (isTablet ? 26 : 24),
        child: CircularProgressIndicator(
          strokeWidth: 2,
          valueColor: AlwaysStoppedAnimation<Color>(Colors.grey.shade600),
        ),
      ),
    );
  }

  Widget _buildRefreshFAB(bool isTablet, bool isDesktop) {
    return FloatingActionButton(
      onPressed: _handleRefresh,
      backgroundColor: primaryColor,
      foregroundColor: Colors.white,
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(isDesktop ? 20 : 16),
      ),
      child: Icon(
        Icons.refresh_rounded,
        size: isDesktop ? 28 : (isTablet ? 26 : 24),
      ),
    );
  }

  void _handleRefresh() {
    newsController.refreshNews();
    Get.snackbar(
      'Refreshing',
      'Getting latest updates...',
      backgroundColor: primaryColor,
      colorText: Colors.white,
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(seconds: 2),
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
      icon: const Icon(Icons.refresh_rounded, color: Colors.white),
    );
  }
}
