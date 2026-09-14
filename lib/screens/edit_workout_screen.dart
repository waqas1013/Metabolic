import 'package:flutter/material.dart';
import 'package:metabolic/database/database_helper.dart';
import 'package:metabolic/database/firebase_helper.dart';
import 'package:metabolic/models/workout_entry.dart';
import 'package:metabolic/theme/app_theme.dart';
import 'package:metabolic/widgets/glassmorphism_card.dart';
import 'package:metabolic/widgets/metric_slider.dart';
import 'package:metabolic/widgets/exercise_input_card.dart';

class EditWorkoutScreen extends StatefulWidget {
  final WorkoutEntry entry;
  final List<ExerciseLog> exercises;

  const EditWorkoutScreen({
    super.key,
    required this.entry,
    required this.exercises,
  });

  @override
  State<EditWorkoutScreen> createState() => _EditWorkoutScreenState();
}

class _EditWorkoutScreenState extends State<EditWorkoutScreen> {
  late int _energy;
  late int _enjoyment;
  late int _backComfort;
  late int _difficulty;
  late String _selectedType;
  late TextEditingController _improvementController;
  late TextEditingController _distanceController;
  late TextEditingController _durationHoursController;
  late TextEditingController _durationMinutesController;
  late TextEditingController _activeKcalController;
  late TextEditingController _totalKcalController;
  late TextEditingController _elevationGainController;
  late TextEditingController _avgPaceController;
  late TextEditingController _avgHeartRateController;
  late TextEditingController _lapsController;
  late TextEditingController _poolLengthController;
  String? _selectedEffort;

  final List<TextEditingController> _exerciseNameControllers = [];
  final List<TextEditingController> _exerciseWeightControllers = [];
  final List<TextEditingController> _exerciseRepsControllers = [];
  final List<String> _exerciseUnits = [];

  bool _isSaving = false;
  List<String> _exerciseSuggestions = [];

  void _updateSwimmingDistance() {
    if (_selectedType != 'Swimming') return;
    final laps = int.tryParse(_lapsController.text.trim());
    final pool = double.tryParse(_poolLengthController.text.trim().replaceAll(',', '.'));
    if (laps != null && laps > 0 && pool != null && pool > 0) {
      final totalMeters = laps * pool;
      _distanceController.text = totalMeters % 1 == 0
          ? totalMeters.toInt().toString()
          : totalMeters.toStringAsFixed(1);
    }
  }

  @override
  void initState() {
    super.initState();
    final e = widget.entry;
    _energy = e.energy;
    _enjoyment = e.enjoyment;
    _backComfort = e.backComfort;
    _difficulty = e.difficulty;
    _selectedType = e.type;
    _improvementController = TextEditingController(
      text: e.improvement == 'No notes' ? '' : e.improvement,
    );
    _distanceController = TextEditingController(
      text: e.distance != null
          ? (e.distance! % 1 == 0 ? e.distance!.toInt().toString() : e.distance!.toString())
          : '',
    );
    final dur = e.duration;
    _durationHoursController = TextEditingController(
      text: dur != null && dur > 0 ? (dur ~/ 60 > 0 ? (dur ~/ 60).toString() : '') : '',
    );
    _durationMinutesController = TextEditingController(
      text: dur != null && dur > 0 ? (dur % 60 > 0 ? (dur % 60).toString() : '') : '',
    );
    _lapsController = TextEditingController(
      text: e.laps?.toString() ?? '',
    );
    _poolLengthController = TextEditingController(
      text: e.poolLength != null
          ? (e.poolLength! % 1 == 0 ? e.poolLength!.toInt().toString() : e.poolLength!.toString())
          : '',
    );
    _lapsController.addListener(_updateSwimmingDistance);
    _poolLengthController.addListener(_updateSwimmingDistance);
    _activeKcalController = TextEditingController(text: e.activeKcal?.toString() ?? '');
    _totalKcalController = TextEditingController(text: e.totalKcal?.toString() ?? '');
    _elevationGainController = TextEditingController(text: e.elevationGain?.toString() ?? '');
    _avgPaceController = TextEditingController(text: e.avgPace ?? '');
    _avgHeartRateController = TextEditingController(text: e.avgHeartRate?.toString() ?? '');
    _selectedEffort = e.effort;

    // Pre-populate exercise rows
    if (widget.exercises.isNotEmpty) {
      for (final ex in widget.exercises) {
        _exerciseNameControllers.add(TextEditingController(text: ex.name));
        _exerciseWeightControllers.add(
          TextEditingController(
            text: ex.weight > 0
                ? (ex.weight % 1 == 0 ? ex.weight.toInt().toString() : ex.weight.toString())
                : '',
          ),
        );
        _exerciseRepsControllers.add(
          TextEditingController(text: ex.reps > 0 ? ex.reps.toString() : ''),
        );
        _exerciseUnits.add(ex.unit);
      }
    } else {
      _addExercise();
    }

    _loadSuggestions();
  }

