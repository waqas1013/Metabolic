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
  final TextEditingController repsController;

  /// Weighted unit used whenever the weight field is shown ('kg' or 'lbs').
  String unit;

  /// If true, the user explicitly opted to enter external weight even for a
  /// bodyweight/timed exercise (e.g., Weighted Pull-ups or editing an older entry with weight > 0).
  bool forceWeighted;

  ExerciseFormRow._internal({
    required String name,
    required String weight,
    required String reps,
    required String unit,
    required this.forceWeighted,
  })  : id = _nextId++,
        nameController = TextEditingController(text: name),
        weightController = TextEditingController(text: weight),
        repsController = TextEditingController(text: reps),
        unit = ExerciseCatalog.sanitizeWeightedUnit(unit);

  /// Clean factory for creating an empty row.
  factory ExerciseFormRow.empty() => ExerciseFormRow._internal(
        name: '',
        weight: '',
        reps: '',
        unit: 'kg',
        forceWeighted: false,
      );

  /// Clean factory for pre-populating from an existing saved [ExerciseLog].
  factory ExerciseFormRow.fromLog(ExerciseLog log) {
    final hasWeight = log.weight > 0;
    return ExerciseFormRow._internal(
      name: log.name,
      weight: hasWeight
          ? (log.weight % 1 == 0 ? log.weight.toInt().toString() : log.weight.toString())
          : '',
      reps: log.reps > 0 ? log.reps.toString() : '',
      unit: ExerciseCatalog.sanitizeWeightedUnit(log.unit),
      forceWeighted: hasWeight,
    );
  }

  /// Auto-classified mode from the current exercise name.
  ExerciseInputMode get detectedMode => ExerciseCatalog.classify(nameController.text);

  /// Active display/save mode taking explicit user weight override into account.
  ExerciseInputMode get effectiveMode {
    final detected = detectedMode;
    if (detected == ExerciseInputMode.cardioDuration) {
      return ExerciseInputMode.cardioDuration;
    }
    if ((detected == ExerciseInputMode.bodyweight || detected == ExerciseInputMode.timedHold) &&
        forceWeighted) {
      return ExerciseInputMode.weighted;
    }
    return detected;
  }

  /// Converts the row into an [ExerciseLog] if valid, or returns null if incomplete.
  ExerciseLog? toExerciseLog() {
    final name = nameController.text.trim();
    if (name.isEmpty) return null;

    final mode = effectiveMode;
    final repsText = repsController.text.trim();
    final weightText = weightController.text.trim();

    if (mode == ExerciseInputMode.cardioDuration) {
      if (repsText.isEmpty && weightText.isEmpty) return null;
      return ExerciseLog(
        name: name,
        weight: double.tryParse(weightText.replaceAll(',', '.')) ?? 0,
        unit: 'min',
        reps: int.tryParse(repsText) ?? 0,
      );
    }

    if (mode == ExerciseInputMode.timedHold) {
      if (repsText.isEmpty) return null;
      return ExerciseLog(
        name: name,
        weight: 0,
        unit: 'sec',
        reps: int.tryParse(repsText) ?? 0,
      );
    }

    if (mode == ExerciseInputMode.bodyweight) {
      if (repsText.isEmpty) return null;
      return ExerciseLog(
        name: name,
        weight: 0,
        unit: 'BW',
        reps: int.tryParse(repsText) ?? 0,
      );
    }

    // Weighted mode
    if (weightText.isEmpty && repsText.isEmpty) return null;
    return ExerciseLog(
      name: name,
      weight: double.tryParse(weightText.replaceAll(',', '.')) ?? 0,
      unit: ExerciseCatalog.sanitizeWeightedUnit(unit),
      reps: int.tryParse(repsText) ?? 0,
    );
  }

  void dispose() {
    nameController.dispose();
    weightController.dispose();
    repsController.dispose();
  }
}
