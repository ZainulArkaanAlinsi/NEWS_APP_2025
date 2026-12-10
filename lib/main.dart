import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Theme;
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import 'controllers/news_controller.dart';
import 'controllers/theme_controller.dart';
import 'pages/onboarding_page.dart';
import 'pages/shell_page.dart';
import 'services/zernews_api.dart';
import 'theme/app_theme.dart';
import 'utils/onboarding_store.dart';
import 'widgets/app_frame.dart';
import 'widgets/toast.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Storage is ready before the first frame, so there is no splash page:
  // the native splash covers the (short) init and we go straight to the
  // right screen.
  await GetStorage.init();
  final onboardingDone = await OnboardingStore.isDone();

  Get.put(ThemeController());
  Get.put<NewsApi>(ZernewsApi(), permanent: true);
  Get.put(NewsController());

  runApp(MyApp(showOnboarding: !onboardingDone));
}

/// iOS bounce on every platform, and drag-to-scroll with a mouse (web).
class _ZerScrollBehavior extends CupertinoScrollBehavior {
  const _ZerScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.stylus,
    PointerDeviceKind.trackpad,
  };
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.showOnboarding = false});

  final bool showOnboarding;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<ThemeController>(
      builder: (themeController) {
        return GetMaterialApp(
          title: 'ZerNews',
          debugShowCheckedModeBanner: false,
          theme: ZerTheme.light,
          darkTheme: ZerTheme.dark,
          themeMode: themeController.themeMode.value,
          scrollBehavior: const _ZerScrollBehavior(),
          // App-wide status bar style that follows the app theme. Without it
          // the white style set over the detail photo stays after leaving.
          builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
            value: Theme.of(context).brightness == Brightness.dark
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark,
            child: AppFrame(child: ToastHost(child: child!)),
          ),
          home: showOnboarding ? const OnboardingPage() : const ShellPage(),
        );
      },
    );
  }
}
