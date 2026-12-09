import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Logo resmi BioVerse (assets/image/bioverse_logo.png).
class BioLogo extends StatelessWidget {
  const BioLogo({super.key, this.size = 40});

  final double size;

  static const String asset = 'assets/image/bioverse_logo.png';

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      asset,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, _, _) =>
          Icon(Icons.eco_rounded, size: size, color: const Color(0xFF16A34A)),
    );
  }
}

/// Logo di dalam kotak putih membulat (untuk latar gelap / header).
class BioLogoBadge extends StatelessWidget {
  const BioLogoBadge({super.key, this.size = 38, this.radius});

  final double size;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius ?? size * 0.3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: size * 0.25,
            offset: Offset(0, size * 0.08),
          ),
        ],
      ),
      child: const FittedBox(child: BioLogo(size: 100)),
    );
  }
}

/// Loading kecil: logo BioVerse "bernapas" + cincin hijau berputar.
class BioLoader extends StatefulWidget {
  const BioLoader({super.key, this.size = 52, this.label});

  final double size;
  final String? label;

  @override
  State<BioLoader> createState() => _BioLoaderState();
}

class _BioLoaderState extends State<BioLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    final loader = SizedBox(
      width: s,
      height: s,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final breathe = 0.86 + 0.14 * math.sin(_c.value * math.pi * 2);
          final tilt = math.sin(_c.value * math.pi * 2) * 0.12;
          return Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size(s, s),
                painter: _RingPainter(_c.value),
              ),
              Transform.rotate(
                angle: tilt,
                child: Transform.scale(
                  scale: breathe,
                  child: BioLogo(size: s * 0.58),
                ),
              ),
            ],
          );
        },
      ),
    );

    if (widget.label == null) return loader;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        loader,
        const SizedBox(height: 10),
        Text(
          widget.label!,
          style: const TextStyle(
            color: Color(0xFF166534),
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final stroke = size.width * 0.06;
    final r = rect.deflate(stroke / 2);

    canvas.drawArc(
      r,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = const Color(0xFF22C55E).withValues(alpha: 0.14),
    );

    final start = t * math.pi * 2;
    canvas.drawArc(
      r,
      start,
      math.pi * 1.1,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = stroke
        ..shader = SweepGradient(
          startAngle: start,
          endAngle: start + math.pi * 1.1,
          colors: const [Color(0x0022C55E), Color(0xFF16A34A), Color(0xFFB4F25A)],
          transform: GradientRotation(start),
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.t != t;
}

/// Loading satu halaman penuh (di tengah).
class BioLoadingView extends StatelessWidget {
  const BioLoadingView({super.key, this.label = 'Memuat...', this.size = 56});

  final String? label;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Center(child: BioLoader(size: size, label: label));
  }
}
