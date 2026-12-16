import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'controllers/bookmark_controller.dart';
import 'controllers/display_controller.dart';
import 'controllers/learning_stats_controller.dart';
import 'controllers/progress_controller.dart';
import 'controllers/reading_controller.dart';
import 'controllers/topic_controller.dart';
import 'controllers/user_controller.dart';
import 'services/auth_service.dart';
import 'theme/bio_theme.dart';
import 'views/pages/app_shell.dart';
import 'views/pages/home_page.dart';
import 'views/pages/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Data lokal (progres, XP, bookmark) dimuat sebelum UI tampil.
  await Future.wait([
    ProgressController.init(),
    LearningStatsController.init(),
    BookmarkController.init(),
    DisplayController.init(),
    ReadingController.init(),
  ]);

  // Token valid & belum kedaluwarsa -> langsung ke aplikasi, selain itu landing.
  final loggedIn = await AuthService.isLoggedIn();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => TopicController()),
        ChangeNotifierProvider(create: (_) => UserController()),
      ],
      child: BioVerseApp(isLoggedIn: loggedIn),
    ),
  );
}

/// Scroll yang halus di semua platform: memantul lembut, bisa di-drag dengan
/// mouse/trackpad di web.
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());
}

class BioVerseApp extends StatelessWidget {
  const BioVerseApp({super.key, required this.isLoggedIn});

  final bool isLoggedIn;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(
        [DisplayController.themeMode, DisplayController.textScale],
      ),
      builder: (context, _) => _app(),
    );
  }

  Widget _app() {
    return MaterialApp(
      title: 'BioVerse',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const AppScrollBehavior(),
      theme: BioTheme.light(),
      darkTheme: BioTheme.dark(),
      themeMode: DisplayController.themeMode.value,
      // Ukuran huruf pilihan pengguna berlaku di semua halaman.
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(
            textScaler: AppTextScaler(
              media.textScaler,
              DisplayController.textScale.value,
            ),
          ),
          child: child!,
        );
      },
      // Splash beranimasi, lalu masuk ke landing / aplikasi.
      home: SplashScreen(
        next: (_) => isLoggedIn ? const AppShell() : const HomePage(),
      ),
    );
  }
}
