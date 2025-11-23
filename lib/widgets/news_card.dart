import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../models/article.dart';
import '../controllers/news_controller.dart';
import '../pages/detail_page.dart';

class NewsCard extends StatelessWidget {
  final Article article;
  final bool showFavoriteButton;
  final bool isGrid;

  NewsCard({
    Key? key,
    required this.article,
    this.showFavoriteButton = true,
    required this.isGrid,
  }) : super(key: key);

  void _navigateToDetail(BuildContext context) {
    Get.to(() => DetailPage(article: article));
  }

  Widget _buildImageContent(BuildContext context, double size) {
    return article.urlToImage != null && article.urlToImage!.isNotEmpty
        ? Image.network(
            article.urlToImage!,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                width: size,
                height: size,
                color: Colors.grey.shade300,
                child: Icon(
                  Icons.broken_image_rounded,
                  color: Colors.grey.shade500,
                ),
              );
            },
            loadingBuilder: (context, child, loadingProgress) {
              if (loadingProgress == null) return child;
              return Container(
                width: size,
                height: size,
                color: Colors.grey.shade300,
                child: Center(
                  child: CircularProgressIndicator(
                    value: loadingProgress.expectedTotalBytes != null
                        ? loadingProgress.cumulativeBytesLoaded /
                              loadingProgress.expectedTotalBytes!
                        : null,
                  ),
                ),
              );
            },
          )
        : Container(
            width: size,
            height: size,
            color: Colors.grey.shade300,
            child: Icon(Icons.article_rounded, color: Colors.grey.shade500),
          );
  }

  Widget _buildFooterSection(
    BuildContext context,
    bool isTablet,
    bool isDesktop,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          _formatDate(article.publishedAt),
          style: TextStyle(
            fontSize: isDesktop ? 12 : (isTablet ? 11 : 10),
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
          ),
        ),
        if (showFavoriteButton) _buildFavoriteButton(),
      ],
    );
  }

  Widget _buildFavoriteButton() {
    return GetBuilder<NewsController>(
      builder: (newsController) {
        final isFavorite = newsController.isFavorite(article);
        return IconButton(
          icon: Icon(
            isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            color: isFavorite ? Colors.red : Colors.grey,
            size: 20,
          ),
          onPressed: () {
            newsController.toggleFavorite(article);
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isTablet = MediaQuery.of(context).size.width > 600;
    final isDesktop = MediaQuery.of(context).size.width > 1200;

    return isGrid
        ? _buildGridCard(context, isTablet, isDesktop)
        : _buildListCard(context, isTablet, isDesktop);
  }

  Widget _buildListCard(BuildContext context, bool isTablet, bool isDesktop) {
    return Container(
      margin: EdgeInsets.only(bottom: isDesktop ? 20 : (isTablet ? 18 : 16)),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(
          isDesktop ? 20 : (isTablet ? 18 : 16),
        ),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).shadowColor.withOpacity(0.1),
            blurRadius: isDesktop ? 16 : (isTablet ? 14 : 12),
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _navigateToDetail(context),
          borderRadius: BorderRadius.circular(
            isDesktop ? 20 : (isTablet ? 18 : 16),
          ),
          child: Padding(
            padding: EdgeInsets.all(isDesktop ? 20 : (isTablet ? 18 : 16)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildImageSection(
                  context,
                  isDesktop ? 120 : (isTablet ? 110 : 100),
                ),
                SizedBox(width: isDesktop ? 20 : (isTablet ? 18 : 16)),
                Expanded(
                  child: _buildContentSection(context, isTablet, isDesktop),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGridCard(BuildContext context, bool isTablet, bool isDesktop) {
    return Container(
      margin: EdgeInsets.all(isDesktop ? 12 : (isTablet ? 10 : 8)),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(
          isDesktop ? 20 : (isTablet ? 18 : 16),
        ),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).shadowColor.withOpacity(0.1),
            blurRadius: isDesktop ? 16 : (isTablet ? 14 : 12),
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _navigateToDetail(context),
          borderRadius: BorderRadius.circular(
            isDesktop ? 20 : (isTablet ? 18 : 16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildGridImageSection(context, isTablet, isDesktop),
              Padding(
                padding: EdgeInsets.all(isDesktop ? 16 : (isTablet ? 14 : 12)),
                child: _buildContentSection(context, isTablet, isDesktop),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImageSection(BuildContext context, double size) {
    return Hero(
      tag: 'news_image_${article.url}',
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(isGrid ? 0 : 12),
          color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.3),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(isGrid ? 0 : 12),
          child: _buildImageContent(context, size),
        ),
      ),
    );
  }

  Widget _buildGridImageSection(
    BuildContext context,
    bool isTablet,
    bool isDesktop,
  ) {
    return Hero(
      tag: 'news_image_${article.url}',
      child: Container(
        width: double.infinity,
        height: isDesktop ? 180 : (isTablet ? 160 : 140),
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
          ),
          color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.3),
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
          ),
          child: _buildImageContent(
            context,
            isDesktop ? 180 : (isTablet ? 160 : 140),
          ),
        ),
      ),
    );
  }

  Widget _buildContentSection(
    BuildContext context,
    bool isTablet,
    bool isDesktop,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSourceInfo(context, isTablet, isDesktop),
            SizedBox(height: isDesktop ? 12 : (isTablet ? 10 : 8)),
            _buildTitle(context, isTablet, isDesktop),
          ],
        ),
        SizedBox(height: isDesktop ? 16 : (isTablet ? 14 : 12)),
        _buildFooterSection(context, isTablet, isDesktop),
      ],
    );
  }

  Widget _buildSourceInfo(BuildContext context, bool isTablet, bool isDesktop) {
    final sourceName = article.source.name.isNotEmpty
        ? article.source.name
        : 'Unknown Source';

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 10 : (isTablet ? 9 : 8),
        vertical: isDesktop ? 6 : (isTablet ? 5 : 4),
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
        borderRadius: BorderRadius.circular(isDesktop ? 8 : 6),
      ),
      child: Text(
        sourceName,
        style: TextStyle(
          fontSize: isDesktop ? 11 : (isTablet ? 10.5 : 10),
          fontWeight: FontWeight.w700,
          color: Theme.of(context).colorScheme.primary,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildTitle(BuildContext context, bool isTablet, bool isDesktop) {
    return Text(
      article.title,
      style:
          Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            height: 1.4,
            fontSize: isDesktop ? 17 : (isTablet ? 16.5 : 16),
          ) ??
          TextStyle(
            fontSize: isDesktop ? 17 : (isTablet ? 16.5 : 16),
            fontWeight: FontWeight.w600,
            height: 1.4,
          ),
      maxLines: isGrid ? 3 : 4,
      overflow: TextOverflow.ellipsis,
    );
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      final now = DateTime.now();
      final difference = now.difference(date);

      if (difference.inMinutes < 1) {
        return 'Just now';
      } else if (difference.inMinutes < 60) {
        return '${difference.inMinutes}m ago';
      } else if (difference.inHours < 24) {
        return '${difference.inHours}h ago';
      } else if (difference.inDays < 7) {
        return '${difference.inDays}d ago';
      } else if (difference.inDays < 30) {
        return '${(difference.inDays / 7).floor()}w ago';
      } else {
        return '${(difference.inDays / 30).floor()}mo ago';
      }
    } catch (e) {
      if (dateString.length > 10) {
        return dateString.substring(0, 10);
      }
      return 'Recent';
    }
  }
}
