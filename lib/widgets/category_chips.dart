// category_chips.dart - Updated with better responsive design
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/news_controller.dart';

class CategoryChips extends StatelessWidget {
  static const Color accentColor = Color(0xFF00ADB5);
  static const Color darkTextColor = Color(0xFF333333);
  static const Color lightBorderColor = Color(0xFFE0E0E0);

  final NewsController controller = Get.find<NewsController>();

  @override
  Widget build(BuildContext context) {
    final isTablet = MediaQuery.of(context).size.width > 600;
    final isDesktop = MediaQuery.of(context).size.width > 1200;

    return Container(
      height: isDesktop ? 65 : (isTablet ? 60 : 55),
      child: Obx(
        () => ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(
            horizontal: isDesktop ? 24 : (isTablet ? 20 : 16),
          ),
          itemCount: controller.categories.length,
          itemBuilder: (context, index) {
            final category = controller.categories[index];
            final isSelected =
                controller.selectedCategory.value == category.name;

            return Padding(
              padding: EdgeInsets.only(
                right: isDesktop ? 16 : (isTablet ? 14 : 12),
              ),
              child: _buildCategoryChip(category, isSelected, context),
            );
          },
        ),
      ),
    );
  }

  Widget _buildCategoryChip(
    dynamic category,
    bool isSelected,
    BuildContext context,
  ) {
    final isTablet = MediaQuery.of(context).size.width > 600;
    final isDesktop = MediaQuery.of(context).size.width > 1200;

    return AnimatedContainer(
      duration: Duration(milliseconds: 300),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: isSelected ? accentColor : Colors.white,
        borderRadius: BorderRadius.circular(isDesktop ? 32 : 28),
        border: Border.all(
          color: isSelected ? accentColor : lightBorderColor,
          width: isSelected ? 0 : 1.5,
        ),
        boxShadow: isSelected
            ? [
                BoxShadow(
                  color: accentColor.withOpacity(0.5),
                  blurRadius: 20,
                  offset: Offset(0, 8),
                ),
              ]
            : [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            controller.fetchNewsByCategory(category.name);
          },
          borderRadius: BorderRadius.circular(isDesktop ? 32 : 28),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isDesktop ? 24 : (isTablet ? 22 : 20),
              vertical: isDesktop ? 14 : (isTablet ? 12 : 10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: Duration(milliseconds: 300),
                  child: Icon(
                    category.icon,
                    size: isDesktop ? 20 : (isTablet ? 19 : 18),
                    color: isSelected
                        ? Colors.white
                        : darkTextColor.withOpacity(0.8),
                  ),
                ),
                SizedBox(width: isDesktop ? 12 : (isTablet ? 10 : 8)),
                AnimatedDefaultTextStyle(
                  duration: Duration(milliseconds: 300),
                  style: TextStyle(
                    fontSize: isDesktop ? 16 : (isTablet ? 15.5 : 15),
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                    color: isSelected ? Colors.white : darkTextColor,
                  ),
                  child: Text(category.displayName),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
