import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/last_page_controller.dart';
import '../../controllers/topic_controller.dart';
import '../../controllers/user_controller.dart';
import '../../screens/ai_tutor_screen.dart';
import '../../services/auth_service.dart';
import '../../services/progress_sync_service.dart';
import '../widgets/bio_logo.dart';
import 'account_page.dart';
import 'dashboard_page.dart';
import 'explore_page.dart';
import 'home_page.dart';
import 'login_page.dart';
import 'progress_page.dart';
import '../../theme/bio_theme.dart';

/// Kerangka utama setelah login.
///
/// * Layar sempit (HP): bar navigasi di BAWAH (Beranda, Materi, AI Tutor,
///   Progres, Profil).
/// * Layar lebar (tablet/desktop/web): navigation rail di sisi kiri.
class AppShell extends StatefulWidget {
  const AppShell({super.key, this.initialIndex = 0});

  final int initialIndex;

  static const int tabHome = 0;
  static const int tabLearn = 1;
  static const int tabAi = 2;
  static const int tabProgress = 3;
  static const int tabProfile = 4;

  /// Pindah tab dari halaman mana pun di dalam shell.
  static void goToTab(BuildContext context, int index) {
    context.findAncestorStateOfType<_AppShellState>()?._select(index);
  }

  /// Keluar akun dan kembali ke halaman awal.
  static Future<void> logout(BuildContext context) async {
    final navigator = Navigator.of(context);
    final users = context.read<UserController>();
    // Simpan perubahan terakhir ke akun, lalu kosongkan data di perangkat ini
    // supaya akun lain tidak mewarisinya. Jika gagal tersimpan, data dibiarkan.
    final synced = await ProgressSyncService.instance.flushAndStop();
    if (synced) await ProgressSyncService.instance.clearLocal();
    await AuthService.logout();
    await users.clear();
    // hapus penanda halaman terakhir biar akun berikutnya nggak kebawa
    await LastPageController.reset();
    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const HomePage()),
      (_) => false,
    );
  }

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const double _railBreakpoint = 700;
  static const Color _green = Color(0xFF166534);

  late int _index = widget.initialIndex.clamp(0, 4);
  bool _redirecting = false;

  static const _destinations = <_Dest>[
    _Dest('Beranda', Icons.home_outlined, Icons.home_rounded),
    _Dest('Materi', Icons.menu_book_outlined, Icons.menu_book_rounded),
    _Dest('AI Tutor', Icons.smart_toy_outlined, Icons.smart_toy_rounded),
    _Dest('Progres', Icons.insights_outlined, Icons.insights_rounded),
    _Dest('Profil', Icons.person_outline_rounded, Icons.person_rounded),
  ];

  @override
  void initState() {
    super.initState();
    // Mulai sinkron progres ke akun (penting tepat setelah login).
    ProgressSyncService.instance.start();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<UserController>().load();
      context.read<TopicController>().ensureLoaded();
      _resumeLastPage();
    });
  }

  void _select(int index) {
    if (index == _index) return;
    setState(() => _index = index);
    // simpen tab terakhir, biar abis refresh balik ke tab yang sama
    LastPageController.setTab(index);
  }

  // abis refresh, buka lagi halaman terakhir (materi / tahap / kuis / edit profil)
  void _resumeLastPage() {
    final resume = LastPageController.resumeFor(
      context.read<TopicController>().topics,
    );
    if (resume != null) {
      LastPageController.openTopic(
        context,
        resume.topic,
        readMode: resume.readMode,
        fade: true,
        stage: resume.stage,
        quiz: resume.quiz,
      );
      return;
    }
    if (LastPageController.profileOpen) {
      LastPageController.openProfile(context, fade: true);
    }
  }

  void _handleExpiredSession() {
    if (_redirecting) return;
    _redirecting = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginPage()),
        (_) => false,
      );
      messenger.showSnackBar(
        const SnackBar(content: Text('Sesi berakhir. Silakan login kembali.')),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (context.select<UserController, bool>((u) => u.sessionExpired)) {
      _handleExpiredSession();
    }

    final wide = MediaQuery.sizeOf(context).width >= _railBreakpoint;

    // Keyboard terbuka -> sembunyikan bottom bar agar tidak naik menutupi input.
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    final body = _TabStack(
      index: _index,
      children: const [
        DashboardPage(),
        ExplorePage(embedded: true),
        AiTutorScreen(embedded: true),
        ProgressPage(embedded: true),
        AccountPage(),
      ],
    );

    return PopScope(
      // Tombol back Android: dari tab mana pun kembali ke Beranda dulu.
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _select(0);
      },
      child: Scaffold(
        backgroundColor: context.bg(Color(0xFFF1F5F2)),
        // Tiap tab (Scaffold di dalamnya) yang menangani keyboard sendiri.
        resizeToAvoidBottomInset: false,
        body: wide
            ? Row(
                children: [
                  SafeArea(
                    right: false,
                    child: NavigationRail(
                      selectedIndex: _index,
                      onDestinationSelected: _select,
                      labelType: NavigationRailLabelType.all,
                      backgroundColor: context.bg(Colors.white),
                      indicatorColor: context.bg(Color(0xFFD9F2E1)),
                      selectedIconTheme: IconThemeData(color: context.fg(_green)),
                      selectedLabelTextStyle: TextStyle(
                        color: context.fg(_green),
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                      leading: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: BioLogo(size: 36),
                      ),
                      destinations: [
                        for (final d in _destinations)
                          NavigationRailDestination(
                            icon: Icon(d.icon),
                            selectedIcon: Icon(d.selectedIcon),
                            label: Text(d.label),
                          ),
                      ],
                    ),
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: body),
                ],
              )
            : body,
        bottomNavigationBar: (wide || keyboardOpen)
            ? null
            : NavigationBarTheme(
                data: NavigationBarThemeData(
                  backgroundColor: context.bg(Colors.white),
                  indicatorColor: context.bg(Color(0xFFD9F2E1)),
                  height: 66,
                  labelTextStyle: WidgetStateProperty.resolveWith((states) {
                    final selected = states.contains(WidgetState.selected);
                    return TextStyle(
                      fontSize: 11.5,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: context.fg(selected ? _green : const Color(0xFF68766D)),
                    );
                  }),
                  iconTheme: WidgetStateProperty.resolveWith((states) {
                    return IconThemeData(
                      color: states.contains(WidgetState.selected)
                          ? context.fg(_green)
                          : context.fg(const Color(0xFF68766D)),
                    );
                  }),
                ),
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.15,
                  child: NavigationBar(
                  selectedIndex: _index,
                  onDestinationSelected: _select,
                  labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                  destinations: [
                    for (final d in _destinations)
                      NavigationDestination(
                        icon: Icon(d.icon),
                        selectedIcon: Icon(d.selectedIcon),
                        label: d.label,
                      ),
                  ],
                ),
                ),
              ),
      ),
    );
  }
}

class _Dest {
  const _Dest(this.label, this.icon, this.selectedIcon);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}


/// Tumpukan tab dengan transisi fade + geser tipis (state tiap tab tetap
/// terjaga). Animasi di tab yang tidak aktif dihentikan agar hemat baterai.
class _TabStack extends StatelessWidget {
  const _TabStack({required this.index, required this.children});

  final int index;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        for (var i = 0; i < children.length; i++)
          Positioned.fill(
            child: IgnorePointer(
              ignoring: i != index,
              child: AnimatedOpacity(
                opacity: i == index ? 1 : 0,
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                child: AnimatedSlide(
                  offset: i == index ? Offset.zero : const Offset(0, 0.02),
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  child: TickerMode(
                    enabled: i == index,
                    child: children[i],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
