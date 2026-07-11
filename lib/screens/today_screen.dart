import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../app_state.dart';
import '../program.dart';
import '../theme/app_fonts.dart';
import '../widgets/glass_card.dart';
import '../widgets/progress_ring.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final accent = state.accentColor;
    final phase = phaseFor(state.week, state.settings.totalWeeks);
    final streak = state.computeStreak();
    final sessions = state.totalSessionsAll;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        // ---- Hero ----
        GlassCard(
          eco: state.isEco,
          hero: !state.isEco,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('PROGRESS', style: AppFonts.label(size: 10, letterSpacing: 1.5)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE0A94E).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFE0A94E).withOpacity(0.35)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(PhosphorIconsFill.fire, size: 14, color: const Color(0xFFE0A94E)),
                        const SizedBox(width: 4),
                        Text('${streak.current} hari', style: const TextStyle(color: Color(0xFFE0A94E), fontWeight: FontWeight.bold, fontSize: 12)),
                      ],
                    ),
                  ).animate(onPlay: (c) => c.repeat(reverse: true)).scaleXY(
                        begin: 1,
                        end: 1.05,
                        duration: 1400.ms,
                        curve: Curves.easeInOut,
                      ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  ProgressRing(
                    fraction: state.progressFraction,
                    color: accent,
                    glow: !state.isEco,
                    centerText: '${(state.progressFraction * 100).round()}%',
                    centerLabel: 'menuju target',
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      children: [
                        _statRow('Berat sekarang', '${state.currentWeight.toStringAsFixed(1)} kg'),
                        const SizedBox(height: 10),
                        _statRow('Target', '${state.settings.goalWeight.toStringAsFixed(0)} kg'),
                        const SizedBox(height: 10),
                        _statRow('Total jarak', '${state.totalKmAll.toStringAsFixed(0)} km'),
                        const SizedBox(height: 10),
                        _statRow('Sesi selesai', '${sessions.done}/${sessions.total}'),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.08, end: 0, curve: Curves.easeOutCubic),
        const SizedBox(height: 16),

        // ---- Week nav ----
        Row(
          children: [
            IconButton(
              onPressed: state.week > 1 ? () => state.setWeek(state.week - 1) : null,
              icon: Icon(PhosphorIconsBold.caretLeft),
            ),
            Expanded(
              child: SizedBox(
                height: 36,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: state.settings.totalWeeks,
                  itemBuilder: (ctx, i) {
                    final w = i + 1;
                    final active = w == state.week;
                    return GestureDetector(
                      onTap: () => state.setWeek(w),
                      child: Container(
                        width: 34,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: active ? const Color(0xFF1C222C) : const Color(0xFF10141B),
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(color: active ? accent : Colors.transparent),
                        ),
                        child: Text('$w', style: AppFonts.stat(size: 12, color: active ? Colors.white : const Color(0xFF8B97A8), weight: FontWeight.w600)),
                      ),
                    );
                  },
                ),
              ),
            ),
            IconButton(
              onPressed: state.week < state.settings.totalWeeks ? () => state.setWeek(state.week + 1) : null,
              icon: Icon(PhosphorIconsBold.caretRight),
            ),
          ],
        ),
        Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 5),
          decoration: BoxDecoration(
            border: Border.all(color: phase.color.withOpacity(0.5)),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 6, height: 6, decoration: BoxDecoration(color: phase.color, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Text(phase.name, style: AppFonts.label(size: 11.5, color: phase.color, letterSpacing: 0.6)),
            ],
          ),
        ),

        // ---- Day list (bisa di-swipe kiri/kanan untuk ganti minggu) ----
        GestureDetector(
          onHorizontalDragEnd: (details) {
            final v = details.primaryVelocity ?? 0;
            if (v < -250 && state.week < state.settings.totalWeeks) {
              state.setWeek(state.week + 1);
              state.haptic();
            } else if (v > 250 && state.week > 1) {
              state.setWeek(state.week - 1);
              state.haptic();
            }
          },
          child: _WeekTransitionSwitcher(
            week: state.week,
            builder: (w) => _DayListSection(week: w, settings: state.settings),
          ),
        ),

        const SizedBox(height: 20),
        // ---- Weight logger ----
        GlassCard(eco: state.isEco, child: _WeightLogger(accent: accent)),
      ],
    );
  }

  Widget _statRow(String label, String val) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFFA3AEBD))),
        Text(val, style: AppFonts.stat(size: 16)),
      ],
    );
  }
}

