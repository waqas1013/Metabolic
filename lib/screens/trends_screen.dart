import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:metabolic/database/database_helper.dart';
import 'package:metabolic/models/weight_entry.dart';
import 'package:metabolic/theme/app_theme.dart';
import 'package:metabolic/utils/exercise_catalog.dart';
import 'package:metabolic/widgets/glassmorphism_card.dart';

class TrendsScreen extends StatefulWidget {
  const TrendsScreen({super.key});

  @override
  State<TrendsScreen> createState() => TrendsScreenState();
}

class TrendsScreenState extends State<TrendsScreen> {
  bool _isLoading = true;
  List<WeightEntry> _weights = [];
  List<Map<String, dynamic>> _recentExercises = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void refresh() {
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final db = DatabaseHelper();
    
    // Load body weights
    final weights = await db.getAllWeights();
    
    // Load recent exercises stats
    final recentExercises = await db.getRecentExercisesStats();

    setState(() {
      _weights = weights;
      _recentExercises = recentExercises;
      _isLoading = false;
    });
  }

  Widget _buildBodyWeightCard() {
    return GlassmorphismCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.monitor_weight_outlined, color: AppTheme.primary, size: 24),
              SizedBox(width: 10),
              Text(
                'Body Weight Progression',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_weights.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  'No body weight logged yet.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.textMuted, fontSize: 14),
                ),
              ),
            )
          else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  _weights.last.weight.toStringAsFixed(1),
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(width: 6),
                const Text(
                  'kg (Current)',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const Spacer(),
                if (_weights.length > 1) _buildWeightTrendBadge(),
              ],
            ),
            if (_weights.length > 1) ...[
              const SizedBox(height: 24),
              SizedBox(
                height: 160,
                child: _buildWeightSparkline(),
              ),
            ]
          ]
        ],
      ),
    );
  }

  Widget _buildWeightTrendBadge() {
    final current = _weights.last.weight;
    final previous = _weights[_weights.length - 2].weight;
    final diff = current - previous;
    final isDown = diff <= 0;
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isDown ? AppTheme.primary.withValues(alpha: 0.15) : AppTheme.error.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isDown ? Icons.arrow_downward : Icons.arrow_upward,
            size: 14,
            color: isDown ? AppTheme.primary : AppTheme.error,
          ),
          const SizedBox(width: 4),
          Text(
            '${diff.abs().toStringAsFixed(1)} kg',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: isDown ? AppTheme.primary : AppTheme.error,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeightSparkline() {
    final spots = _weights.asMap().entries.map((e) {
      return FlSpot(e.key.toDouble(), e.value.weight);
    }).toList();

    final maxVal = spots.map((s) => s.y).reduce((a, b) => a > b ? a : b);
    final minVal = spots.map((s) => s.y).reduce((a, b) => a < b ? a : b);
    final range = (maxVal - minVal).clamp(2.0, double.infinity);

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (value) => const FlLine(
            color: AppTheme.border,
            strokeWidth: 1,
          ),
        ),
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              getTitlesWidget: (value, meta) {
                if (value.toInt() < 0 || value.toInt() >= _weights.length) return const SizedBox.shrink();
                final date = _weights[value.toInt()].date;
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    DateFormat('M/d').format(date),
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppTheme.textMuted,
                    ),
                  ),
                );
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 36,
              getTitlesWidget: (value, meta) => Text(
                value.toInt().toString(),
                style: const TextStyle(
                  fontSize: 10,
                  color: AppTheme.textMuted,
                ),
              ),
            ),
          ),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        minX: 0,
        maxX: spots.length.toDouble() - 1,
        minY: (minVal - range * 0.2).floorToDouble(),
        maxY: (maxVal + range * 0.2).ceilToDouble(),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            curveSmoothness: 0.35,
            gradient: AppTheme.primaryGradient,
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: spots.length < 20,
              getDotPainter: (spot, meta, chartData, barIndex) => FlDotCirclePainter(
                radius: 4,
                color: AppTheme.primary,
                strokeWidth: 2,
                strokeColor: AppTheme.surface,
              ),
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [
                  AppTheme.primary.withValues(alpha: 0.22),
                  AppTheme.primary.withValues(alpha: 0.0),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ],
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => AppTheme.surfaceLight,
            getTooltipItems: (touchedSpots) {
              return touchedSpots.map((spot) {
                final date = _weights[spot.x.toInt()].date;
                return LineTooltipItem(
                  '${spot.y.toStringAsFixed(1)} kg\n${DateFormat('MMM d').format(date)}',
                  const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                );
              }).toList();
            },
          ),
        ),
      ),
    );
  }

  Widget _buildRecentExercisesCard() {
    return GlassmorphismCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.history, color: AppTheme.secondary, size: 24),
              SizedBox(width: 10),
              Text(
                'Last Time I Lifted',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Quick reference for your most recent exercises.',
            style: TextStyle(
              fontSize: 13,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          if (_recentExercises.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  'No exercises logged yet.',
                  style: TextStyle(color: AppTheme.textMuted, fontSize: 14),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _recentExercises.length,
              separatorBuilder: (context, index) => const Divider(
                color: AppTheme.border,
                height: 1,
              ),
              itemBuilder: (context, index) {
                final ex = _recentExercises[index];
                final date = DateTime.parse(ex['lastDate']);
                final daysAgo = DateTime.now().difference(date).inDays;
                
                String timeText;
                if (daysAgo == 0) {
                  timeText = 'Today';
                } else if (daysAgo == 1) {
                  timeText = 'Yesterday';
                } else {
                  timeText = '$daysAgo days ago';
                }

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              ex['name'],
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              timeText,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppTheme.secondary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppTheme.secondary.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Text(
                          ExerciseCatalog.formatCompactSummary(
                            weight: (ex['weight'] as num).toDouble(),
                            unit: ex['unit'] as String,
                            sets: (ex['sets'] as num?)?.toInt(),
                            reps: (ex['reps'] as num?)?.toInt() ?? 0,
                            duration: (ex['duration'] as num?)?.toInt(),
                            durationUnit: ex['durationUnit'] as String?,
                            exerciseName: ex['name'] as String?,
                          ),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.secondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.insights, size: 22, color: AppTheme.primary),
            SizedBox(width: 8),
            Text('Insights'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildBodyWeightCard(),
                  const SizedBox(height: 20),
                  _buildRecentExercisesCard(),
                  const SizedBox(height: 40),
                ],
              ),
            ),
    );
  }
}
