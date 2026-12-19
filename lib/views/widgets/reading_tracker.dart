import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderAbstractViewport;

import '../../controllers/reading_controller.dart';

/// Penanda "lanjutkan membaca" untuk halaman materi.
///
/// Halaman memasang [readScroll] pada scroll view, membungkus materinya dengan
/// `KeyedSubtree(key: materialKey)`, dan menaruh [readingBar] di AppBar.
mixin ReadingTracker<T extends StatefulWidget> on State<T> {
  /// Kunci penyimpanan penanda untuk halaman ini.
  String get readingKey;

  final ScrollController readScroll = ScrollController();
  final GlobalKey materialKey = GlobalKey();
  late final ValueNotifier<double> _progress = ValueNotifier<double>(
    ReadingController.get(readingKey)?.progress ?? 0,
  );
  Timer? _saveTimer;
  bool _tracking = false;

  PreferredSizeWidget get readingBar => PreferredSize(
    preferredSize: const Size.fromHeight(4),
    child: ValueListenableBuilder<double>(
      valueListenable: _progress,
      builder: (_, value, _) => LinearProgressIndicator(
        value: value,
        minHeight: 4,
        color: const Color(0xFFB4F25A),
        backgroundColor: Colors.white24,
        semanticsLabel: 'Progres membaca materi',
      ),
    ),
  );

  /// Posisi scroll saat ujung bawah materi terlihat (materi habis dibaca).
  double? _materialEnd() {
    final box = materialKey.currentContext?.findRenderObject();
    if (box == null || !readScroll.hasClients) return null;
    return RenderAbstractViewport.of(box).getOffsetToReveal(box, 1).offset;
  }

  void _onScroll() {
    if (!_tracking) return;
    final end = _materialEnd();
    if (end == null) return;
    final now = end <= 0 ? 1.0 : (readScroll.offset / end).clamp(0.0, 1.0);
    if (now > _progress.value) _progress.value = now;

    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 500), _save);
  }

  void _save() => ReadingController.save(readingKey, _progress.value);

  /// Tandai materi sudah habis dibaca (mis. tombol "Selesai membaca").
  void markReadingDone() => _progress.value = 1;

  /// Saat materi dibuka lagi, lompat ke bagian terakhir yang dibaca.
  void _resume() {
    if (!mounted) return;
    final mark = ReadingController.get(readingKey);
    final end = _materialEnd();
    _tracking = true;
    _save(); // catat bahwa materi ini sudah dimulai
    if (mark == null ||
        mark.finished ||
        mark.progress < ReadingController.startedAt || end == null || end <= 0) return;

    readScroll.jumpTo(
      (end * mark.progress).clamp(0.0, readScroll.position.maxScrollExtent),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Melanjutkan dari ${mark.percent}% materi.'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
        persist: false,
        action: SnackBarAction(
          label: 'Dari awal',
          onPressed: () {
            if (!readScroll.hasClients) return;
            readScroll.animateTo(
              0,
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeOutCubic,
            );
          },
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    readScroll.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _resume());
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    if (_tracking) _save();
    readScroll.dispose();
    _progress.dispose();
    super.dispose();
  }
}
