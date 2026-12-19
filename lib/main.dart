import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'controllers/bookmark_controller.dart';
import 'controllers/display_controller.dart';
import 'controllers/learning_stats_controller.dart';
import 'controllers/last_page_controller.dart';
import 'controllers/path_progress_controller.dart';
import 'controllers/progress_controller.dart';
import 'controllers/reading_controller.dart';
import 'controllers/topic_controller.dart';
import 'controllers/user_controller.dart';
import 'services/auth_service.dart';
import 'services/progress_sync_service.dart';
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
    PathProgressController.init(),
    LastPageController.load(),
  ]);

  // Token valid & belum kedaluwarsa -> langsung ke aplikasi, selain itu landing.
  final loggedIn = await AuthService.isLoggedIn();

  // Sinkron progres (materi, kuis, XP) ke akun. Aman dipanggil berulang.
  if (loggedIn) ProgressSyncService.instance.start();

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

class BioVerseApp extends StatefulWidget {
  const BioVerseApp({super.key, required this.isLoggedIn});

  final bool isLoggedIn;

  @override
  State<BioVerseApp> createState() => _BioVerseAppState();
}

class _BioVerseAppState extends State<BioVerseApp>
    with SingleTickerProviderStateMixin {
  // durasi & kurva transisi tema. dipakai bareng sama MaterialApp
  // dan BioDarkness supaya jalannya sinkron
  static const Duration _themeDuration = Duration(milliseconds: 400);
  static const Curve _themeCurve = Curves.easeInOutCubic;

  // 0 = terang, 1 = gelap
  late final AnimationController _darkness = AnimationController(
    vsync: this,
    duration: _themeDuration,
    value: DisplayController.themeMode.value == ThemeMode.dark ? 1 : 0,
  );

  @override
  void initState() {
    super.initState();
    DisplayController.themeMode.addListener(_onThemeChanged);
  }

  @override
  void dispose() {
    DisplayController.themeMode.removeListener(_onThemeChanged);
    _darkness.dispose();
    super.dispose();
  }

  void _onThemeChanged() {
    final dark = DisplayController.themeMode.value == ThemeMode.dark;
    _darkness.animateTo(
      dark ? 1 : 0,
      duration: _themeDuration,
      curve: _themeCurve,
    );
  }

  // nunggu daftar materi ke-load dulu biar pas restore nggak kosong.
  // maksimal 6 detik, lewat dari itu ya lanjut aja
  Future<void> _preloadTopics() => context
      .read<TopicController>()
      .ensureLoaded()
      .timeout(const Duration(seconds: 6), onTimeout: () {});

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
      themeAnimationDuration: _themeDuration,
      themeAnimationCurve: _themeCurve,
      // Ukuran huruf pilihan pengguna berlaku di semua halaman.
      builder: (context, child) {
        final media = MediaQuery.of(context);
        final scaled = MediaQuery(
          data: media.copyWith(
            textScaler: AppTextScaler(
              media.textScaler,
              DisplayController.textScale.value,
            ),
          ),
          child: child!,
        );
        // cuma lapisan ini yang dibangun ulang tiap frame pas tema ganti
        return AnimatedBuilder(
          animation: _darkness,
          child: scaled,
          builder: (_, inner) => BioDarkness(
            value: _darkness.value,
            child: inner!,
          ),
        );
      },
      // Splash beranimasi, lalu masuk ke landing / aplikasi.
      home: SplashScreen(
        ready: widget.isLoggedIn ? _preloadTopics : null,
        next: (_) => widget.isLoggedIn
            ? AppShell(initialIndex: LastPageController.tab)
            : const HomePage(),
      ),
    );
  }
}
