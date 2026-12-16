import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

// nilai mode gelap: 0 = terang, 1 = gelap.
// ikut dianimasiin pas tema ganti, jadi warna custom geser halus
// dan nggak loncat di tengah jalan.
class BioDarkness extends InheritedWidget {
  const BioDarkness({super.key, required this.value, required super.child});

  final double value;

  static double of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<BioDarkness>();
    if (scope != null) return scope.value;
    // fallback kalau BioDarkness belum ada di atas widget ini
    return Theme.of(context).brightness == Brightness.dark ? 1 : 0;
  }

  @override
  bool updateShouldNotify(BioDarkness oldWidget) => oldWidget.value != value;
}

/// Warna asli halaman ditulis untuk mode terang. Tiga fungsi ini
/// menyesuaikannya saat mode gelap aktif, sesuai peran warnanya:
///
/// * [bg]   : latar (kartu, halaman, chip). Warna putih/pastel digelapkan.
/// * [fg]   : teks & ikon. Warna gelap diterangkan.
/// * [line] : garis tepi & pemisah.
///
/// Di mode terang warna dikembalikan apa adanya. Warna yang sudah cocok
/// (mis. tombol hijau tua, teks putih) juga tidak diubah.
extension BioTone on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  // 0 = terang, 1 = gelap, nilai di tengah pas animasi jalan
  double get _darkness => BioDarkness.of(this);

  /// Seberapa besar huruf membesar (>= 1). Dipakai agar kartu bertinggi tetap
  /// ikut memanjang saat ukuran huruf diperbesar.
  double get textGrowth {
    final growth = MediaQuery.textScalerOf(this).scale(14) / 14;
    return growth < 1 ? 1 : growth;
  }

  Color bg(Color color) {
    final t = _darkness;
    if (t <= 0 || color.a < 0.7) return color;
    final hsl = HSLColor.fromColor(color);
    if (hsl.lightness < 0.85) return color;
    final Color dark;
    if (hsl.lightness > 0.995) {
      dark = BioTheme.darkSurface.withValues(alpha: color.a);
    } else if (hsl.lightness > 0.955) {
      dark = BioTheme.darkPage.withValues(alpha: color.a);
    } else {
      // Pastel (chip, latar ikon) -> versi gelap dengan rona yang sama.
      dark = hsl
          .withSaturation(hsl.saturation.clamp(0.0, 0.35))
          .withLightness(0.18)
          .toColor();
    }
    return Color.lerp(color, dark, t)!;
  }

  Color fg(Color color) {
    final t = _darkness;
    if (t <= 0) return color;
    final hsl = HSLColor.fromColor(color);
    if (hsl.lightness > 0.55) return color;
    // Hitam transparan (black54 dkk.) -> putih kehijauan transparan.
    final Color dark = hsl.lightness < 0.05
        ? BioTheme.darkInk.withValues(alpha: color.a.clamp(0.55, 1.0))
        : hsl
            .withSaturation(hsl.saturation.clamp(0.0, 0.55))
            .withLightness((0.92 - hsl.lightness * 0.5).clamp(0.62, 0.88))
            .toColor();
    return Color.lerp(color, dark, t)!;
  }

  Color line(Color color) {
    final t = _darkness;
    if (t <= 0 || color.a < 0.7) return color;
    if (HSLColor.fromColor(color).lightness < 0.7) return color;
    return Color.lerp(color, BioTheme.darkLine, t)!;
  }
}

class BioTheme {
  static const Color darkPage = Color(0xFF0E1512);
  static const Color darkSurface = Color(0xFF17211C);
  static const Color darkLine = Color(0xFF2C3B32);
  static const Color darkInk = Color(0xFFE6F0EA);

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    var scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF166534),
      brightness: brightness,
    );
    if (dark) scheme = scheme.copyWith(surface: darkSurface);

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: dark ? darkPage : const Color(0xFFF8FBF8),
      // Mode gelap: tombol utama hijau dengan tulisan putih agar terbaca.
      filledButtonTheme: dark
          ? FilledButtonThemeData(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF15803D),
                foregroundColor: Colors.white,
              ),
            )
          : null,
      // Transisi antarhalaman yang halus.
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: ZoomPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: ZoomPageTransitionsBuilder(),
          TargetPlatform.linux: ZoomPageTransitionsBuilder(),
          TargetPlatform.fuchsia: ZoomPageTransitionsBuilder(),
        },
      ),
    );
  }
}
