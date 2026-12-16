import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../controllers/learning_stats_controller.dart';
import '../../models/learning_stats.dart';
import '../../theme/bio_theme.dart';

enum _Metric { xp, quiz }

/// Grafik batang "Statistik Pembelajaran": aktivitas 7 hari terakhir.
///
/// Data NYATA dari [LearningStatsController] (XP dan jumlah kuis per hari),
/// otomatis ter-update setiap kali kuis selesai.
class LearningChart extends StatefulWidget {
  const LearningChart({super.key});

  @override
  State<LearningChart> createState() => _LearningChartState();
}

class _LearningChartState extends State<LearningChart> {
  static const Color _green = Color(0xFF16804A);
  static const Color _lightGreen = Color(0xFF86D9A8);
  static const Color _track = Color(0xFFEAF3ED);
  static const Color _dark = Color(0xFF12372A);

  static const List<String> _dayNames = [
    'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min',
  ];
  static const List<double> _steps = [
    1, 2, 5, 10, 25, 50, 100, 250, 500, 1000, 2500,
  ];

  _Metric _metric = _Metric.xp;

  double _value(DailyActivity d) =>
      (_metric == _Metric.xp ? d.xp : d.quizzes).toDouble();

  /// Langkah sumbu-Y yang "enak dibaca" agar maksimal 4 garis bantu.
  double _stepFor(double maxValue) {
    for (final s in _steps) {
      if (maxValue / s <= 4) return s;
    }
    return _steps.last;
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: LearningStatsController.changes,
      builder: (context, _, _) {
        final data = LearningStatsController.lastDays(7);
        final values = data.map(_value).toList();
        final maxValue = values.fold<double>(0, (a, b) => a > b ? a : b);
        final step = _stepFor(maxValue);
        final maxY = step * 4;

        final totalXp = data.fold<int>(0, (a, d) => a + d.xp);
        final totalQuizzes = data.fold<int>(0, (a, d) => a + d.quizzes);
        final isEmpty = totalXp == 0 && totalQuizzes == 0;

        return Container(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          decoration: BoxDecoration(
            color: context.bg(Colors.white),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: context.line(Color(0xFFE3ECE5))),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Statistik Pembelajaran',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: context.fg(_dark),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '7 hari terakhir • $totalXp XP • $totalQuizzes kuis',
                style: TextStyle(fontSize: 12.5, color: context.fg(Color(0xFF68766D))),
              ),
              const SizedBox(height: 12),
              SegmentedButton<_Metric>(
                showSelectedIcon: false,
                style: ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  foregroundColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.selected)
                        ? Colors.white
                        : context.fg(_dark),
                  ),
                  backgroundColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.selected)
                        ? _green
                        : context.bg(Colors.white),
                  ),
                ),
                segments: const [
                  ButtonSegment(value: _Metric.xp, label: Text('XP')),
                  ButtonSegment(value: _Metric.quiz, label: Text('Kuis')),
                ],
                selected: {_metric},
                onSelectionChanged: (s) => setState(() => _metric = s.first),
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: 190,
                child: BarChart(
                  BarChartData(
                    minY: 0,
                    maxY: maxY,
                    barGroups: [
                      for (var i = 0; i < data.length; i++)
                        _makeBar(i, values[i], maxY, isToday: i == data.length - 1),
                    ],
                    titlesData: FlTitlesData(
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (value, meta) {
                            final i = value.toInt();
                            if (i < 0 || i >= data.length) {
                              return const SizedBox();
                            }
                            final isToday = i == data.length - 1;
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                _dayNames[data[i].date.weekday - 1],
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight:
                                      isToday ? FontWeight.w800 : FontWeight.w500,
                                  color: context.fg(isToday ? _green : Colors.black54),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 34,
                          interval: step,
                          getTitlesWidget: (value, meta) => Text(
                            value.toInt().toString(),
                            style: TextStyle(
                              fontSize: 10,
                              color: context.fg(Colors.black45),
                            ),
                          ),
                        ),
                      ),
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: step,
                    ),
                  ),
                ),
              ),
              if (isEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Belum ada aktivitas minggu ini. Selesaikan sebuah kuis '
                  'untuk mengisi grafik.',
                  style: TextStyle(fontSize: 12, color: context.fg(Color(0xFF68766D))),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  BarChartGroupData _makeBar(
    int x,
    double y,
    double maxY, {
    required bool isToday,
  }) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: y,
          color: isToday ? _green : _lightGreen,
          width: 18,
          borderRadius: BorderRadius.circular(6),
          backDrawRodData: BackgroundBarChartRodData(
            show: true,
            toY: maxY,
            color: context.bg(_track),
          ),
        ),
      ],
    );
  }
}
