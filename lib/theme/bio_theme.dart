import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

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

  /// Seberapa besar huruf membesar (>= 1). Dipakai agar kartu bertinggi tetap
  /// ikut memanjang saat ukuran huruf diperbesar.
  double get textGrowth {
    final growth = MediaQuery.textScalerOf(this).scale(14) / 14;
    return growth < 1 ? 1 : growth;
  }

  Color bg(Color color) {
    if (!isDark || color.a < 0.7) return color;
    final hsl = HSLColor.fromColor(color);
    if (hsl.lightness < 0.85) return color;
    if (hsl.lightness > 0.995) {
      return BioTheme.darkSurface.withValues(alpha: color.a);
    }
    if (hsl.lightness > 0.955) {
      return BioTheme.darkPage.withValues(alpha: color.a);
    }
    // Pastel (chip, latar ikon) -> versi gelap dengan rona yang sama.
    return hsl
        .withSaturation(hsl.saturation.clamp(0.0, 0.35))
        .withLightness(0.18)
        .toColor();
  }

  Color fg(Color color) {
    if (!isDark) return color;
    final hsl = HSLColor.fromColor(color);
    if (hsl.lightness > 0.55) return color;
    // Hitam transparan (black54 dkk.) -> putih kehijauan transparan.
    if (hsl.lightness < 0.05) {
      return BioTheme.darkInk.withValues(alpha: color.a.clamp(0.55, 1.0));
    }
    return hsl
        .withSaturation(hsl.saturation.clamp(0.0, 0.55))
        .withLightness((0.92 - hsl.lightness * 0.5).clamp(0.62, 0.88))
        .toColor();
  }

  Color line(Color color) {
    if (!isDark || color.a < 0.7) return color;
    if (HSLColor.fromColor(color).lightness < 0.7) return color;
    return BioTheme.darkLine;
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
