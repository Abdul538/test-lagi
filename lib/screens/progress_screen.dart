import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../app_state.dart';
import '../program.dart';
import '../theme/app_fonts.dart';
import '../widgets/glass_card.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final accent = state.accentColor;
    final history = state.weightHistorySorted;
    final streak = state.computeStreak();
    final sessions = state.totalSessionsAll;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        GlassCard(
          eco: state.isEco,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('GRAFIK BERAT BADAN', style: AppFonts.label(size: 12, color: Colors.white, weight: FontWeight.w700, letterSpacing: 0.6)),
              const SizedBox(height: 16),
              SizedBox(
                height: 200,
                child: history.length < 2
                    ? const Center(
                        child: Text('Catat berat badan minimal 2x untuk lihat grafik',
                            style: TextStyle(color: Color(0xFF6B7688), fontSize: 12)),
                      )
                    : LineChart(
                        LineChartData(
                          gridData: const FlGridData(show: false),
                          titlesData: const FlTitlesData(
                            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 34)),
                          ),
                          borderData: FlBorderData(show: false),
                          lineBarsData: [
                            LineChartBarData(
                              spots: [
                                for (final e in history) FlSpot(e.key.toDouble(), e.value)
                              ],
                              isCurved: true,
                              color: accent,
                              barWidth: 3,
                              dotData: const FlDotData(show: true),
                              belowBarData: BarAreaData(show: true, color: accent.withOpacity(0.12)),
                            ),
                          ],
                        ),
                      ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.6,
          children: [
            _StatCard(icon: PhosphorIconsFill.scales, color: accent, label: 'Berat sekarang', value: '${state.currentWeight.toStringAsFixed(1)} kg', eco: state.isEco),
            _StatCard(icon: PhosphorIconsFill.target, color: const Color(0xFF4E9BE0), label: 'Sisa target', value: '${(state.currentWeight - state.settings.goalWeight).clamp(0, 999).toStringAsFixed(1)} kg', eco: state.isEco),
            _StatCard(icon: PhosphorIconsFill.bicycle, color: const Color(0xFF4EE0A0), label: 'Total jarak', value: '${state.totalKmAll.toStringAsFixed(0)} km', eco: state.isEco),
            _StatCard(icon: PhosphorIconsFill.lightning, color: const Color(0xFFD97757), label: 'Estimasi kalori', value: '${state.totalCaloriesAll} kkal', eco: state.isEco),
            _StatCard(icon: PhosphorIconsFill.checkCircle, color: const Color(0xFF7FE04E), label: 'Sesi selesai', value: '${sessions.done}/${sessions.total}', eco: state.isEco),
            _StatCard(icon: PhosphorIconsFill.fire, color: const Color(0xFFE0A94E), label: 'Streak sekarang', value: '${streak.current} hari', eco: state.isEco),
            _StatCard(icon: PhosphorIconsFill.trophy, color: const Color(0xFFE0C64E), label: 'Streak terbaik', value: '${streak.best} hari', eco: state.isEco),
            // Kartu ke-8 ini melengkapi grid 2 kolom jadi genap 4-4 — tadinya
            // cuma 7 kartu (ganjil) jadi baris terakhir cuma terisi satu sisi
            // dan sisi lain kosong, kelihatan tidak seimbang. Metrik yang
            // dipilih: persentase sesi selesai dari total sesi terjadwal —
            // angka yang belum ada di kartu manapun (beda dari "Sesi selesai"
            // yang formatnya pecahan mentah X/Y), dan cukup bermakna sebagai
            // indikator konsistensi/kepatuhan program secara sekilas.
            _StatCard(
              icon: PhosphorIconsFill.percent,
              color: const Color(0xFF8A7FD1),
              label: 'Konsistensi',
              value: sessions.total > 0 ? '${(sessions.done / sessions.total * 100).round()}%' : '0%',
              eco: state.isEco,
            ),
          ],
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;
  final bool eco;
  const _StatCard({required this.icon, required this.color, required this.label, required this.value, required this.eco});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      eco: eco,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withOpacity(0.16),
              shape: BoxShape.circle,
              border: Border.all(color: color.withOpacity(0.35), width: 1),
            ),
            child: Icon(icon, size: 19, color: color),
          ),
          const SizedBox(height: 10),
          Text(label, style: AppFonts.label(size: 10, letterSpacing: 0.6)),
          const SizedBox(height: 4),
          Text(value, style: AppFonts.stat(size: 17)),
        ],
      ),
    );
  }
}
