import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Pasangan font ala aplikasi sport-tech modern (Strava/Komoot/Whoop):
/// - [stat] — Sora ExtraBold, geometris & tegas, dipakai untuk angka besar
///   (berat badan, jarak, persentase progress, dsb). Sora dipilih karena
///   lebih "solid"/percaya-diri dibanding font kondensed — kesannya lebih
///   dekat ke tampilan angka besar di app kebugaran modern.
/// - [label] — Inter, huruf kecil kapital dengan tracking lebar, dipakai
///   untuk label/eyebrow di atas angka & body text secara umum.
class AppFonts {
  AppFonts._();

  static TextStyle stat({
    double size = 16,
    Color color = Colors.white,
    FontWeight weight = FontWeight.w800,
    double? letterSpacing,
    List<Shadow>? shadows,
  }) {
    return GoogleFonts.sora(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing ?? -0.3,
      height: 1.0,
      shadows: shadows,
    );
  }

  static TextStyle label({
    double size = 11,
    Color color = const Color(0xFF93A0B3),
    FontWeight weight = FontWeight.w700,
    double letterSpacing = 1.1,
  }) {
    return GoogleFonts.inter(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
    );
  }
}
