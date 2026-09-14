import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import 'package:metabolic/database/database_helper.dart';
import 'package:metabolic/database/firebase_helper.dart';
import 'package:metabolic/models/workout_entry.dart';
import 'package:metabolic/repositories/weight_repository.dart';
import 'package:metabolic/theme/app_theme.dart';
import 'package:metabolic/widgets/metric_slider.dart';
import 'package:metabolic/widgets/exercise_input_card.dart';
import 'package:metabolic/widgets/glassmorphism_card.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback? onEntrySaved;

  const HomeScreen({super.key, this.onEntrySaved});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  DateTime _selectedDate = DateTime.now();
  int _energy = 5;
  int _enjoyment = 5;
  int _backComfort = 0;
  int _difficulty = 5;
  final _improvementController = TextEditingController();

  String _selectedType = 'Gym';
  final _distanceController = TextEditingController();
  final _durationHoursController = TextEditingController();
  final _durationMinutesController = TextEditingController();
  final _activeKcalController = TextEditingController();
  final _totalKcalController = TextEditingController();
  final _elevationGainController = TextEditingController();
  final _avgPaceController = TextEditingController();
  final _avgHeartRateController = TextEditingController();
  final _lapsController = TextEditingController();
  final _poolLengthController = TextEditingController();
  String? _selectedEffort;

  final List<TextEditingController> _exerciseNameControllers = [];
  final List<TextEditingController> _exerciseWeightControllers = [];
  final List<TextEditingController> _exerciseRepsControllers = [];
  final List<String> _exerciseUnits = [];

  bool _isSaving = false;
  late AnimationController _saveAnimController;
  late Animation<double> _saveAnimation;
  List<String> _exerciseSuggestions = [];

  // Weight tracking
  final _bodyWeightController = TextEditingController();
  bool _weightSaved = false;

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
    _lapsController.addListener(_updateSwimmingDistance);
    _poolLengthController.addListener(_updateSwimmingDistance);
    _addExercise(); // start with one exercise row
    _loadSuggestions();
    _loadWeightForDate(_selectedDate);
    _saveAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _saveAnimation = CurvedAnimation(
      parent: _saveAnimController,
      curve: Curves.elasticOut,
    );
  }

  Future<void> _loadSuggestions() async {
    final list = await DatabaseHelper().getExerciseLibrary();
    setState(() {
      _exerciseSuggestions = list;
    });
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
    _saveAnimController.dispose();
    _bodyWeightController.dispose();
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

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppTheme.primary,
              surface: AppTheme.surface,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
      _loadWeightForDate(picked);
    }
  }

  Future<void> _loadWeightForDate(DateTime date) async {
    try {
      final entry = await WeightRepository().getWeightForDate(date);
      if (mounted) {
        setState(() {
          _weightSaved = entry != null;
          _bodyWeightController.text = entry != null ? entry.weight.toString() : '';
        });
      }
    } catch (e) {
      debugPrint('Error loading weight: $e');
    }
  }

  Future<void> _saveWeight() async {
    final weightText = _bodyWeightController.text.trim().replaceAll(',', '.');
    if (weightText.isEmpty) return;
    final weight = double.tryParse(weightText);
    if (weight == null || weight <= 0) return;

    try {
      await WeightRepository().saveWeight(_selectedDate, weight);
      setState(() => _weightSaved = true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Weight saved!'),
            backgroundColor: AppTheme.primary,
            duration: Duration(seconds: 1),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error saving weight: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving weight: $e'),
            backgroundColor: AppTheme.error,
          ),
        );
      }
    }
  }

  Future<void> _saveEntry() async {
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
        // Gym/Calisthenics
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

      final entry = WorkoutEntry(
        syncId: const Uuid().v4(),
        date: _selectedDate,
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

      final entryId = await DatabaseHelper().insertEntry(entry, exercises);
      final savedEntry = entry.copyWith(id: entryId);
      FirebaseHelper().syncSingleWorkout(savedEntry, exercises).catchError((e) {
        debugPrint("Firebase sync error: $e");
      });
      _saveAnimController.forward(from: 0);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: AppTheme.success),
                const SizedBox(width: 12),
                Text('Workout logged! ${_selectedType == 'Walk' ? '🚶' : _selectedType == 'Badminton' ? '🏸' : _selectedType == 'Swimming' ? '🏊' : _selectedType == 'Rest' ? '🛌' : '💪'}'),
              ],
            ),
            backgroundColor: AppTheme.surface,
          ),
        );
        _resetForm();
        _loadSuggestions();
        widget.onEntrySaved?.call();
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

  void _resetForm() {
    setState(() {
      _selectedDate = DateTime.now();
      _energy = 5;
      _enjoyment = 5;
      _backComfort = 0;
      _difficulty = 5;
      _selectedType = 'Gym';
      _distanceController.clear();
      _durationHoursController.clear();
      _durationMinutesController.clear();
      _activeKcalController.clear();
      _totalKcalController.clear();
      _elevationGainController.clear();
      _avgPaceController.clear();
      _avgHeartRateController.clear();
      _lapsController.clear();
      _poolLengthController.clear();
      _selectedEffort = null;
      _improvementController.clear();
      for (final c in _exerciseNameControllers) {
        c.dispose();
      }
      for (final c in _exerciseWeightControllers) {
        c.dispose();
      }
      for (final c in _exerciseRepsControllers) {
        c.dispose();
      }
      _exerciseNameControllers.clear();
      _exerciseWeightControllers.clear();
      _exerciseRepsControllers.clear();
      _exerciseUnits.clear();
      _addExercise();
    });
    _loadWeightForDate(_selectedDate);
  }

  void _showAccountSettingsDialog(BuildContext context) {
    final email = FirebaseHelper().userEmail ?? 'Unknown';

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: AppTheme.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.cloud_done, color: AppTheme.success),
              SizedBox(width: 10),
              Text(
                'Account',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Sync Status: Backed Up ✅',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text(
                'Signed in as: $email',
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 6),
              const Text(
                'Your workouts and weights are automatically synced to the cloud.',
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
              const SizedBox(height: 16),
              Center(
                child: ElevatedButton.icon(
                  onPressed: () async {
                    Navigator.pop(context); // Close dialog
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Syncing data with cloud...')),
                    );
                    try {
                      // Perform Bi-directional Sync (LWW)
                      await FirebaseHelper().performSync();
                      
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Sync complete!'), backgroundColor: AppTheme.success),
                        );
                        _resetForm(); // Reload data on current screen
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Sync failed: $e'), backgroundColor: AppTheme.error),
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.sync),
                  label: const Text('Force Sync Now'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Close', style: TextStyle(color: Colors.white54)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.error.withValues(alpha: 0.2),
                foregroundColor: AppTheme.error,
                elevation: 0,
                side: const BorderSide(color: AppTheme.error, width: 1),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () async {
                Navigator.pop(ctx);
                await FirebaseHelper().logout();
              },
              child: const Text('Log Out', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTypeChip(String type, String emoji) {
    final selected = _selectedType == type;
    return GestureDetector(
      onTap: () => setState(() => _selectedType = type),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          gradient: selected ? AppTheme.primaryGradient : null,
          color: selected ? null : AppTheme.surfaceLight.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? Colors.transparent : Colors.white.withValues(alpha: 0.08),
            width: 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppTheme.primary.withValues(alpha: 0.35),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 16)),
            const SizedBox(width: 6),
            Text(
              type,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                color: selected ? Colors.white : AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 90,
            floating: true,
            pinned: true,
            backgroundColor: AppTheme.background,
            actions: [
              IconButton(
                icon: const Icon(
                  Icons.account_circle_outlined,
                  color: AppTheme.textSecondary,
                ),
                onPressed: () {
                  _showAccountSettingsDialog(context);
                },
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              title: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.fitness_center, size: 20, color: AppTheme.primary),
                  SizedBox(width: 8),
                  Text('Metabolic',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.textPrimary, letterSpacing: -0.3)),
                ],
              ),
              background: Container(
                color: AppTheme.background,
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(20),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Date selector
                GlassmorphismCard(
                  onTap: _pickDate,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today,
                          color: AppTheme.primary, size: 20),
                      const SizedBox(width: 12),
                      Text(
                        DateFormat('EEEE, MMMM d, yyyy').format(_selectedDate),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      Icon(Icons.edit,
                          color: AppTheme.textMuted, size: 18),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Morning Weight card
                GlassmorphismCard(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      const Icon(Icons.monitor_weight, color: AppTheme.primary, size: 20),
                      const SizedBox(width: 10),
                      const Text(
                        'Weight',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 80,
                        child: TextField(
                          controller: _bodyWeightController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          style: const TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600),
                          decoration: InputDecoration(
                            hintText: 'kg',
                            hintStyle: TextStyle(color: AppTheme.textMuted),
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                          ),
                          onChanged: (_) => setState(() => _weightSaved = false),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text('kg', style: TextStyle(color: AppTheme.textMuted, fontSize: 14)),
                      const Spacer(),
                      SizedBox(
                        height: 32,
                        child: ElevatedButton(
                          onPressed: _weightSaved ? null : _saveWeight,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _weightSaved ? AppTheme.success : AppTheme.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          child: Text(
                            _weightSaved ? '✓' : 'Save',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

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
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        alignment: WrapAlignment.start,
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

                // Metric sliders
                if (_selectedType != 'Rest') ...[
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
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            gradient: AppTheme.primaryGradient,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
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
                          hintText:
                              'e.g., Better form, felt tired, nice weather...',
                          hintStyle:
                              TextStyle(color: Colors.white.withValues(alpha: 0.3)),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                                color: Colors.white.withValues(alpha: 0.1)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                                color: Colors.white.withValues(alpha: 0.1)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                const BorderSide(color: AppTheme.primary),
                          ),
                          filled: true,
                          fillColor: Colors.white.withValues(alpha: 0.03),
                          contentPadding: const EdgeInsets.all(14),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),

                // Save button
                ScaleTransition(
                  scale: Tween(begin: 1.0, end: 1.05).animate(_saveAnimation),
                  child: GestureDetector(
                    onTap: _isSaving ? null : _saveEntry,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      decoration: BoxDecoration(
                        gradient: AppTheme.primaryGradient,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primary.withValues(alpha: 0.3),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Center(
                        child: _isSaving
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation(Colors.white),
                                ),
                              )
                            : const Text(
                                'Save Workout 💾',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  letterSpacing: -0.2,
                                ),
                              ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 40),
              ]),
            ),
          ),
        ],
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
