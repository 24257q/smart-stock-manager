import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_motion.dart';
import '../core/theme/app_shadows.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/responsive.dart';
import '../models/dashboard_kpi_model.dart';
import 'app_card.dart';

class AppLineChart extends StatefulWidget {
  final List<TrendPoint> points;
  final String title;
  final String? subtitle;

  const AppLineChart({
    super.key,
    required this.points,
    required this.title,
    this.subtitle,
  });

  @override
  State<AppLineChart> createState() => _AppLineChartState();
}

class _AppLineChartState extends State<AppLineChart>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _progress;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: AppMotion.chart);
    _progress = CurvedAnimation(parent: _controller, curve: AppMotion.standard);
    _controller.forward();
  }

  @override
  void didUpdateWidget(covariant AppLineChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.points != widget.points) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (widget.points.isEmpty) return const SizedBox.shrink();

    final fullSpots = widget.points
        .asMap()
        .entries
        .map((e) => FlSpot(e.key.toDouble(), e.value.outboundQuantity))
        .toList();

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: AppMotion.slow,
      curve: AppMotion.standard,
      builder: (context, t, child) => Opacity(
        opacity: AppMotion.clampOpacity(t),
        child: Transform.translate(
          offset: Offset(0, (1 - t) * 16),
          child: child,
        ),
      ),
      child: AppCard(
        enableHover: !Responsive.isPhone(context),
        padding: EdgeInsets.all(
          Responsive.isPhone(context) ? AppSpacing.md : AppSpacing.lg,
        ),
        boxShadow: AppShadows.md(theme.colorScheme.shadow),
        child: AnimatedBuilder(
          animation: _progress,
          builder: (context, _) {
            final progress = _progress.value;
            final spots =
                fullSpots.map((s) => FlSpot(s.x, s.y * progress)).toList();
            final chartHeight = Responsive.chartHeight(context);
            final compact = Responsive.isPhone(context);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title,
                            style: compact
                                ? theme.textTheme.titleMedium
                                : theme.textTheme.titleLarge,
                          ),
                          if (widget.subtitle != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              widget.subtitle!,
                              maxLines: compact ? 2 : 3,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ],
                      ),
                    ),
                    Icon(
                      Icons.show_chart_rounded,
                      color: theme.colorScheme.primary.withValues(alpha: 0.6),
                    ),
                  ],
                ),
                SizedBox(height: compact ? AppSpacing.md : AppSpacing.lg),
                SizedBox(
                  height: chartHeight,
                  child: LineChart(
                    LineChartData(
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        getDrawingHorizontalLine: (v) => FlLine(
                          color: theme.colorScheme.outline.withValues(alpha: 0.25),
                          strokeWidth: 1,
                        ),
                      ),
                      titlesData: FlTitlesData(
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: compact ? 28 : 36,
                            getTitlesWidget: (v, m) => Text(
                              v.toInt().toString(),
                              style: theme.textTheme.labelMedium,
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 28,
                            interval: 2,
                            getTitlesWidget: (v, m) {
                              final i = v.toInt();
                              if (i < 0 || i >= widget.points.length) {
                                return const SizedBox.shrink();
                              }
                              final label = widget.points[i].date;
                              return Text(
                                label.length >= 5 ? label.substring(5) : label,
                                style: theme.textTheme.labelMedium,
                              );
                            },
                          ),
                        ),
                        rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                      ),
                      borderData: FlBorderData(show: false),
                      lineBarsData: [
                        LineChartBarData(
                          spots: spots,
                          isCurved: true,
                          color: theme.colorScheme.primary,
                          barWidth: 3.5,
                          dotData: FlDotData(show: progress > 0.9),
                          belowBarData: BarAreaData(
                            show: true,
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                theme.colorScheme.primary.withValues(alpha: 0.2 * progress),
                                theme.colorScheme.primary.withValues(alpha: 0.02),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
