import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import '../utils/article_actions.dart';

class ThemeController extends GetxController {
  var isDarkMode = false.obs;
  var systemTheme = true.obs; // Follow system theme by default

  final _storage = GetStorage();
  final _themeKey = 'isDarkMode';
  final _systemThemeKey = 'systemTheme';

  // Tambahkan themeMode sebagai Rx<ThemeMode>
  var themeMode = ThemeMode.system.obs;

  @override
  void onInit() {
    super.onInit();
    _loadThemePreferences();
  }

  // Load theme preferences from storage
  void _loadThemePreferences() {
    try {
      // Load dark mode preference
      final storedDarkMode = _storage.read(_themeKey);
      if (storedDarkMode != null) {
        isDarkMode.value = storedDarkMode;
      }

      // Load system theme preference
      final storedSystemTheme = _storage.read(_systemThemeKey);
      if (storedSystemTheme != null) {
        systemTheme.value = storedSystemTheme;
      }

      // Update themeMode berdasarkan preferences
      _updateThemeMode();
    } catch (e) {
      debugPrint('Error loading theme preferences: $e');
    }
  }

  // Update themeMode value
  void _updateThemeMode() {
    if (systemTheme.value) {
      themeMode.value = ThemeMode.system;
    } else {
      themeMode.value = isDarkMode.value ? ThemeMode.dark : ThemeMode.light;
    }
    _applyTheme();
  }

  // Save theme preferences to storage
  void _saveThemePreferences() {
    try {
      _storage.write(_themeKey, isDarkMode.value);
      _storage.write(_systemThemeKey, systemTheme.value);
    } catch (e) {
      debugPrint('Error saving theme preferences: $e');
    }
  }

  // Apply the current theme
  void _applyTheme() {
    if (systemTheme.value) {
      // Follow system theme
      Get.changeThemeMode(ThemeMode.system);
    } else {
      // Use manual selection
      Get.changeThemeMode(isDarkMode.value ? ThemeMode.dark : ThemeMode.light);
    }
  }

  // Toggle between dark and light mode
  void toggleTheme() {
    isDarkMode.value = !isDarkMode.value;
    systemTheme.value = false; // Disable system theme when manually toggling
    _updateThemeMode();
    _saveThemePreferences();
    _showThemeChangeSnackbar();
  }

  // Set specific theme
  void setTheme(bool darkMode, {bool useSystemTheme = false}) {
    isDarkMode.value = darkMode;
    systemTheme.value = useSystemTheme;
    _updateThemeMode();
    _saveThemePreferences();
  }

  // Enable system theme
  void enableSystemTheme() {
    systemTheme.value = true;
    _updateThemeMode();
    _saveThemePreferences();

    showAppMessage('System theme enabled');
  }

  // Disable system theme and use current selection
  void disableSystemTheme() {
    systemTheme.value = false;
    _updateThemeMode();
    _saveThemePreferences();
  }

  // Get current theme mode for UI indicators
  ThemeMode get currentThemeMode {
    if (systemTheme.value) {
      return ThemeMode.system;
    }
    return isDarkMode.value ? ThemeMode.dark : ThemeMode.light;
  }

  // Check if dark mode is active (considering system theme)
  bool get isDarkActive {
    if (systemTheme.value) {
      // Check system brightness using MediaQuery if context is available
      if (Get.context != null) {
        final mediaQuery = MediaQuery.of(Get.context!);
        return mediaQuery.platformBrightness == Brightness.dark;
      }
      // Fallback to platform brightness if context is not available
      return WidgetsBinding.instance.platformDispatcher.platformBrightness ==
          Brightness.dark;
    }
    return isDarkMode.value;
  }

  // Show theme change feedback
  void _showThemeChangeSnackbar() {
    final themeName = isDarkMode.value ? 'Dark' : 'Light';

    showAppMessage(
      systemTheme.value
          ? 'Following system theme'
          : '$themeName mode activated',
    );
  }

  // Reset to default theme (system theme)
  void resetToDefault() {
    systemTheme.value = true;
    _updateThemeMode();
    _saveThemePreferences();

    showAppMessage('Theme reset to default');
  }

  // Get theme info for settings page
  Map<String, dynamic> get themeInfo {
    return {
      'isDarkMode': isDarkMode.value,
      'systemTheme': systemTheme.value,
      'currentMode': isDarkActive ? 'Dark' : 'Light',
      'isFollowingSystem': systemTheme.value,
    };
  }

  // HAPUS BARIS INI: get themeMode => null;

  // Clean up
  @override
  void onClose() {
    _saveThemePreferences();
    super.onClose();
  }
}
