import 'dart:math';

import 'package:flutter/material.dart';

/// Latar belakang sel yang melayang.
///
/// Digambar dengan satu [CustomPainter] (bukan puluhan widget ber-BoxShadow
/// yang dibangun ulang tiap frame), jadi ringan di HP dan browser mobile.
/// Di perangkat dengan mouse, sel menjauh saat kursor mendekat.
class CellBackground extends StatefulWidget {
  const CellBackground({super.key});

  @override
  State<CellBackground> createState() => _CellBackgroundState();
}

class _CellBackgroundState extends State<CellBackground>
    with SingleTickerProviderStateMixin {
  final Random _random = Random();
  late final List<_Cell> _cells;
  late final AnimationController _controller;
  Offset? _pointer; // posisi kursor dalam koordinat 0..1

  @override
  void initState() {
    super.initState();
    _cells = List.generate(
      14,
      (_) => _Cell(
        x: _random.nextDouble(),
        y: _random.nextDouble(),
        size: 30 + _random.nextDouble() * 50,
        speed: 0.00012 + _random.nextDouble() * 0.0002,
        direction: _random.nextDouble() * pi * 2,
        opacity: 0.12 + _random.nextDouble() * 0.18,
      ),
    );
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat();
    _controller.addListener(_step);
  }

  void _step() {
    for (final c in _cells) {
      var dx = cos(c.direction) * c.speed;
      var dy = sin(c.direction) * c.speed;

      final p = _pointer;
      if (p != null) {
        final away = Offset(c.x - p.dx, c.y - p.dy);
        final dist = away.distance;
        if (dist < 0.12 && dist > 0.0001) {
          dx += away.dx / dist * 0.004;
          dy += away.dy / dist * 0.004;
        }
      }

      c.x += dx;
      c.y += dy;
      if (c.x < -0.1) c.x = 1.1;
      if (c.x > 1.1) c.x = -0.1;
      if (c.y < -0.1) c.y = 1.1;
      if (c.y > 1.1) c.y = -0.1;
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_step);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onHover: (event) {
        final size = context.size;
        if (size == null || size.isEmpty) return;
        _pointer = Offset(
          event.localPosition.dx / size.width,
          event.localPosition.dy / size.height,
        );
      },
      onExit: (_) => _pointer = null,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _CellPainter(_cells, _controller),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _CellPainter extends CustomPainter {
  _CellPainter(this.cells, Listenable repaint) : super(repaint: repaint);

  final List<_Cell> cells;

  static const _bg = Color(0xFF052E16);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = _bg);

    final fill = Paint();
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final nucleus = Paint();

    for (final c in cells) {
      final center = Offset(size.width * c.x, size.height * c.y);
      final r = c.size / 2;

      fill.color = const Color(0xFF86EFAC).withValues(alpha: c.opacity);
      canvas.drawCircle(center, r, fill);

      // Halo lembut tanpa blur (jauh lebih murah daripada BoxShadow).
      fill.color = const Color(0xFF22C55E).withValues(alpha: c.opacity * 0.25);
      canvas.drawCircle(center, r * 1.35, fill);

      stroke.color = const Color(0xFFBBF7D0).withValues(alpha: c.opacity + 0.1);
      canvas.drawCircle(center, r, stroke);

      nucleus.color = const Color(0xFF15803D).withValues(alpha: c.opacity + 0.1);
      canvas.drawCircle(center, r * 0.35, nucleus);
    }
  }

  @override
  bool shouldRepaint(covariant _CellPainter oldDelegate) => false;
}

class _Cell {
  double x;
  double y;
  final double size;
  final double speed;
  final double direction;
  final double opacity;

  _Cell({
    required this.x,
    required this.y,
    required this.size,
    required this.speed,
    required this.direction,
    required this.opacity,
  });
}
