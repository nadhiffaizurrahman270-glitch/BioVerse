import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../widgets/bio_logo.dart';

class _Slide {
  const _Slide({
    required this.title,
    required this.body,
    required this.icon,
    required this.color,
    this.useLogo = false,
  });

  final String title;
  final String body;
  final IconData icon;
  final Color color;
  final bool useLogo;
}

/// Pengenalan singkat untuk pengguna baru (4 layar, bisa dilewati).
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  static const String _doneKey = 'bioverse_onboarding_done';

  static Future<bool> isDone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_doneKey) ?? false;
  }

  static Future<void> markDone() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_doneKey, true);
  }

  /// Tampil SEKALI untuk pengguna baru.
  static Future<void> showIfNeeded(BuildContext context) async {
    if (await isDone()) return;
    if (!context.mounted) return;
    await replay(context);
  }

  /// Tampilkan lagi (mis. dari menu "Panduan Aplikasi").
  static Future<void> replay(BuildContext context) {
    return Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (_, _, _) => const OnboardingPage(),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
      ),
    );
  }

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  static const Color _green = Color(0xFF166534);
  static const Color _dark = Color(0xFF12372A);

  static const List<_Slide> _slides = [
    _Slide(
      title: 'Selamat datang di BioVerse',
      body: 'Belajar biologi jadi lebih seru: materi ringkas, video, kuis, '
          'dan tutor AI dalam satu aplikasi.',
      icon: Icons.eco_rounded,
      color: Color(0xFF16A34A),
      useLogo: true,
    ),
    _Slide(
      title: 'Belajar bertahap',
      body: 'Setiap topik punya jalur: Materi \u2192 Quiz \u2192 Materi \u2192 Quiz. '
          'Lulus quiz untuk membuka tahap berikutnya.',
      icon: Icons.route_rounded,
      color: Color(0xFF7C3AED),
    ),
    _Slide(
      title: 'Kumpulkan XP & jaga streak',
      body: 'Selesaikan quiz untuk XP, belajar tiap hari untuk menjaga streak, '
          'dan naik ke papan peringkat.',
      icon: Icons.local_fire_department_rounded,
      color: Color(0xFFF59E0B),
    ),
    _Slide(
      title: 'Tanya BioBot kapan saja',
      body: 'Bingung dengan materinya? BioBot, tutor AI, siap menjelaskan '
          'dengan bahasa yang mudah.',
      icon: Icons.smart_toy_rounded,
      color: Color(0xFF0EA5E9),
    ),
  ];

  final PageController _controller = PageController();
  int _index = 0;

  bool get _isLast => _index == _slides.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await OnboardingPage.markDone();
    if (mounted) Navigator.of(context).pop();
  }

  void _next() {
    if (_isLast) {
      _finish();
    } else {
      _controller.nextPage(
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Tombol kembali Android dianggap "lewati".
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) OnboardingPage.markDone();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF1FAF3),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
                child: Row(
                  children: [
                    const BioLogo(size: 30),
                    const SizedBox(width: 8),
                    const Text(
                      'BioVerse',
                      style: TextStyle(
                        color: _dark,
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                      ),
                    ),
                    const Spacer(),
                    AnimatedOpacity(
                      opacity: _isLast ? 0 : 1,
                      duration: const Duration(milliseconds: 200),
                      child: TextButton(
                        onPressed: _isLast ? null : _finish,
                        child: const Text('Lewati'),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _slides.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (context, i) => _SlideView(
                    slide: _slides[i],
                    index: i,
                    controller: _controller,
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _slides.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutCubic,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: i == _index ? 26 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _index ? _green : const Color(0xFFBFD8C7),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                child: SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: FilledButton(
                    onPressed: _next,
                    style: FilledButton.styleFrom(
                      backgroundColor: _green,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Text(
                      _isLast ? 'Mulai Belajar' : 'Lanjut',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlideView extends StatelessWidget {
  const _SlideView({
    required this.slide,
    required this.index,
    required this.controller,
  });

  final _Slide slide;
  final int index;
  final PageController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        // Posisi halaman saat digeser (efek parallax ringan).
        final page = (controller.hasClients && controller.position.haveDimensions)
            ? (controller.page ?? index.toDouble())
            : index.toDouble();
        final delta = (page - index).clamp(-1.0, 1.0);
        final visible = 1 - delta.abs();

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Transform.translate(
                offset: Offset(delta * -90, 0),
                child: Opacity(
                  opacity: visible,
                  child: Transform.scale(
                    scale: 0.85 + 0.15 * visible,
                    child: _Illustration(slide: slide),
                  ),
                ),
              ),
              const SizedBox(height: 34),
              Transform.translate(
                offset: Offset(delta * -40, 0),
                child: Opacity(
                  opacity: visible,
                  child: Column(
                    children: [
                      Text(
                        slide.title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFF12372A),
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        slide.body,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFF4B6355),
                          fontSize: 15.5,
                          height: 1.55,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Illustration extends StatelessWidget {
  const _Illustration({required this.slide});

  final _Slide slide;

  @override
  Widget build(BuildContext context) {
    final size = (MediaQuery.sizeOf(context).width * 0.62).clamp(180.0, 260.0);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: slide.color.withValues(alpha: 0.12),
            ),
          ),
          Container(
            width: size * 0.78,
            height: size * 0.78,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: slide.color.withValues(alpha: 0.25),
                  blurRadius: 30,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: slide.useLogo
                ? BioLogo(size: size * 0.5)
                : Icon(slide.icon, size: size * 0.4, color: slide.color),
          ),
          Positioned(
            top: size * 0.06,
            right: size * 0.08,
            child: _dot(size * 0.12, slide.color.withValues(alpha: 0.7)),
          ),
          Positioned(
            bottom: size * 0.1,
            left: size * 0.04,
            child: _dot(size * 0.08, slide.color.withValues(alpha: 0.45)),
          ),
        ],
      ),
    );
  }

  Widget _dot(double d, Color color) => Container(
        width: d,
        height: d,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      );
}
