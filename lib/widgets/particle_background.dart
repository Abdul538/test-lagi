import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';

/// Latar partikel cahaya melayang di belakang seluruh app — dirancang
/// ulang total supaya jadi sumber "refraksi" yang realistis saat lewat
/// di balik panel GlassCard (yang sekarang blur-nya dalam):
///
/// - Bentuk partikel: bokeh (titik cahaya bulat & buram), BUKAN garis
///   kecepatan/"warp speed" seperti sebelumnya.
/// - Gerakan: melayang organik — drift horizontal pelan + ayunan vertikal
///   naik-turun (gabungan beberapa gelombang sinus dgn fase acak per
///   partikel), bukan garis lurus satu arah.
/// - Jumlah partikel TIDAK dibatasi ke angka kecil tetap (dulu 14/30) —
///   sekarang murni proporsional terhadap luas layar, jadi otomatis
///   penuh & padat di layar besar, dan tetap wajar di layar kecil.
/// - eco: partikel lebih sedikit & blur lebih tipis (hemat GPU).
///   high: lebih padat, blur lebih lembut & berlapis (bokeh lebih dalam).
class ParticleBackground extends StatefulWidget {
  final bool eco;
  final Color accent;
  const ParticleBackground({super.key, required this.eco, required this.accent});

  @override
  State<ParticleBackground> createState() => _ParticleBackgroundState();
}

class _Bokeh {
  double x, y, baseY, radius, blur, alpha, driftSpeed, wobbleSpeed, wobbleAmp, phase;
  Color color;
  // Seberapa jauh partikel ini ikut bergeser saat parallax (tilt/goyang
  // HP): partikel yang lebih besar dianggap lebih "dekat" ke mata jadi
  // bergerak lebih jauh, yang kecil dianggap lebih "jauh" jadi hampir diam
  // — itulah yang menciptakan kesan kedalaman/parallax asli, bukan semua
  // partikel bergeser rata sama jauhnya.
  final double parallaxDepth;
  // Paint sudah disiapkan sekali saat partikel dibuat (bukan di dalam loop
  // paint() yang berjalan 60x/detik) — warna, radius, dan blur satu
  // partikel tidak pernah berubah selama hidupnya, cuma posisinya (x/y)
  // yang bergerak tiap frame. Alokasi Paint+MaskFilter baru tiap frame
  // tiap partikel murni kerja sia-sia yang membebani GC tanpa mengubah
  // tampilan sedikit pun.
  late final Paint corePaint;
  late final Paint? outerPaint;

  _Bokeh({
    required this.x,
    required this.y,
    required this.baseY,
    required this.radius,
    required this.blur,
    required this.alpha,
    required this.driftSpeed,
    required this.wobbleSpeed,
    required this.wobbleAmp,
    required this.phase,
    required this.color,
    required this.parallaxDepth,
    required bool layered,
  }) {
    corePaint = Paint()
      ..color = color.withOpacity(alpha)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur);
    outerPaint = layered
        ? (Paint()
          ..color = color.withOpacity(alpha * 0.28)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur * 1.3))
        : null;
  }
}

