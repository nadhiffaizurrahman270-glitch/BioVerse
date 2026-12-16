import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Mencari posisi scroll vertikal terdekat yang benar-benar bisa di-scroll
/// (melewati GridView/ListView `shrinkWrap` yang dikunci).
ScrollPosition? findVerticalScrollPosition(BuildContext context) {
  ScrollPosition? found;
  context.visitAncestorElements((element) {
    if (element is StatefulElement && element.state is ScrollableState) {
      final s = element.state as ScrollableState;
      final vertical = s.axisDirection == AxisDirection.down ||
          s.axisDirection == AxisDirection.up;
      final locked = s.widget.physics is NeverScrollableScrollPhysics;
      if (vertical && !locked) {
        found = s.position;
        return false;
      }
    }
    return true;
  });
  return found;
}

// ======================================================================
// REVEAL: muncul halus (fade + naik) saat masuk layar ketika di-scroll
// ======================================================================
class Reveal extends StatefulWidget {
  const Reveal({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.offsetY = 28,
    this.duration = const Duration(milliseconds: 650),
  });

  final Widget child;
  final Duration delay;
  final double offsetY;
  final Duration duration;

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> {
  bool _triggered = false;
  bool _visible = false;
  ScrollPosition? _position;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final pos = findVerticalScrollPosition(context);
    if (!identical(pos, _position)) {
      _position?.removeListener(_check);
      _position = pos;
      _position?.addListener(_check);
    }
    if (_position == null) {
      _trigger(); // tidak di dalam scroll view -> tampil langsung
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => _check());
    }
  }

  void _check() {
    if (_triggered || !mounted) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return;
    final top = box.localToGlobal(Offset.zero).dy;
    final screenHeight = MediaQuery.sizeOf(context).height;
    if (top < screenHeight * 0.94) _trigger();
  }

  void _trigger() {
    if (_triggered) return;
    _triggered = true;
    _position?.removeListener(_check);
    if (widget.delay == Duration.zero) {
      if (mounted) setState(() => _visible = true);
    } else {
      Future.delayed(widget.delay, () {
        if (mounted) setState(() => _visible = true);
      });
    }
  }

  @override
  void dispose() {
    _position?.removeListener(_check);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: _visible ? 1.0 : 0.0),
      duration: widget.duration,
      curve: Curves.easeOutCubic,
      child: widget.child,
      builder: (context, v, child) => Opacity(
        opacity: v.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, (1 - v) * widget.offsetY),
          child: child,
        ),
      ),
    );
  }
}

// ======================================================================
// PRESSABLE: gerak halus saat hover (web) & ditekan (HP)
// ======================================================================
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.hoverScale = 1.03,
    this.pressScale = 0.96,
    this.hoverLift = 3,
  });

  final Widget child;

  /// Opsional. Jika null, widget hanya memberi efek visual dan tidak
  /// mengganggu tombol/InkWell di dalamnya.
  final VoidCallback? onTap;
  final double hoverScale;
  final double pressScale;
  final double hoverLift;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _hover = false;
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final scale = _down ? widget.pressScale : (_hover ? widget.hoverScale : 1.0);
    final lift = (_hover && !_down) ? -widget.hoverLift : 0.0;

    Widget body = AnimatedScale(
      scale: scale,
      duration: const Duration(milliseconds: 200),
      curve: _down ? Curves.easeOut : Curves.easeOutBack,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, lift, 0),
        child: widget.child,
      ),
    );

    body = Listener(
      onPointerDown: (_) => setState(() => _down = true),
      onPointerUp: (_) => setState(() => _down = false),
      onPointerCancel: (_) => setState(() => _down = false),
      child: body,
    );

    if (widget.onTap != null) {
      body = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: body,
      );
    }

    return MouseRegion(
      cursor: widget.onTap != null ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() {
        _hover = false;
        _down = false;
      }),
      child: body,
    );
  }
}

// ======================================================================
// PARALLAX: elemen bergeser lebih lambat dari konten saat scroll
// ======================================================================
class ParallaxBox extends StatefulWidget {
  const ParallaxBox({super.key, required this.child, this.factor = 0.12});