  Future<void> _loadSuggestions() async {
    final list = await DatabaseHelper().getExerciseLibrary();
    setState(() => _exerciseSuggestions = list);
  }

  @override
  void dispose() {
    _improvementController.dispose();
    _distanceController.dispose();
    _durationHoursController.dispose();
    _durationMinutesController.dispose();
    _activeKcalController.dispose();
    _totalKcalController.dispose();
    _elevationGainController.dispose();
    _avgPaceController.dispose();
    _avgHeartRateController.dispose();
    _lapsController.dispose();
    _poolLengthController.dispose();
    for (final c in _exerciseNameControllers) {
      c.dispose();
    }
    for (final c in _exerciseWeightControllers) {
      c.dispose();
    }
    for (final c in _exerciseRepsControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _addExercise() {
    setState(() {
      _exerciseNameControllers.add(TextEditingController());
      _exerciseWeightControllers.add(TextEditingController());
      _exerciseRepsControllers.add(TextEditingController());
      _exerciseUnits.add('kg');
    });
  }

  void _removeExercise(int index) {
    setState(() {
      _exerciseNameControllers[index].dispose();
      _exerciseWeightControllers[index].dispose();
      _exerciseRepsControllers[index].dispose();
      _exerciseNameControllers.removeAt(index);
      _exerciseWeightControllers.removeAt(index);
      _exerciseRepsControllers.removeAt(index);
      _exerciseUnits.removeAt(index);
    });
  }

  Future<void> _saveChanges() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    try {
      double? distance;
      int? duration;
      int? activeKcal;
      int? totalKcal;
      double? elevationGain;
      String? avgPace;
      int? avgHeartRate;
      String? effort;
      final exercises = <ExerciseLog>[];

      int? laps;
      double? poolLength;
      int? elapsedTime;

      if (_selectedType == 'Walk' || _selectedType == 'Badminton' || _selectedType == 'Swimming') {
        if (_selectedType == 'Walk' || _selectedType == 'Swimming') {
          distance = double.tryParse(_distanceController.text.replaceAll(',', '.'));
        }
        final hours = int.tryParse(_durationHoursController.text) ?? 0;
        final mins = int.tryParse(_durationMinutesController.text) ?? 0;
        duration = hours * 60 + mins;
        if (duration == 0) duration = null;

        if (_selectedType == 'Swimming') {
          laps = int.tryParse(_lapsController.text.trim());
          poolLength = double.tryParse(_poolLengthController.text.trim().replaceAll(',', '.'));
        }

        activeKcal = int.tryParse(_activeKcalController.text);
        totalKcal = int.tryParse(_totalKcalController.text);
        if (_selectedType == 'Walk') {
          elevationGain = double.tryParse(_elevationGainController.text.replaceAll(',', '.'));
        }
        final paceText = _avgPaceController.text.trim();
        avgPace = paceText.isNotEmpty ? paceText : null;
        avgHeartRate = int.tryParse(_avgHeartRateController.text);
        effort = _selectedType == 'Swimming' ? null : _selectedEffort;
      } else {
        for (int i = 0; i < _exerciseNameControllers.length; i++) {
          final name = _exerciseNameControllers[i].text.trim();
          final weightText = _exerciseWeightControllers[i].text.trim();
          final repsText = _exerciseRepsControllers[i].text.trim();
          if (name.isNotEmpty && (weightText.isNotEmpty || repsText.isNotEmpty)) {
            exercises.add(ExerciseLog(
              name: name,
              weight: double.tryParse(weightText.replaceAll(',', '.')) ?? 0,
              unit: _exerciseUnits[i],
              reps: int.tryParse(repsText) ?? 0,
            ));
          }
        }
      }

      final updatedEntry = widget.entry.copyWith(
        energy: _energy,
        enjoyment: _enjoyment,
        backComfort: _backComfort,
        difficulty: _difficulty,
        improvement: _improvementController.text.trim().isEmpty
            ? 'No notes'
            : _improvementController.text.trim(),
        type: _selectedType,
        distance: distance,
        duration: duration,
        activeKcal: activeKcal,
        totalKcal: totalKcal,
        elevationGain: elevationGain,
        avgPace: avgPace,
        avgHeartRate: avgHeartRate,
        effort: effort,
        laps: laps,
        poolLength: poolLength,
        elapsedTime: elapsedTime,
      );

      await DatabaseHelper().updateEntry(updatedEntry, exercises);
      FirebaseHelper().syncSingleWorkout(updatedEntry, exercises).catchError((e) {
        debugPrint("Firebase sync error: $e");
      });

      if (mounted) {
        Navigator.pop(context, true); // true = was edited
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving: $e'),
            backgroundColor: AppTheme.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Widget _buildTypeChip(String type, String emoji) {
    final selected = _selectedType == type;
    return GestureDetector(
      onTap: () => setState(() => _selectedType = type),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          gradient: selected ? AppTheme.primaryGradient : null,
          color: selected ? null : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppTheme.primary : Colors.white.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 16)),
            const SizedBox(width: 4),
            Text(
              type,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                color: selected ? Colors.white : Colors.white70,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Edit Workout'),
          actions: [
            TextButton.icon(
              onPressed: _isSaving ? null : _saveChanges,
              icon: _isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : const Icon(Icons.check, color: AppTheme.success),
              label: Text(
                _isSaving ? 'Saving...' : 'Save',
                style: const TextStyle(color: AppTheme.success, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Activity Type selector
            GlassmorphismCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Activity Type',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _buildTypeChip('Gym', '🏋️'),
                      _buildTypeChip('Walk', '🚶'),
                      _buildTypeChip('Badminton', '🏸'),
                      _buildTypeChip('Swimming', '🏊'),
                      _buildTypeChip('Rest', '🛌'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            if (_selectedType != 'Rest') ...[
              // Metric sliders
              MetricSlider(
                label: 'Energy Before Workout',
                value: _energy,
                min: 1,
                max: 10,
                emoji: '⚡',
                activeColor: AppTheme.primary,
                onChanged: (v) => setState(() => _energy = v),
              ),
              MetricSlider(
                label: 'Enjoyment',
                value: _enjoyment,
                min: 1,
                max: 10,
                emoji: '😊',
                activeColor: AppTheme.secondary,
                onChanged: (v) => setState(() => _enjoyment = v),
              ),
              MetricSlider(
                label: 'Back Comfort',
                value: _backComfort,
                min: 0,
                max: 10,
                emoji: '🔙',
                invertColors: true,
                subtitle: '0 = No issues  •  10 = Severe pain',
                activeColor: _backComfort > 5 ? AppTheme.error : AppTheme.success,
                onChanged: (v) => setState(() => _backComfort = v),
              ),
              MetricSlider(
                label: 'Difficulty',
                value: _difficulty,
                min: 1,
                max: 10,
                emoji: '💪',
                activeColor: AppTheme.warning,
                onChanged: (v) => setState(() => _difficulty = v),
              ),

              const SizedBox(height: 16),
            ],

            if (_selectedType == 'Walk' || _selectedType == 'Badminton' || _selectedType == 'Swimming') ...[
              GlassmorphismCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          _selectedType == 'Walk'
                              ? '🚶 Walk Details'
                              : _selectedType == 'Badminton'
                                  ? '🏸 Badminton Details'
                                  : '🏊 Swimming Details',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (_selectedType == 'Swimming') ...[
                      // 1. Workout Time
                      Row(
                        children: [
                          Expanded(child: _buildMetricField('Workout Time (Hrs)', _durationHoursController)),
                          const SizedBox(width: 12),
                          Expanded(child: _buildMetricField('Workout Time (Mins)', _durationMinutesController)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // 2. Distance
                      Row(
                        children: [
                          Expanded(child: _buildMetricField('Distance (m)', _distanceController, isDecimal: true)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // 3. Active Calories & Total Kilocalories
                      Row(
                        children: [
                          Expanded(child: _buildMetricField('Active kCal', _activeKcalController)),
                          const SizedBox(width: 12),
                          Expanded(child: _buildMetricField('Total kCal', _totalKcalController)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // 4. Avg Pace & Avg Heart Rate
                      Row(
                        children: [
                          Expanded(child: _buildMetricField('Avg Pace', _avgPaceController, isDecimal: true)),
                          const SizedBox(width: 12),
                          Expanded(child: _buildMetricField('Avg HR', _avgHeartRateController)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // 5. Laps & Pool Length
                      Row(
                        children: [
                          Expanded(child: _buildMetricField('Laps', _lapsController)),
                          const SizedBox(width: 12),
                          Expanded(child: _buildMetricField('Pool Length (m)', _poolLengthController, isDecimal: true)),
                        ],
                      ),
                    ] else ...[
                      if (_selectedType == 'Walk') ...[
                        Row(
                          children: [
                            Expanded(child: _buildMetricField('Distance (km)', _distanceController, isDecimal: true)),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
                      Row(
                        children: [
                          Expanded(child: _buildMetricField('Duration (Hrs)', _durationHoursController)),
                          const SizedBox(width: 12),
                          Expanded(child: _buildMetricField('Duration (Mins)', _durationMinutesController)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(child: _buildMetricField('Active kCal', _activeKcalController)),
                          const SizedBox(width: 12),
                          Expanded(child: _buildMetricField('Total kCal', _totalKcalController)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          if (_selectedType == 'Walk') ...[
                            Expanded(child: _buildMetricField('Elevation (m)', _elevationGainController, isDecimal: true)),
                            const SizedBox(width: 12),
                          ],
                          Expanded(child: _buildMetricField('Avg Pace', _avgPaceController, isDecimal: true)),
                          if (_selectedType != 'Walk') const SizedBox(width: 12),
                          if (_selectedType != 'Walk') Expanded(child: _buildMetricField('Avg HR', _avgHeartRateController)),
                        ],
                      ),
                      if (_selectedType == 'Walk') ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(child: _buildMetricField('Avg HR', _avgHeartRateController)),
                            const Spacer(),
                          ],
                        ),
                      ],
                      const SizedBox(height: 16),
                      const Text(
                        'Effort',
                        style: TextStyle(fontSize: 12, color: Colors.white70, fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: ['Easy', 'Moderate', 'Hard'].map((e) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(e),
                            selected: _selectedEffort == e,
                            onSelected: (sel) => setState(() => _selectedEffort = sel ? e : null),
                            selectedColor: AppTheme.primary,
                            backgroundColor: Colors.white.withValues(alpha: 0.1),
                            labelStyle: TextStyle(
                              color: _selectedEffort == e ? Colors.white : Colors.white70,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        )).toList(),
                      ),
                    ],
                  ],
                ),
              ),
            ] else if (_selectedType != 'Rest') ...[
              Row(
                children: [
                  const Text('🏋️', style: TextStyle(fontSize: 20)),
                  const SizedBox(width: 10),
                  const Text(
                    'Exercises & Weights',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: _addExercise,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        gradient: AppTheme.primaryGradient,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.add, color: Colors.white, size: 16),
                          SizedBox(width: 4),
                          Text('Add',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ...List.generate(_exerciseNameControllers.length, (i) {
                return ExerciseInputCard(
                  index: i,
                  nameController: _exerciseNameControllers[i],
                  weightController: _exerciseWeightControllers[i],
                  repsController: _exerciseRepsControllers[i],
                  unit: _exerciseUnits[i],
                  onUnitChanged: (u) => setState(() => _exerciseUnits[i] = u),
                  onRemove: () => _removeExercise(i),
                  suggestions: _exerciseSuggestions,
                );
              }),
            ],
            const SizedBox(height: 16),
            
            // Improvement text moved to bottom
            GlassmorphismCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('💡', style: TextStyle(fontSize: 20)),
                      const SizedBox(width: 10),
                      const Text(
                        'Notes / Comments',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _improvementController,
                    maxLines: 3,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'e.g., Better form, felt tired, nice weather...',
                      hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.3)),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppTheme.primary),
                      ),
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.03),
                      contentPadding: const EdgeInsets.all(14),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    ),
    );
  }

  Widget _buildMetricField(String label, TextEditingController controller, {bool isDecimal = false, bool isText = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: Colors.white70, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: isText ? TextInputType.text : (isDecimal ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.number),
          style: const TextStyle(color: Colors.white, fontSize: 14),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.04),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppTheme.primary),
            ),
          ),
        ),
      ],
    );
  }
}