class _ParticleBackgroundState extends State<ParticleBackground> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  List<_Bokeh> _particles = [];
  Size _lastSize = Size.zero;
  final _rand = Random();
  double _t = 0;

  // --- Parallax dari sensor gerak ---
  // Akselerometer: dipakai sebagai sumber "tilt" utama. Nilainya ABSOLUT
  // (mengikuti arah gravitasi terhadap bodi HP), jadi tetap stabil selama
  // HP dipegang miring — tidak seperti giroskop yang cuma mengukur
  // KECEPATAN rotasi dan akan diam di 0 begitu gerakan berhenti walau HP
  // masih miring. Makanya tilt statis (HP dimiringkan lalu didiamkan)
  // harus dari akselerometer.
  StreamSubscription<AccelerometerEvent>? _accelSub;
  double _accelX = 0, _accelY = 0; // pembacaan mentah terakhir, m/s²
  double _tiltX = 0, _tiltY = 0; // hasil low-pass filter, kira-kira -1..1

  // Giroskop: dipakai sebagai lapisan "kick" tambahan yang responsif —
  // begitu HP diputar/digoyang cepat, partikel ikut menyentak sedikit lalu
  // meluruh balik ke posisi tilt-nya. Ini melengkapi akselerometer yang
  // agak lamban (di-smoothing) supaya gerakan cepat tetap terasa hidup.
  // Kombinasi keduanya = teknik "complementary filter" sensor fusion yang
  // umum dipakai, disederhanakan untuk kebutuhan dekoratif di sini.
  StreamSubscription<GyroscopeEvent>? _gyroSub;
  double _gyroRateX = 0, _gyroRateY = 0; // pembacaan mentah terakhir, rad/s
  double _gyroKickX = 0, _gyroKickY = 0; // hasil integrasi + peluruhan

  static const double _maxTiltPixels = 16;
  static const double _maxParallaxPixels = 26;

  static const _colors = [
    Color(0xFF9CE8D4),
    Color(0xFFF6CF85),
    Color(0xFFEF9D84),
    Color(0xFF8FB8F0),
  ];

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(days: 1))..repeat();

    // Sensor gerak tidak tersedia di semua perangkat (emulator, HP kelas
    // bawah tertentu) — kalau stream error/tidak ada, biarkan saja, efek
    // parallax otomatis nol dan partikel tetap jalan normal seperti
    // sebelumnya (drift + wobble acak), tidak ada yang crash.
    try {
      _accelSub = accelerometerEventStream(samplingPeriod: SensorInterval.uiInterval).listen(
        (e) {
          _accelX = e.x;
          _accelY = e.y;
        },
        onError: (_) {},
        cancelOnError: true,
      );
    } catch (_) {}
    try {
      _gyroSub = gyroscopeEventStream(samplingPeriod: SensorInterval.uiInterval).listen(
        (e) {
          _gyroRateX = e.x;
          _gyroRateY = e.y;
        },
        onError: (_) {},
        cancelOnError: true,
      );
    } catch (_) {}
  }

  void _ensureParticles(Size size) {
    if (size == _lastSize && _particles.isNotEmpty) return;
    _lastSize = size;
    final area = size.width * size.height;
    // Kepadatan murni skala-luas, tanpa dipaksa ke angka kecil — layar
    // lebih besar otomatis mendapat lebih banyak titik bokeh.
    final density = widget.eco ? area / 18000 : area / 9000;
    final count = density.round().clamp(1, 999999);
    _particles = List.generate(count, (_) => _makeParticle(size));
  }

  _Bokeh _makeParticle(Size size) {
    // Radius & alpha dinaikkan cukup jauh, dan yang PALING penting: rasio
    // blur terhadap radius diturunkan drastis. Sebelumnya blur = radius *
    // 1.6-2.4 — itu menyebarkan alpha titiknya ke area jauh lebih lebar
    // dari radius aslinya, jadi puncak opacity-nya nyaris nol (makanya
    // "tidak terlihat sama sekali"). Sekarang blur cuma radius * 0.5-0.7,
    // cukup untuk kesan "cahaya lembut" tanpa melenyapkan titiknya.
    final minR = widget.eco ? 4.0 : 5.0;
    final maxR = widget.eco ? 11.0 : 16.0;
    final radius = minR + _rand.nextDouble() * (maxR - minR);
    final y = _rand.nextDouble() * size.height;
    // Map radius ke rentang kedalaman parallax 0.35 (jauh, hampir diam)
    // sampai 1.0 (dekat, bergerak penuh mengikuti tilt/goyangan HP).
    final depthT = ((radius - minR) / (maxR - minR)).clamp(0.0, 1.0);
    final parallaxDepth = 0.35 + depthT * 0.65;
    return _Bokeh(
      x: _rand.nextDouble() * size.width,
      y: y,
      baseY: y,
      radius: radius,
      blur: radius * (widget.eco ? 0.5 : 0.7),
      alpha: 0.45 + _rand.nextDouble() * 0.40,
      driftSpeed: 0.06 + _rand.nextDouble() * (widget.eco ? 0.14 : 0.22),
      wobbleSpeed: 0.4 + _rand.nextDouble() * 0.9,
      wobbleAmp: 10 + _rand.nextDouble() * (widget.eco ? 18 : 34),
      phase: _rand.nextDouble() * pi * 2,
      color: _colors[_rand.nextInt(_colors.length)],
      parallaxDepth: parallaxDepth,
      layered: !widget.eco,
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _accelSub?.cancel();
    _gyroSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // RepaintBoundary mengisolasi canvas partikel jadi layer sendiri supaya
    // animasinya tetap mulus walau panel kaca di atasnya sedang repaint.
    return RepaintBoundary(
      child: IgnorePointer(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = Size(constraints.maxWidth, constraints.maxHeight);
            _ensureParticles(size);
            return AnimatedBuilder(
              animation: _ctrl,
              child: null,
              builder: (context, _) {
                _t += 1 / 60;

                // Tilt dari akselerometer: didekati ke arah nilai barunya
                // sedikit demi sedikit tiap frame (low-pass filter) —
                // bukan langsung dipakai mentah — supaya noise sensor
                // tidak bikin partikel gemetar, tapi tetap terasa
                // "mengikuti" kemiringan HP secara halus.
                _tiltX += ((_accelX / 9.8).clamp(-1.0, 1.0) - _tiltX) * 0.05;
                _tiltY += ((_accelY / 9.8).clamp(-1.0, 1.0) - _tiltY) * 0.05;

                // Kick dari giroskop: diintegrasi kecil dari kecepatan
                // rotasi, lalu diluruhkan (dikali <1) tiap frame supaya
                // menyentak lalu balik reda — bukan menumpuk/drift terus.
                _gyroKickX += _gyroRateY * (1 / 60) * 6.0;
                _gyroKickY += -_gyroRateX * (1 / 60) * 6.0;
                _gyroKickX *= 0.94;
                _gyroKickY *= 0.94;

                final parallax = Offset(
                  (_tiltX * _maxTiltPixels + _gyroKickX).clamp(-_maxParallaxPixels, _maxParallaxPixels),
                  (_tiltY * _maxTiltPixels + _gyroKickY).clamp(-_maxParallaxPixels, _maxParallaxPixels),
                );

                for (final p in _particles) {
                  // Drift horizontal pelan, melingkar balik saat keluar layar.
                  p.x += p.driftSpeed;
                  if (p.x - p.radius > size.width) {
                    p.x = -p.radius;
                    p.baseY = _rand.nextDouble() * size.height;
                  }
                  // Ayunan naik-turun organik (bukan garis lurus).
                  p.y = p.baseY + sin(_t * p.wobbleSpeed + p.phase) * p.wobbleAmp;
                }
                return CustomPaint(
                  size: size,
                  painter: _BokehPainter(_particles, parallax: parallax),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _BokehPainter extends CustomPainter {
  final List<_Bokeh> particles;
  final Offset parallax;
  _BokehPainter(this.particles, {required this.parallax});

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      // Parallax diterapkan di sini SAJA (bukan ditambahkan permanen ke
      // p.x/p.y) supaya tidak ikut terhitung di logika wraparound drift —
      // posisi "asli" partikel tetap murni hasil drift+wobble, offset
      // parallax cuma pergeseran render sesaat yang berubah tiap frame
      // sesuai tilt/goyangan HP. Dikalikan parallaxDepth per partikel biar
      // yang besar/dekat bergeser lebih jauh dari yang kecil/jauh.
      final center = Offset(
        p.x + parallax.dx * p.parallaxDepth,
        p.y + parallax.dy * p.parallaxDepth,
      );

      // Lapisan luar: glow lembut lebih lebar & lebih buram — memberi
      // kesan cahaya benar-benar menghambur (bokeh dalam), bukan cuma
      // titik solid. Paint-nya sudah disiapkan sekali di _Bokeh, tinggal
      // dipakai ulang di sini setiap frame.
      final outer = p.outerPaint;
      if (outer != null) {
        canvas.drawCircle(center, p.radius * 2.1, outer);
      }

      canvas.drawCircle(center, p.radius, p.corePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _BokehPainter oldDelegate) => true;
}