  final Widget child;

  /// 0 = diam di tempat, makin besar makin terasa "mengambang".
  final double factor;

  @override
  State<ParallaxBox> createState() => _ParallaxBoxState();
}

class _ParallaxBoxState extends State<ParallaxBox> {
  final GlobalKey _anchor = GlobalKey();
  ScrollPosition? _position;

  // nilai geser yang dipakai saat build. dihitung ulang setelah frame
  // selesai, soalnya localToGlobal nggak boleh dipanggil pas lagi build
  double _shift = 0;
  bool _shiftQueued = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final pos = findVerticalScrollPosition(context);
    if (!identical(pos, _position)) {
      _position = pos;
    }
  }

  double _offset() {
    final box = _anchor.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return 0;
    final center = box.localToGlobal(box.size.center(Offset.zero)).dy;
    final viewportCenter = MediaQuery.sizeOf(context).height / 2;
    return (viewportCenter - center) * widget.factor;
  }

  // jadwalin hitung ulang geser setelah frame ini selesai di-layout
  void _queueShift() {
    if (_shiftQueued) return;
    _shiftQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _shiftQueued = false;
      if (!mounted) return;
      final next = _offset();
      if (next != _shift) setState(() => _shift = next);
    });
  }

  @override
  Widget build(BuildContext context) {
    // SizedBox sebagai jangkar posisi (tidak ikut tergeser oleh Transform).
    return SizedBox(
      key: _anchor,
      child: _position == null
          ? widget.child
          : AnimatedBuilder(
              animation: _position!,
              child: widget.child,
              builder: (context, child) {
                _queueShift();
                return Transform.translate(
                  offset: Offset(0, _shift),
                  child: child,
                );
              },
            ),
    );
  }
}

// ======================================================================
// SMOOTH SCROLL (ala Lenis): roda mouse/trackpad di web dihaluskan
// ======================================================================
/// Letakkan sebagai ISI (child) dari SingleChildScrollView yang memakai
/// [controller] yang sama. Di HP (sentuh) tidak melakukan apa pun.
class SmoothScroll extends StatefulWidget {
  const SmoothScroll({
    super.key,
    required this.controller,
    required this.child,
    this.speed = 1.0,
    this.duration = const Duration(milliseconds: 560),
  });

  final ScrollController controller;
  final Widget child;
  final double speed;
  final Duration duration;

  @override
  State<SmoothScroll> createState() => _SmoothScrollState();
}

class _SmoothScrollState extends State<SmoothScroll> {
  double? _target;

  void _onSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) return;
    final keys = HardwareKeyboard.instance;
    if (keys.isControlPressed || keys.isMetaPressed) return; // zoom
    GestureBinding.instance.pointerSignalResolver.register(event, _handle);
  }

  void _handle(PointerSignalEvent event) {
    final e = event as PointerScrollEvent;
    final c = widget.controller;
    if (!c.hasClients) return;
    final pos = c.position;

    var delta = e.scrollDelta.dy;
    if (delta == 0) delta = e.scrollDelta.dx; // shift + roda
    final base = (_target != null && pos.isScrollingNotifier.value)
        ? _target!
        : pos.pixels;

    _target = (base + delta * widget.speed)
        .clamp(pos.minScrollExtent, pos.maxScrollExtent)
        .toDouble();

    c.animateTo(
      _target!,
      duration: widget.duration,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) return widget.child;
    return Listener(onPointerSignal: _onSignal, child: widget.child);
  }
}

/// Pindah halus ke sebuah widget ber-GlobalKey.
Future<void> scrollToKey(
  GlobalKey key, {
  Duration duration = const Duration(milliseconds: 900),
  double alignment = 0.0,
}) async {
  final target = key.currentContext;
  if (target == null) return;
  await Scrollable.ensureVisible(
    target,
    duration: duration,
    curve: Curves.easeInOutCubic,
    alignment: alignment,
  );
}