/// Kumpulan baris hari untuk satu minggu tertentu — dibungkus jadi satu
/// widget supaya bisa di-animasikan sebagai satu blok saat berpindah minggu
/// (lewat swipe, tombol panah, atau chip minggu).
class _DayListSection extends StatelessWidget {
  final int week;
  final ProgramSettings settings;
  const _DayListSection({required this.week, required this.settings});

  @override
  Widget build(BuildContext context) {
    final plan = weekPlan(week, settings);
    return Column(
      children: [
        for (int i = 0; i < plan.length; i++)
          _DayRow(key: ValueKey('$week-${plan[i].key}'), day: plan[i], week: week)
              .animate()
              .fadeIn(duration: 250.ms, delay: (25 * i).ms)
              .slideX(begin: 0.03, end: 0, curve: Curves.easeOutCubic),
      ],
    );
  }
}

/// Membungkus daftar hari dengan transisi "geser halaman": saat minggu
/// berganti, konten lama meluncur keluar sambil pudar dan konten baru
/// meluncur masuk dari sisi berlawanan — arah otomatis mengikuti apakah
/// minggu bertambah atau berkurang, jadi tetap konsisten baik dipicu dari
/// swipe, tombol panah, maupun tap chip minggu.
class _WeekTransitionSwitcher extends StatefulWidget {
  final int week;
  final Widget Function(int week) builder;
  const _WeekTransitionSwitcher({required this.week, required this.builder});

  @override
  State<_WeekTransitionSwitcher> createState() => _WeekTransitionSwitcherState();
}

