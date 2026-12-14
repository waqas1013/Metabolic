import 'package:flutter/material.dart';
import 'package:metabolic/models/workout_entry.dart';
import 'package:metabolic/utils/exercise_catalog.dart';

/// Holds per-row mutable form state for an exercise in HomeScreen / EditWorkoutScreen,
/// giving each row a stable identity key and clean disposal.
class ExerciseFormRow {
  static int _nextId = 0;

  final int id;
  final TextEditingController nameController;
  final TextEditingController weightController;
  final TextEditingController setsController;
  final TextEditingController repsController;
  final TextEditingController durationController;

  /// Weighted unit used whenever the weight field is shown ('kg' or 'lbs').
  String unit;

  /// If true, the user explicitly opted to enter external weight even for a
  /// bodyweight/timedHold exercise (e.g., Weighted Pull-ups or editing an older entry with weight > 0).
  bool forceWeighted;

  ExerciseFormRow._internal({
    required String name,
    required String weight,
    required String sets,
    required String reps,
    required String duration,
    required String unit,
    required this.forceWeighted,
  })  : id = _nextId++,
        nameController = TextEditingController(text: name),
        weightController = TextEditingController(text: weight),
        setsController = TextEditingController(text: sets),
        repsController = TextEditingController(text: reps),
        durationController = TextEditingController(text: duration),
        unit = ExerciseCatalog.sanitizeWeightedUnit(unit);

  /// Clean factory for creating an empty row.
  factory ExerciseFormRow.empty() => ExerciseFormRow._internal(
        name: '',
        weight: '',
        sets: '',
        reps: '',
        duration: '',
        unit: 'kg',
        forceWeighted: false,
      );

  /// Clean factory for pre-populating from an existing saved [ExerciseLog].
  factory ExerciseFormRow.fromLog(ExerciseLog log) {
    final hasWeight = log.weight > 0;
    final dur = ExerciseCatalog.resolveDuration(
      duration: log.duration,
      durationUnit: log.durationUnit,
      unit: log.unit,
      reps: log.reps,
      exerciseName: log.name,
    );
    final isDurationRow = dur.value != null;
    final mode = ExerciseCatalog.classify(log.name);

    return ExerciseFormRow._internal(
      name: log.name,
      weight: hasWeight ? ExerciseCatalog.formatWeight(log.weight) : '',
      sets: (log.sets != null && log.sets! > 0) ? log.sets.toString() : '',
      reps: (!isDurationRow && log.reps > 0) ? log.reps.toString() : '',
      duration: isDurationRow ? dur.value.toString() : '',
      unit: ExerciseCatalog.sanitizeWeightedUnit(log.unit),
      forceWeighted: hasWeight &&
          (mode == ExerciseInputMode.bodyweight || mode == ExerciseInputMode.timedHold),
    );
  }

  /// Auto-classified mode from the current exercise name.
  ExerciseInputMode get detectedMode => ExerciseCatalog.classify(nameController.text);

  /// Active display/save mode taking explicit user weight override into account.
  ExerciseInputMode get effectiveMode {
    final detected = detectedMode;
    if (detected == ExerciseInputMode.cardioDuration ||
        detected == ExerciseInputMode.weightedDuration) {
      return detected;
    }
    if (detected == ExerciseInputMode.timedHold && forceWeighted) {
      return ExerciseInputMode.weightedDuration;
    }
    if (detected == ExerciseInputMode.bodyweight && forceWeighted) {
      return ExerciseInputMode.weighted;
    }
    return detected;
  }

  /// Converts the row into an [ExerciseLog] if valid, or returns null if incomplete.
  ExerciseLog? toExerciseLog() {
    final name = nameController.text.trim();
    if (name.isEmpty) return null;

    final mode = effectiveMode;
    final weightText = weightController.text.trim();
    final setsText = setsController.text.trim();
    final repsText = repsController.text.trim();
    final durationText = durationController.text.trim();

    final parsedSets = int.tryParse(setsText);
    final sets = (parsedSets != null && parsedSets > 0) ? parsedSets : null;
    final parsedDuration = int.tryParse(durationText);
    final duration = (parsedDuration != null && parsedDuration > 0) ? parsedDuration : null;
    final reps = int.tryParse(repsText) ?? 0;

    if (mode == ExerciseInputMode.cardioDuration) {
      if (durationText.isEmpty && weightText.isEmpty) return null;
      return ExerciseLog(
        name: name,
        weight: double.tryParse(weightText.replaceAll(',', '.')) ?? 0,
        unit: 'min',
        sets: null,
        reps: 0,
        duration: duration,
        durationUnit: 'min',
      );
    }

    if (mode == ExerciseInputMode.weightedDuration) {
      if (weightText.isEmpty && setsText.isEmpty && durationText.isEmpty) return null;
      return ExerciseLog(
        name: name,
        weight: double.tryParse(weightText.replaceAll(',', '.')) ?? 0,
        unit: ExerciseCatalog.sanitizeWeightedUnit(unit),
        sets: sets,
        reps: 0,
        duration: duration,
        durationUnit: 'sec',
      );
    }

    if (mode == ExerciseInputMode.timedHold) {
      if (setsText.isEmpty && durationText.isEmpty) return null;
      return ExerciseLog(
        name: name,
        weight: 0,
        unit: 'BW',
        sets: sets,
        reps: 0,
        duration: duration,
        durationUnit: 'sec',
      );
    }

    if (mode == ExerciseInputMode.bodyweight) {
      if (setsText.isEmpty && repsText.isEmpty) return null;
      return ExerciseLog(
        name: name,
        weight: 0,
        unit: 'BW',
        sets: sets,
        reps: reps,
      );
    }

    // Standard weighted mode
    if (weightText.isEmpty && setsText.isEmpty && repsText.isEmpty) return null;
    return ExerciseLog(
      name: name,
      weight: double.tryParse(weightText.replaceAll(',', '.')) ?? 0,
      unit: ExerciseCatalog.sanitizeWeightedUnit(unit),
      sets: sets,
      reps: reps,
    );
  }

  void dispose() {
    nameController.dispose();
    weightController.dispose();
    setsController.dispose();
    repsController.dispose();
    durationController.dispose();
  }
}
