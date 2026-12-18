import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../utils/formatters.dart';

/// Linha de evolução com área em gradiente de lava.
class LavaLineChart extends StatelessWidget {
  const LavaLineChart({super.key, required this.points, this.unit = '', this.height = 220, this.color = AppColors.lava});

  final List<(DateTime, double)> points;
  final String unit;
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    if (points.length < 2) {
      return SizedBox(
        height: height,
        child: Center(child: Text('Registre ao menos 2 sessões para ver a evolução.', style: t.bodySmall)),
      );
    }
    final values = points.map((p) => p.$2).toList();
    var minY = values.reduce(math.min);
    var maxY = values.reduce(math.max);
    final pad = math.max((maxY - minY) * 0.15, maxY * 0.02 + 0.5);
    minY = math.max(0, minY - pad);
    maxY = maxY + pad;
    final spots = [for (var i = 0; i < points.length; i++) FlSpot(i.toDouble(), points[i].$2)];
    final labelEvery = math.max(1, (points.length / 4).ceil());

    return SizedBox(
      height: height,
      child: LineChart(
        LineChartData(
          minY: minY,
          maxY: maxY,
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval: (maxY - minY) / 4,
            getDrawingHorizontalLine: (_) => const FlLine(color: Color(0xFF24232C), strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 44,
                interval: (maxY - minY) / 4,
                getTitlesWidget: (v, meta) => Text(Fmt.number(v, maxDecimals: v.abs() < 10 ? 1 : 0), style: t.labelSmall),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 26,
                interval: 1,
                getTitlesWidget: (v, meta) {
                  final i = v.toInt();
                  if (i < 0 || i >= points.length || i % labelEvery != 0) return const SizedBox();
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(Fmt.dayMonth(points[i].$1), style: t.labelSmall),
                  );
                },
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => AppColors.obsidian3,
              getTooltipItems: (spots) => [
                for (final s in spots)
                  LineTooltipItem(
                    '${Fmt.number(s.y, maxDecimals: 1)} $unit\n${Fmt.dayMonth(points[s.x.toInt()].$1)}',
                    t.labelMedium!.copyWith(color: AppColors.textPrimary),
                  ),
              ],
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              curveSmoothness: 0.25,
              preventCurveOverShooting: true,
              color: color,
              barWidth: 3,
              shadow: Shadow(color: color.withValues(alpha: 0.6), blurRadius: 10),
              dotData: FlDotData(
                getDotPainter: (spot, _, _, i) => FlDotCirclePainter(
                  radius: i == points.length - 1 ? 4.5 : 2.5,
                  color: i == points.length - 1 ? AppColors.ember : color,
                  strokeWidth: 0,
                ),
              ),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  colors: [color.withValues(alpha: 0.32), color.withValues(alpha: 0)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ],
        ),
        duration: const Duration(milliseconds: 400),
      ),
    );
  }
}

/// Barras simples (ex.: volume semanal).
class LavaBarChart extends StatelessWidget {
  const LavaBarChart({super.key, required this.values, required this.labels, this.height = 200, this.highlightLast = true, this.formatter});

  final List<double> values;
  final List<String> labels;
  final double height;
  final bool highlightLast;
  final String Function(double)? formatter;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final maxV = values.isEmpty ? 1.0 : math.max(1.0, values.reduce(math.max));
    // Celular: gráfico mais baixo, para não ocupar a tela inteira.
    final h = MediaQuery.sizeOf(context).width < 600 ? height * 0.72 : height;
    return SizedBox(
      height: h,
      child: BarChart(
        BarChartData(
          maxY: maxV * 1.15,
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: const AxisTitles(),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                getTitlesWidget: (v, meta) {
                  final i = v.toInt();
                  if (i < 0 || i >= labels.length) return const SizedBox();
                  return Padding(padding: const EdgeInsets.only(top: 6), child: Text(
                      labels[i],
                      maxLines: 1,
                      softWrap: false,
                      textScaler: TextScaler.noScaling,
                      style: t.labelSmall?.copyWith(fontSize: 10, letterSpacing: 0),
                    ),
                  );
                },
              ),
            ),
          ),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => AppColors.obsidian3,
              getTooltipItem: (group, _, rod, _) => BarTooltipItem(
                formatter?.call(rod.toY) ?? Fmt.number(rod.toY, maxDecimals: 1),
                t.labelMedium!.copyWith(color: AppColors.textPrimary),
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < values.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: values[i],
                    width: 18,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                    gradient: highlightLast && i == values.length - 1
                        ? AppColors.lavaGradient
                        : const LinearGradient(
                            colors: [Color(0xFF3A2F5E), Color(0xFF8B7FD1)],
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                          ),
                    backDrawRodData: BackgroundBarChartRodData(show: true, toY: maxV * 1.15, color: const Color(0xFF15141A)),
                  ),
                ],
              ),
          ],
        ),
        duration: const Duration(milliseconds: 400),
      ),
    );
  }
}
