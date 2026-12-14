import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:metabolic/database/database_helper.dart';
import 'package:metabolic/models/workout_entry.dart';
import 'package:metabolic/theme/app_theme.dart';
import 'package:metabolic/utils/exercise_catalog.dart';
import 'package:metabolic/widgets/glassmorphism_card.dart';
import 'package:metabolic/screens/edit_workout_screen.dart';
import 'package:metabolic/database/firebase_helper.dart';

class EntryDetailScreen extends StatefulWidget {
  final WorkoutEntry entry;
  final List<ExerciseLog> exercises;

  const EntryDetailScreen({
    super.key,
    required this.entry,
    required this.exercises,
  });

  @override
  State<EntryDetailScreen> createState() => _EntryDetailScreenState();
}

class _EntryDetailScreenState extends State<EntryDetailScreen> {
  late WorkoutEntry entry;
  late List<ExerciseLog> exercises;
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    entry = widget.entry;
    exercises = widget.exercises;
  }

  Future<void> _deleteEntry(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Workout?',
            style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.bold)),
        content: const Text('This action cannot be undone.',
            style: TextStyle(color: AppTheme.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: AppTheme.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: AppTheme.error)),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await DatabaseHelper().deleteEntry(entry.id!);
      FirebaseHelper().deleteWorkoutFromCloud(entry).catchError((e) {
        debugPrint("Firebase delete error: $e");
      });
      if (context.mounted) {
        Navigator.pop(context, true);
      }
    }
  }

  Future<void> _editEntry(BuildContext context) async {
    final edited = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EditWorkoutScreen(
          entry: entry,
          exercises: exercises,
        ),
      ),
    );
    if (edited == true && context.mounted) {
      // Reload updated data from database
      final updatedExercises = await DatabaseHelper().getExercisesForEntry(entry.id!);
      final allEntries = await DatabaseHelper().getAllEntries();
      final updatedEntry = allEntries.firstWhere((e) => e.id == entry.id);
      setState(() {
        entry = updatedEntry;
        exercises = updatedExercises;
        _hasChanges = true;
      });
    }
  }

  Widget _buildMetricRow(String emoji, String label, int value, int maxValue,
      {bool invert = false}) {
    final normalized = value / maxValue.clamp(1, 10);
    final color = AppTheme.scoreColor(normalized, invert: !invert);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 24)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: value / maxValue,
                    backgroundColor: AppTheme.surfaceLight,
                    valueColor: AlwaysStoppedAnimation(color),
                    minHeight: 6,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Text(
            '$value',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          Text(
            '/$maxValue',
            style: const TextStyle(
              fontSize: 14,
              color: AppTheme.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDuration(int totalMinutes) {
    if (totalMinutes < 60) return '$totalMinutes min';
    final h = totalMinutes ~/ 60;
    final m = totalMinutes % 60;
    if (m == 0) return '${h}h';
    return '${h}h ${m}m';
  }

  Widget _buildActivityMetric(String label, String value) {
    return Container(
      width: 100, // Fixed width for wrap grid look
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTheme.primary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Navigator.pop(context, _hasChanges);
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context, _hasChanges),
          ),
          title: Text(DateFormat('EEEE, MMM d').format(entry.date)),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined, color: AppTheme.textSecondary),
            onPressed: () => _editEntry(context),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: AppTheme.error),
            onPressed: () => _deleteEntry(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Metrics card
            if (entry.type != 'Rest') ...[
              GlassmorphismCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            gradient: AppTheme.primaryGradient,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            'Metrics',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildMetricRow('⚡', 'Energy', entry.energy, 10),
                    _buildMetricRow('😊', 'Enjoyment', entry.enjoyment, 10),
                    _buildMetricRow('🔙', 'Back Comfort', entry.backComfort, 10,
                        invert: true),
                    _buildMetricRow('💪', 'Difficulty', entry.difficulty, 10),
                  ],
                ),
              ),

              const SizedBox(height: 16),
            ],

            // Improvement card
            GlassmorphismCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('💡', style: TextStyle(fontSize: 20)),
                      const SizedBox(width: 10),
                      Text(
                        entry.type == 'Rest' ? 'Notes / What Improved' : 'Notes / Comments',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    entry.improvement,
                    style: const TextStyle(
                      fontSize: 15,
                      color: AppTheme.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Activity / Exercises details card
            if (entry.type == 'Walk' || entry.type == 'Badminton' || entry.type == 'Swimming' || entry.type == 'Other')
              GlassmorphismCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          entry.type == 'Walk'
                              ? '🚶 Walk Details'
                              : entry.type == 'Badminton'
                                  ? '🏸 Badminton Details'
                                  : entry.type == 'Swimming'
                                      ? '🏊 Swimming Details'
                                      : '🏃 Activity Details',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 16,
                      runSpacing: 16,
                      alignment: WrapAlignment.center,
                      children: [
                        if (entry.type == 'Swimming') ...[
                          if (entry.duration != null) _buildActivityMetric('Workout Time', _formatDuration(entry.duration!)),
                          if (entry.distance != null) _buildActivityMetric('Distance', '${entry.distance! % 1 == 0 ? entry.distance!.toInt() : entry.distance} m'),
                          if (entry.activeKcal != null) _buildActivityMetric('Active kCal', '${entry.activeKcal}'),
                          if (entry.totalKcal != null) _buildActivityMetric('Total kCal', '${entry.totalKcal}'),
                          if (entry.type != 'Badminton' && entry.avgPace != null && entry.avgPace!.isNotEmpty) _buildActivityMetric('Avg Pace', entry.avgPace!),
                          if (entry.avgHeartRate != null) _buildActivityMetric('Avg HR', '${entry.avgHeartRate} bpm'),
                        ] else ...[
                          if (entry.distance != null) _buildActivityMetric('Distance', '${entry.distance} km'),
                          if (entry.duration != null) _buildActivityMetric('Duration', _formatDuration(entry.duration!)),
                          if (entry.activeKcal != null) _buildActivityMetric('Active kCal', '${entry.activeKcal}'),
                          if (entry.totalKcal != null) _buildActivityMetric('Total kCal', '${entry.totalKcal}'),
                          if (entry.elevationGain != null) _buildActivityMetric('Elevation', '${entry.elevationGain} m'),
                          if (entry.type != 'Badminton' && entry.avgPace != null && entry.avgPace!.isNotEmpty) _buildActivityMetric('Avg Pace', entry.avgPace!),
                          if (entry.avgHeartRate != null) _buildActivityMetric('Avg HR', '${entry.avgHeartRate} bpm'),
                          if (entry.effort != null && entry.effort!.isNotEmpty) _buildActivityMetric('Effort', entry.effort!),
                        ],
                      ],
                    ),
                  ],
                ),
              )
            else if (exercises.isNotEmpty)
              GlassmorphismCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text('🏋️', style: TextStyle(fontSize: 20)),
                        const SizedBox(width: 10),
                        Text(
                          'Exercises (${exercises.length})',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    ...exercises.asMap().entries.map((e) {
                      final idx = e.key;
                      final ex = e.value;
                      return Container(
                        margin: EdgeInsets.only(
                            bottom: idx < exercises.length - 1 ? 10 : 0),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceLight.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                gradient: AppTheme.primaryGradient,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Center(
                                child: Text(
                                  '${idx + 1}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                ex.name,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                            ),
                            Builder(
                              builder: (_) {
                                final dur = ExerciseCatalog.resolveDuration(
                                  duration: ex.duration,
                                  durationUnit: ex.durationUnit,
                                  unit: ex.unit,
                                  reps: ex.reps,
                                  exerciseName: ex.name,
                                );
                                final isCardioMin = ex.unit == 'min' || dur.unit == 'min';
                                final hasSets = ex.sets != null && ex.sets! > 0;

                                String? volumeLine;
                                if (dur.value != null && dur.unit == 'min') {
                                  volumeLine = '${dur.value} min';
                                } else if (dur.value != null && dur.unit == 'sec') {
                                  volumeLine = hasSets
                                      ? '${ex.sets} × ${dur.value} sec'
                                      : '${dur.value} sec';
                                } else if (hasSets && ex.reps > 0) {
                                  volumeLine = '${ex.sets} × ${ex.reps} reps';
                                } else if (hasSets) {
                                  volumeLine = '${ex.sets} set${ex.sets! > 1 ? 's' : ''}';
                                } else if (ex.reps > 0) {
                                  volumeLine = '${ex.reps} rep${ex.reps > 1 ? 's' : ''}';
                                }

                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    if (isCardioMin) ...[
                                      if (ex.weight > 0)
                                        Text(
                                          'Incline ${ExerciseCatalog.formatWeight(ex.weight)}%',
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.primary,
                                          ),
                                        ),
                                    ] else if (ex.weight > 0) ...[
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            ExerciseCatalog.formatWeight(ex.weight),
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w700,
                                              color: AppTheme.primary,
                                            ),
                                          ),
                                          const SizedBox(width: 2),
                                          Text(
                                            ExerciseCatalog.sanitizeWeightedUnit(ex.unit),
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: AppTheme.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ] else ...[
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        margin: const EdgeInsets.only(bottom: 2),
                                        decoration: BoxDecoration(
                                          color: AppTheme.primary.withValues(alpha: 0.16),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: const Text(
                                          'BW',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                            color: AppTheme.primary,
                                          ),
                                        ),
                                      ),
                                    ],
                                    if (volumeLine != null)
                                      Text(
                                        volumeLine,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: ex.weight > 0
                                              ? AppTheme.secondary
                                              : AppTheme.primary,
                                        ),
                                      ),
                                  ],
                                );
                              },
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    ),);
  }
}
