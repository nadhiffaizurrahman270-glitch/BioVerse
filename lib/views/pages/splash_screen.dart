import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../widgets/bio_logo.dart';
import '../../theme/bio_theme.dart';

/// Layar penyambutan beranimasi sebelum landing page / aplikasi tampil.
/// Ketuk layar untuk melewati.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.next, this.ready});

  /// Halaman tujuan setelah animasi selesai.
  final WidgetBuilder next;

  // opsional: kerjaan yang mesti kelar dulu sebelum pindah (misal load materi).
  // splash tetap tampil selama nunggu
  final Future<void> Function()? ready;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const Color _green = Color(0xFF166534);
  static const Color _dark = Color(0xFF12372A);

  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3000),
  );

  late final Animation<double> _logoScale = CurvedAnimation(
    parent: _c,
    curve: const Interval(0.0, 0.42, curve: Curves.elasticOut),
  );
  late final Animation<double> _logoFade = CurvedAnimation(
    parent: _c,
    curve: const Interval(0.0, 0.16, curve: Curves.easeOut),
  );
  late final Animation<double> _title = CurvedAnimation(
    parent: _c,
    curve: const Interval(0.36, 0.64, curve: Curves.easeOutCubic),
  );
  late final Animation<double> _tagline = CurvedAnimation(
    parent: _c,
    curve: const Interval(0.52, 0.80, curve: Curves.easeOutCubic),
  );
  late final Animation<double> _bar = CurvedAnimation(
    parent: _c,
    curve: const Interval(0.15, 0.95, curve: Curves.easeInOutCubic),
  );

  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _c.forward().whenComplete(_goNext);
  }

  Future<void> _goNext() async {
    if (_navigated || !mounted) return;
    _navigated = true;
    // nunggu dulu kalau ada yang mesti disiapin
    await widget.ready?.call();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 750),
        pageBuilder: (context, _, _) => widget.next(context),
        transitionsBuilder: (context, animation, _, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 1.04, end: 1.0).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final logoSize = (width * 0.38).clamp(120.0, 200.0);

    return Scaffold(
      backgroundColor: context.bg(const Color(0xFFF1FAF3)),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _goNext,
        child: Stack(
          children: [
            // gelembung / sel melayang di latar
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _c,
                builder: (_, _) => CustomPaint(painter: _BubblesPainter(_c.value)),
              ),
            ),
            SafeArea(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // logo + cincin gelombang
                    SizedBox(
                      width: logoSize * 1.9,
                      height: logoSize * 1.9,
                      child: AnimatedBuilder(
                        animation: _c,
                        builder: (context, _) {
                          return Stack(
                            alignment: Alignment.center,
                            children: [
                              CustomPaint(
                                size: Size.square(logoSize * 1.9),
                                painter: _PulsePainter(_c.value, logoSize),
                              ),
                              Opacity(
                                opacity: _logoFade.value,
                                child: Transform.scale(
                                  scale: 0.4 + 0.6 * _logoScale.value,
                                  child: Transform.rotate(
                                    angle: (1 - _logoScale.value) * -0.5,
                                    child: BioLogo(size: logoSize),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    FadeTransition(
                      opacity: _title,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.4),
                          end: Offset.zero,
                        ).animate(_title),
                        child: Text(
                          'BioVerse',
                          style: TextStyle(
                            fontSize: 38,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                            color: context.fg(_dark),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    FadeTransition(
                      opacity: _tagline,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.6),
                          end: Offset.zero,
                        ).animate(_tagline),
                        child: Text(
                          'Explore life. Understand science.',
                          style: TextStyle(
                            fontSize: 14,
                            color: context.fg(const Color(0xFF4B6355)),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 34),
                    // bar loading tipis
                    FadeTransition(
                      opacity: _logoFade,
                      child: SizedBox(
                        width: math.min(180, width * 0.5),
                        height: 4,
                        child: AnimatedBuilder(
                          animation: _bar,
                          builder: (_, _) => ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: _bar.value,
                              backgroundColor: context.bg(const Color(0xFFD9F2E1)),
                              valueColor: const AlwaysStoppedAnimation<Color>(_green),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PulsePainter extends CustomPainter {
  _PulsePainter(this.t, this.logoSize);

  final double t;
  final double logoSize;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    // dua gelombang cincin yang membesar lalu memudar
    for (var i = 0; i < 2; i++) {
      final p = ((t * 1.6) - i * 0.25).clamp(0.0, 1.0);
      if (p <= 0) continue;
      final radius = logoSize * (0.45 + 0.5 * p);
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..color = const Color(0xFF22C55E).withValues(alpha: (1 - p) * 0.35),
      );
    }
    // halo lembut di belakang logo
    canvas.drawCircle(
      center,
      logoSize * 0.62,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.9 * math.min(1, t * 4))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 22),
    );
  }

  @override
  bool shouldRepaint(covariant _PulsePainter old) => old.t != t;
}

class _BubblesPainter extends CustomPainter {
  _BubblesPainter(this.t);

  final double t;

  static const int _count = 12;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (var i = 0; i < _count; i++) {
      final seed = i * 97.13;
      final baseX = (math.sin(seed) * 0.5 + 0.5);
      final speed = 0.25 + (i % 5) * 0.08;
      final phase = (i * 0.173) % 1.0;
      final p = (t * speed + phase) % 1.0; // 0..1 naik dari bawah ke atas
      final x = size.width * baseX + math.sin((t + i) * 2.4) * 14;
      final y = size.height * (1.1 - p * 1.25);
      final r = 10.0 + (i % 4) * 9;
      final fade = math.sin(p * math.pi).clamp(0.0, 1.0);
      paint.color = const Color(0xFF22C55E).withValues(alpha: 0.10 * fade);
      canvas.drawCircle(Offset(x, y), r, paint);
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFF16A34A).withValues(alpha: 0.22 * fade);
      canvas.drawCircle(Offset(x, y), r, paint);
      paint.style = PaintingStyle.fill;
    }
  }

  @override
  bool shouldRepaint(covariant _BubblesPainter old) => old.t != t;
}
