import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:metabolic/database/database_helper.dart';
import 'package:metabolic/repositories/weight_repository.dart';
import 'package:metabolic/models/workout_entry.dart';
import 'package:metabolic/models/weight_entry.dart';
import 'package:metabolic/theme/app_theme.dart';
import 'package:metabolic/utils/exercise_catalog.dart';
import 'package:metabolic/widgets/glassmorphism_card.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => ReportsScreenState();
}

class ReportsScreenState extends State<ReportsScreen> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _allData = [];
  List<WeightEntry> _allWeights = [];
  late DateTime _currentWeekStart;

  @override
  void initState() {
    super.initState();
    _currentWeekStart = _getStartOfWeek(DateTime.now());
    _loadData();
  }

  void refresh() {
    _loadData();
  }

  DateTime _getStartOfWeek(DateTime date) {
    return DateTime(date.year, date.month, date.day)
        .subtract(Duration(days: date.weekday - 1));
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final data = await DatabaseHelper().getAllEntriesWithExercises();
      final weights = await WeightRepository().getAllWeights();
      if (mounted) {
        setState(() {
          _allData = data;
          _allWeights = weights;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading report data: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _nextWeek() {
    setState(() {
      _currentWeekStart = _currentWeekStart.add(const Duration(days: 7));
    });
  }

  void _previousWeek() {
    setState(() {
      _currentWeekStart = _currentWeekStart.subtract(const Duration(days: 7));
    });
  }

  /// Filter entries that fall within [weekStart, weekStart+6 days].
  List<Map<String, dynamic>> _entriesForWeek(DateTime weekStart) {
    final weekEnd = DateTime(
      weekStart.year,
      weekStart.month,
      weekStart.day + 6,
      23,
      59,
      59,
    );
    return _allData.where((d) {
      final entry = d['entry'] as WorkoutEntry;
      final entryDate = DateTime(entry.date.year, entry.date.month, entry.date.day);
      return !entryDate.isBefore(weekStart) && !entryDate.isAfter(weekEnd);
    }).toList()
      ..sort((a, b) =>
          (a['entry'] as WorkoutEntry).date.compareTo((b['entry'] as WorkoutEntry).date));
  }

  String _generateReportText() {
    final weekEnd = _currentWeekStart.add(const Duration(days: 6));
    final prevWeekStart = _currentWeekStart.subtract(const Duration(days: 7));

    final currentWeekData = _entriesForWeek(_currentWeekStart);
    final prevWeekData = _entriesForWeek(prevWeekStart);

    final dateRangeStr =
        '${DateFormat('MMM d').format(_currentWeekStart)} – ${DateFormat('MMM d, yyyy').format(weekEnd)}';

    final currentWeekWeights = _allWeights.where((w) {
      final d = DateTime(w.date.year, w.date.month, w.date.day);
      return !d.isBefore(_currentWeekStart) && !d.isAfter(weekEnd);
    }).toList();

    if (currentWeekData.isEmpty && currentWeekWeights.isEmpty) {
      return 'WEEKLY WORKOUT SUMMARY\n'
          '📅 $dateRangeStr\n'
          '━━━━━━━━━━━━━━━━━━━━━━━━━\n\n'
          'No sessions or weight recorded this week.';
    }

    // --- Build report text ---
    final buf = StringBuffer();
    buf.writeln('WEEKLY WORKOUT SUMMARY');
    buf.writeln('📅 $dateRangeStr');
    buf.writeln('━━━━━━━━━━━━━━━━━━━━━━━━━\n');

    if (currentWeekData.isEmpty) {
      buf.writeln('No workout sessions recorded this week.\n');
      buf.writeln('━━━━━━━━━━━━━━━━━━━━━━━━━\n');
    } else {
      // --- Aggregate counts and totals ---
      final typeCounts = <String, int>{};
      double totalEnergy = 0;
      double totalEnjoyment = 0;
      double totalDifficulty = 0;
      double totalBack = 0;
      final totalSessions = currentWeekData.length;

      int activeSessions = 0;
      for (var d in currentWeekData) {
        final entry = d['entry'] as WorkoutEntry;
        typeCounts[entry.type] = (typeCounts[entry.type] ?? 0) + 1;
        if (entry.type != 'Rest') {
          activeSessions++;
          totalEnergy += entry.energy;
          totalEnjoyment += entry.enjoyment;
          totalDifficulty += entry.difficulty;
          totalBack += entry.backComfort;
        }
      }

      final typeString =
          typeCounts.entries.map((e) => '${e.key}: ${e.value}').join(', ');

      buf.writeln('🏋️ Total Sessions: $totalSessions ($typeString)\n');

    buf.writeln('📈 SCALE REFERENCE (1–10):');
    buf.writeln('* Energy: 1 = exhausted, 10 = fully energized');
    buf.writeln('* Enjoyment: 1 = hated it, 10 = loved it');
    buf.writeln('* Difficulty (RPE): 1 = very easy, 10 = max effort');
    buf.writeln('* Back Comfort: 0 = no issues, 10 = severe pain\n');

    buf.writeln('📅 SESSION DETAILS:');
    buf.writeln('───────────────────');

    final dayFmt = DateFormat('EEE, MMM d');

    for (var d in currentWeekData) {
      final entry = d['entry'] as WorkoutEntry;
      final exercises = d['exercises'] as List<ExerciseLog>;

      buf.writeln('🗓️ ${dayFmt.format(entry.date)} — ${entry.type}');

      if (entry.type == 'Rest') {
        buf.writeln('  Rest Day 🛌');
      } else if (entry.type == 'Swimming') {
        final parts = <String>[];
        if (entry.duration != null) {
          final h = entry.duration! ~/ 60;
          final m = entry.duration! % 60;
          parts.add('Workout: ${h > 0 ? '${h}h ' : ''}${m}m');
        }
        if (entry.distance != null) {
          parts.add('Distance: ${entry.distance! % 1 == 0 ? entry.distance!.toInt() : entry.distance}m');
        }
        if (entry.activeKcal != null) parts.add('Active kcal: ${entry.activeKcal}');
        if (entry.totalKcal != null) parts.add('Total kcal: ${entry.totalKcal}');
        if (entry.avgPace != null && entry.avgPace!.isNotEmpty) parts.add('Pace: ${entry.avgPace}');
        if (entry.avgHeartRate != null) parts.add('Avg HR: ${entry.avgHeartRate}');
        if (parts.isNotEmpty) {
          buf.writeln('  ${parts.join(' | ')}');
        }

        buf.writeln(
            '  Energy: ${entry.energy} | Enjoyment: ${entry.enjoyment} | Difficulty: ${entry.difficulty} | Back: ${entry.backComfort}');
      } else {
        // Distance / Duration for walks etc.
        if (entry.distance != null || entry.duration != null || entry.totalKcal != null || entry.avgPace != null) {
          final parts = <String>[];
          if (entry.distance != null) parts.add('Distance: ${entry.distance!.toStringAsFixed(1)} km');
          if (entry.duration != null) {
            final h = entry.duration! ~/ 60;
            final m = entry.duration! % 60;
            parts.add('Duration: ${h > 0 ? '${h}h ' : ''}${m}m');
          }
          if (entry.activeKcal != null) parts.add('Active kcal: ${entry.activeKcal}');
          if (entry.totalKcal != null) parts.add('Total kcal: ${entry.totalKcal}');
          if (entry.type != 'Badminton' && entry.avgPace != null && entry.avgPace!.isNotEmpty) parts.add('Pace: ${entry.avgPace}');
          if (entry.elevationGain != null) parts.add('Elevation: ${entry.elevationGain!.toStringAsFixed(0)}m');
          if (entry.avgHeartRate != null) parts.add('Avg HR: ${entry.avgHeartRate}');
          if (entry.effort != null && entry.effort!.isNotEmpty) parts.add('Effort: ${entry.effort}');
          buf.writeln('  ${parts.join(' | ')}');
        }

        buf.writeln(
            '  Energy: ${entry.energy} | Enjoyment: ${entry.enjoyment} | Difficulty: ${entry.difficulty} | Back: ${entry.backComfort}');
      }

      if (exercises.isNotEmpty) {
        buf.writeln('  Exercises:');
        for (var ex in exercises) {
          buf.writeln(
            '    • ${ExerciseCatalog.formatReportLine(name: ex.name, weight: ex.weight, unit: ex.unit, sets: ex.sets, reps: ex.reps, duration: ex.duration, durationUnit: ex.durationUnit)}',
          );
        }
      }

      final notes = entry.improvement.trim();
      buf.writeln(
          '  Notes: ${notes.isEmpty || notes == 'No notes' ? 'No notes' : notes}\n');
    }

    // --- Weekly averages ---
    buf.writeln('📊 WEEK AVERAGES:');
    if (activeSessions > 0) {
      buf.writeln(
          '  Energy: ${(totalEnergy / activeSessions).toStringAsFixed(1)} | '
          'Enjoyment: ${(totalEnjoyment / activeSessions).toStringAsFixed(1)} | '
          'Difficulty: ${(totalDifficulty / activeSessions).toStringAsFixed(1)} | '
          'Back: ${(totalBack / activeSessions).toStringAsFixed(1)}\n');
    } else {
      buf.writeln('  No active sessions recorded this week.\n');
    }

    // --- Exercise Progression vs previous week ---
    buf.writeln('📈 EXERCISE PROGRESSION (vs. previous week):');
    buf.writeln('───────────────────');

    final currentMaxes = <String, ({double weight, int? sets, int reps, int? duration, String? durationUnit, String unit})>{};
    for (var d in currentWeekData) {
      for (var ex in d['exercises'] as List<ExerciseLog>) {
        final dur = ExerciseCatalog.resolveDuration(
          duration: ex.duration,
          durationUnit: ex.durationUnit,
          unit: ex.unit,
          reps: ex.reps,
          exerciseName: ex.name,
        );
        final existing = currentMaxes[ex.name];
        final score = dur.value ?? ex.reps;
        final existingScore = existing == null ? -1 : (existing.duration ?? existing.reps);
        if (existing == null ||
            ex.weight > existing.weight ||
            (ex.weight == existing.weight && score > existingScore)) {
          currentMaxes[ex.name] = (
            weight: ex.weight,
            sets: ex.sets,
            reps: ex.reps,
            duration: dur.value,
            durationUnit: dur.unit,
            unit: ex.unit,
          );
        }
      }
    }

    final prevMaxes = <String, ({double weight, int? sets, int reps, int? duration, String? durationUnit, String unit})>{};
    for (var d in prevWeekData) {
      for (var ex in d['exercises'] as List<ExerciseLog>) {
        final dur = ExerciseCatalog.resolveDuration(
          duration: ex.duration,
          durationUnit: ex.durationUnit,
          unit: ex.unit,
          reps: ex.reps,
          exerciseName: ex.name,
        );
        final existing = prevMaxes[ex.name];
        final score = dur.value ?? ex.reps;
        final existingScore = existing == null ? -1 : (existing.duration ?? existing.reps);
        if (existing == null ||
            ex.weight > existing.weight ||
            (ex.weight == existing.weight && score > existingScore)) {
          prevMaxes[ex.name] = (
            weight: ex.weight,
            sets: ex.sets,
            reps: ex.reps,
            duration: dur.value,
            durationUnit: dur.unit,
            unit: ex.unit,
          );
        }
      }
    }

    if (currentMaxes.isEmpty) {
      buf.writeln('No exercises recorded this week.');
    } else {
      for (var entry in currentMaxes.entries) {
        final name = entry.key;
        final curr = entry.value;
        final isTimedMin = curr.durationUnit == 'min' || curr.unit == 'min';
        final isTimedSec = curr.durationUnit == 'sec';
        final isBodyweightOnly = curr.weight == 0;
        final currDur = curr.duration ?? curr.reps;
        final setsPrefix = (curr.sets != null && curr.sets! > 0) ? '${curr.sets}×' : '';

        String labelStr;
        if (isTimedMin) {
          labelStr = curr.weight > 0
              ? 'Incline ${_formatNumber(curr.weight)}%, $currDur min'
              : '$currDur min';
        } else if (isTimedSec) {
          final loadPrefix = isBodyweightOnly
              ? 'BW'
              : '${_formatNumber(curr.weight)} ${ExerciseCatalog.sanitizeWeightedUnit(curr.unit)}';
          labelStr = '$loadPrefix, $setsPrefix$currDur sec';
        } else if (isBodyweightOnly) {
          labelStr = 'BW, $setsPrefix${curr.reps} reps';
        } else {
          labelStr = '${_formatNumber(curr.weight)} ${ExerciseCatalog.sanitizeWeightedUnit(curr.unit)}';
        }

        if (!prevMaxes.containsKey(name)) {
          buf.writeln('$name: $labelStr (new)');
        } else {
          final prev = prevMaxes[name]!;
          final prevDur = prev.duration ?? prev.reps;
          if (isTimedMin) {
            if (curr.weight != prev.weight) {
              final diff = curr.weight - prev.weight;
              buf.writeln('$name: $labelStr (${diff > 0 ? '+' : '-'}${_formatNumber(diff.abs())}% incline)');
            } else if (currDur != prevDur) {
              final diff = currDur - prevDur;
              buf.writeln('$name: $labelStr (${diff > 0 ? '+' : '-'}${diff.abs()} min)');
            } else {
              buf.writeln('$name: $labelStr (no change)');
            }
          } else if (isBodyweightOnly && prev.weight == 0) {
            final unitSuffix = isTimedSec ? 'sec' : 'reps';
            final currVal = isTimedSec ? currDur : curr.reps;
            final prevVal = isTimedSec ? prevDur : prev.reps;
            if (currVal > prevVal) {
              buf.writeln('$name: $labelStr (+${currVal - prevVal} $unitSuffix)');
            } else if (currVal < prevVal) {
              buf.writeln('$name: $labelStr (-${prevVal - currVal} $unitSuffix)');
            } else {
              buf.writeln('$name: $labelStr (no change)');
            }
          } else {
            final wUnit = ExerciseCatalog.sanitizeWeightedUnit(curr.unit);
            if (curr.weight > prev.weight) {
              buf.writeln('$name: $labelStr (+${_formatNumber(curr.weight - prev.weight)} $wUnit)');
            } else if (curr.weight < prev.weight) {
              buf.writeln('$name: $labelStr (-${_formatNumber(prev.weight - curr.weight)} $wUnit)');
            } else if (isTimedSec && currDur != prevDur) {
              final diff = currDur - prevDur;
              buf.writeln('$name: $labelStr (${diff > 0 ? '+' : '-'}${diff.abs()} sec)');
            } else {
              buf.writeln('$name: $labelStr (no change)');
            }
          }
        }
      }
    }
    buf.writeln('━━━━━━━━━━━━━━━━━━━━━━━━━\n');
  }

  // --- Weight Tracking Section ---
  buf.writeln(_generateWeightSection());

  return buf.toString();
}

  String _generateWeightSection() {
    final weekEnd = _currentWeekStart.add(const Duration(days: 6));
    final prevWeekStart = _currentWeekStart.subtract(const Duration(days: 7));
    final prevWeekEnd = _currentWeekStart.subtract(const Duration(days: 1));

    final currentWeekWeights = _allWeights.where((w) {
      final d = DateTime(w.date.year, w.date.month, w.date.day);
      return !d.isBefore(_currentWeekStart) && !d.isAfter(weekEnd);
    }).toList();

    final prevWeekWeights = _allWeights.where((w) {
      final d = DateTime(w.date.year, w.date.month, w.date.day);
      return !d.isBefore(prevWeekStart) && !d.isAfter(prevWeekEnd);
    }).toList();

    // Baseline = first ever weight entry
    final double? baseline = _allWeights.isNotEmpty ? _allWeights.first.weight : null;

    // Map weights by weekday (1=Mon, 7=Sun)
    final Map<int, double> weightsByDay = {};
    for (var w in currentWeekWeights) {
      weightsByDay[w.date.weekday] = w.weight;
    }

    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final buf = StringBuffer();
    buf.writeln('⚖️ WEIGHT TRACKING:');
    buf.writeln('───────────────────');

    for (int i = 1; i <= 7; i++) {
      final dayName = days[i - 1];
      if (weightsByDay.containsKey(i)) {
        buf.writeln('$dayName: ${weightsByDay[i]!.toStringAsFixed(1)} kg');
      } else {
        buf.writeln('$dayName: -');
      }
    }

    buf.writeln();

    // Current week average
    double? currentAvg;
    if (currentWeekWeights.isNotEmpty) {
      currentAvg = currentWeekWeights.map((w) => w.weight).reduce((a, b) => a + b) / currentWeekWeights.length;
      buf.writeln('Weekly Average: ${currentAvg.toStringAsFixed(1)} kg');
    } else {
      buf.writeln('Weekly Average: -');
    }

    // Previous week average
    double? prevAvg;
    if (prevWeekWeights.isNotEmpty) {
      prevAvg = prevWeekWeights.map((w) => w.weight).reduce((a, b) => a + b) / prevWeekWeights.length;
      buf.writeln('Previous Week Avg: ${prevAvg.toStringAsFixed(1)} kg');
    } else {
      buf.writeln('Previous Week Avg: -');
    }

    // Weekly change
    if (currentAvg != null && prevAvg != null) {
      final change = currentAvg - prevAvg;
      buf.writeln('Weekly Change: ${change > 0 ? '+' : ''}${change.toStringAsFixed(1)} kg');
    } else {
      buf.writeln('Weekly Change: -');
    }

    // Total lost from baseline
    if (currentAvg != null && baseline != null) {
      final totalLost = currentAvg - baseline;
      buf.writeln('Total Weight Lost (from ${baseline.toStringAsFixed(1)} kg): ${totalLost > 0 ? '+' : ''}${totalLost.toStringAsFixed(1)} kg');
    }

    buf.writeln('━━━━━━━━━━━━━━━━━━━━━━━━━');
    return buf.toString();
  }

  /// Format a double: show integer if whole, else 1 decimal.
  String _formatNumber(double v) {
    return v == v.truncateToDouble()
        ? v.toInt().toString()
        : v.toStringAsFixed(1);
  }

  // ───────────────────────── UI ─────────────────────────

  Widget _buildWeightDashboard() {
    final weekEnd = _currentWeekStart.add(const Duration(days: 6));
    final prevWeekStart = _currentWeekStart.subtract(const Duration(days: 7));
    final prevWeekEnd = _currentWeekStart.subtract(const Duration(days: 1));

    final currentWeekWeights = _allWeights.where((w) {
      final d = DateTime(w.date.year, w.date.month, w.date.day);
      return !d.isBefore(_currentWeekStart) && !d.isAfter(weekEnd);
    }).toList();

    final prevWeekWeights = _allWeights.where((w) {
      final d = DateTime(w.date.year, w.date.month, w.date.day);
      return !d.isBefore(prevWeekStart) && !d.isAfter(prevWeekEnd);
    }).toList();

    final double? baseline = _allWeights.isNotEmpty ? _allWeights.first.weight : null;

    double? currentAvg;
    if (currentWeekWeights.isNotEmpty) {
      currentAvg = currentWeekWeights.map((w) => w.weight).reduce((a, b) => a + b) / currentWeekWeights.length;
    }

    double? prevAvg;
    if (prevWeekWeights.isNotEmpty) {
      prevAvg = prevWeekWeights.map((w) => w.weight).reduce((a, b) => a + b) / prevWeekWeights.length;
    }

    final double? weeklyChange = (currentAvg != null && prevAvg != null) ? currentAvg - prevAvg : null;
    final double? totalLost = (currentAvg != null && baseline != null) ? currentAvg - baseline : null;

    return GlassmorphismCard(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildMetricColumn(
            '⚖️ Weekly Average',
            currentAvg != null ? '${currentAvg.toStringAsFixed(1)} kg' : '-',
            AppTheme.textPrimary,
          ),
          Container(width: 1, height: 36, color: AppTheme.border),
          _buildMetricColumn(
            '📉 Total Weight Lost',
            totalLost != null ? '${totalLost > 0 ? '+' : ''}${totalLost.toStringAsFixed(1)} kg' : '-',
            totalLost != null && totalLost < 0 ? AppTheme.success : (totalLost != null && totalLost > 0 ? AppTheme.error : AppTheme.textPrimary),
          ),
          Container(width: 1, height: 36, color: AppTheme.border),
          _buildMetricColumn(
            '📊 Weekly Change',
            weeklyChange != null ? '${weeklyChange > 0 ? '+' : ''}${weeklyChange.toStringAsFixed(1)} kg' : '-',
            weeklyChange != null && weeklyChange < 0 ? AppTheme.success : (weeklyChange != null && weeklyChange > 0 ? AppTheme.error : AppTheme.textPrimary),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricColumn(String label, String value, Color valueColor) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: valueColor)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: AppTheme.background,
        body: Center(
          child: CircularProgressIndicator(color: AppTheme.primary),
        ),
      );
    }

    final weekEnd = _currentWeekStart.add(const Duration(days: 6));
    final dateRangeStr =
        '${DateFormat('MMM d').format(_currentWeekStart)} – ${DateFormat('MMM d, yyyy').format(weekEnd)}';
    final currentWeekData = _entriesForWeek(_currentWeekStart);
    final sessionsCount = currentWeekData.length;
    final currentWeekWeights = _allWeights.where((w) {
      final d = DateTime(w.date.year, w.date.month, w.date.day);
      return !d.isBefore(_currentWeekStart) && !d.isAfter(weekEnd);
    }).toList();
    final weightCount = currentWeekWeights.length;

    String subtitle;
    if (sessionsCount == 0 && weightCount == 0) {
      subtitle = '0 sessions';
    } else if (sessionsCount == 0) {
      subtitle = '$weightCount weight ${weightCount == 1 ? 'entry' : 'entries'}';
    } else if (weightCount == 0) {
      subtitle = '$sessionsCount ${sessionsCount == 1 ? 'session' : 'sessions'}';
    } else {
      subtitle = '$sessionsCount ${sessionsCount == 1 ? 'session' : 'sessions'} · $weightCount ${weightCount == 1 ? 'weight' : 'weights'}';
    }

    final reportText = _generateReportText();

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.description, color: AppTheme.primary),
            SizedBox(width: 8),
            Text('Weekly Report',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        centerTitle: true,
        backgroundColor: AppTheme.background,
        elevation: 0,
      ),
      body: Column(
        children: [
          // ── Week selector ──
          Padding(
            padding: const EdgeInsets.all(16),
            child: GlassmorphismCard(
              padding:
                  const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left,
                        color: AppTheme.primary),
                    onPressed: _previousWeek,
                  ),
                  Column(
                    children: [
                      Text(
                        dateRangeStr,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: const TextStyle(
                            fontSize: 14, color: AppTheme.primary),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right,
                        color: AppTheme.primary),
                    onPressed: _nextWeek,
                  ),
                ],
              ),
            ),
          ),

          // ── Weight Dashboard ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _buildWeightDashboard(),
          ),
          const SizedBox(height: 8),

          // ── Report body ──
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GlassmorphismCard(
                padding: const EdgeInsets.all(16),
                child: SelectableText(
                  reportText,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 13,
                    height: 1.5,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
            ),
          ),

          // ── Copy to Clipboard button ──
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              width: double.infinity,
              height: 56,
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(16),
              ),
              child: ElevatedButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: reportText))
                      .then((_) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Report copied to clipboard!'),
                          backgroundColor: AppTheme.primary,
                        ),
                      );
                    }
                  });
                },
                icon: const Icon(Icons.copy, color: Colors.white),
                label: const Text(
                  'Copy to Clipboard',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