class _WeekTransitionSwitcherState extends State<_WeekTransitionSwitcher>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late int _currentWeek;
  int? _previousWeek;
  bool _forward = true;

  @override
  void initState() {
    super.initState();
    _currentWeek = widget.week;
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 340));
  }

  @override
  void didUpdateWidget(covariant _WeekTransitionSwitcher old) {
    super.didUpdateWidget(old);
    if (widget.week != _currentWeek) {
      _forward = widget.week > _currentWeek;
      _previousWeek = _currentWeek;
      _currentWeek = widget.week;
      _ctrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_previousWeek == null) {
      return widget.builder(_currentWeek);
    }
    return ClipRect(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          final t = Curves.easeOutCubic.transform(_ctrl.value);
          final dir = _forward ? 1.0 : -1.0;
          final oldOffset = Offset(-dir * t, 0);
          final newOffset = Offset(dir * (1 - t), 0);
          return Stack(
            children: [
              if (t < 1)
                FractionalTranslation(
                  translation: oldOffset,
                  child: Opacity(
                    opacity: (1 - t).clamp(0.0, 1.0),
                    child: widget.builder(_previousWeek!),
                  ),
                ),
              FractionalTranslation(
                translation: newOffset,
                child: Opacity(
                  opacity: t.clamp(0.0, 1.0),
                  child: widget.builder(_currentWeek),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DayRow extends StatefulWidget {
  final DayPlan day;
  final int week;
  const _DayRow({super.key, required this.day, required this.week});

  @override
  State<_DayRow> createState() => _DayRowState();
}

class _DayRowState extends State<_DayRow> {
  // Controller ini sekarang dibuat SEKALI (bukan tiap build) dan di-dispose
  // dengan benar saat baris hari ini dilepas — sebelumnya widget membuat
  // TextEditingController baru setiap kali AppState notifyListeners() (mis.
  // saat mencatat berat badan di kartu lain), padahal baris ini sendiri
  // sama sekali tidak berubah. `_DayRow` diberi key unik per '$week-$day'
  // (lihat _DayListSection) supaya State ini otomatis diganti — bukan
  // sekadar di-update — begitu berpindah minggu atau hari.
  late final TextEditingController _kmController;

  String get _key => '${widget.week}-${widget.day.key}';

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    _kmController = TextEditingController(
      text: (state.actualKm[_key] ?? widget.day.km).toStringAsFixed(0),
    );
  }

  @override
  void dispose() {
    _kmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final accent = state.accentColor;
    final key = _key;
    final done = state.completed[key] == true;

    if (widget.day.rest) {
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFF232A35), style: BorderStyle.solid),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(widget.day.label, style: const TextStyle(color: Color(0xFF5A6577), fontWeight: FontWeight.bold, fontSize: 15)),
            Text(formatDateId(widget.day.date), style: const TextStyle(color: Color(0xFF454E5E), fontSize: 11)),
            Text('Istirahat', style: AppFonts.label(size: 12, color: const Color(0xFF454E5E), letterSpacing: 0.6)),
          ],
        ),
      );
    }

    // Sinkronkan teks field kalau nilainya berubah dari luar (mis. tombol
    // "selesai" ditekan sehingga actualKm terisi nilai default) — tapi
    // hanya menulis ulang kalau memang beda, supaya tidak memicu rebuild
    // TextField yang tidak perlu tiap kali AppState notifyListeners().
    final displayKm = (state.actualKm[key] ?? widget.day.km).toStringAsFixed(0);
    if (_kmController.text != displayKm) {
      _kmController.text = displayKm;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        eco: state.isEco,
        radius: 16,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        borderColor: done ? accent : null,
        child: Row(
        children: [
          GestureDetector(
            onTap: () => state.toggleDayDone(widget.week, widget.day.key, widget.day.km),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutBack,
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: done ? accent : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: done ? accent : const Color(0xFF3A4353), width: 1.5),
                boxShadow: done && !state.isEco
                    ? [BoxShadow(color: accent.withOpacity(0.5), blurRadius: 10, spreadRadius: 1)]
                    : null,
              ),
              child: done ? Icon(PhosphorIconsBold.check, size: 16, color: Colors.black) : null,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(widget.day.label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(width: 6),
                    Text(formatDateId(widget.day.date), style: const TextStyle(fontSize: 10.5, color: Color(0xFFAAB4C4))),
                  ],
                ),
                const SizedBox(height: 2),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'Target ${widget.day.km.toStringAsFixed(0)} km',
                        style: AppFonts.stat(size: 11.5, color: const Color(0xFFB7C0CF), weight: FontWeight.w500, letterSpacing: 0),
                      ),
                      TextSpan(
                        text: '  ·  ≈${estimateCalories(state.currentWeight, widget.day.km)} kkal',
                        style: const TextStyle(fontSize: 11.5, color: Color(0xFF9AA6B8), fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 60,
            child: TextField(
              controller: _kmController,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              style: AppFonts.stat(size: 14),
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFF0A0D12),
                contentPadding: const EdgeInsets.symmetric(vertical: 9),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(9),
                  borderSide: const BorderSide(color: Color(0xFF232A35)),
                ),
              ),
              onSubmitted: (v) {
                final val = double.tryParse(v);
                if (val != null) state.setActualKm(widget.week, widget.day.key, val);
              },
            ),
          ),
        ],
        ),
      ),
    );
  }
}

class _WeightLogger extends StatefulWidget {
  final Color accent;
  const _WeightLogger({required this.accent});
  @override
  State<_WeightLogger> createState() => _WeightLoggerState();
}

class _WeightLoggerState extends State<_WeightLogger> {
  final _controller = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Catat Berat Badan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: AppFonts.stat(size: 16),
                decoration: InputDecoration(
                  hintText: '${state.currentWeight}',
                  filled: true,
                  fillColor: const Color(0xFF0A0D12),
                  suffixText: 'kg',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFF232A35)),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE0A94E),
                foregroundColor: const Color(0xFF1A1206),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                final v = double.tryParse(_controller.text.replaceAll(',', '.'));
                if (v != null && v > 0) {
                  state.logWeight(v);
                  _controller.clear();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Berat badan dicatat')),
                  );
                }
              },
              child: const Text('Catat', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ],
    );
  }
}
