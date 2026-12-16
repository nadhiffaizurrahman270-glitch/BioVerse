import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pengaturan tampilan (tema & ukuran huruf). Tersimpan di perangkat.
class DisplayController {
  static const String _scaleKey = 'bioverse_text_scale';

  static const List<double> textScales = [0.9, 1.0, 1.15, 1.3];
  static const List<String> textScaleLabels = [
    'Kecil',
    'Normal',
    'Besar',
    'Sangat besar',
  ];

  static final ValueNotifier<ThemeMode> themeMode =
      ValueNotifier<ThemeMode>(ThemeMode.light);
  static final ValueNotifier<double> textScale = ValueNotifier<double>(1.0);

  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final scale = prefs.getDouble(_scaleKey);
      textScale.value = textScales.contains(scale) ? scale! : 1.0;
    } catch (e) {
      debugPrint('Gagal memuat pengaturan tampilan: $e');
    }
  }

  static Future<void> setThemeMode(ThemeMode mode) async {
    themeMode.value = mode;
  }

  static Future<void> setTextScale(double scale) async {
    textScale.value = scale;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_scaleKey, scale);
    } catch (e) {
      debugPrint('Gagal menyimpan ukuran huruf: $e');
    }
  }
}

/// Mengalikan ukuran huruf sistem (aksesibilitas HP) dengan pilihan pengguna.
class AppTextScaler extends TextScaler {
  const AppTextScaler(this.system, this.factor);

  final TextScaler system;
  final double factor;

  @override
  double scale(double fontSize) => system.scale(fontSize) * factor;

  @override
  // ignore: deprecated_member_use
  double get textScaleFactor => system.textScaleFactor * factor;

  @override
  bool operator ==(Object other) =>
      other is AppTextScaler &&
      other.system == system &&
      other.factor == factor;

  @override
  int get hashCode => Object.hash(system, factor);
}
