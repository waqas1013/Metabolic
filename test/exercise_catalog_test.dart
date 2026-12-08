import 'package:flutter_test/flutter_test.dart';
import 'package:metabolic/models/exercise_form_row.dart';
import 'package:metabolic/models/workout_entry.dart';
import 'package:metabolic/utils/exercise_catalog.dart';

void main() {
  group('ExerciseCatalog.classify', () {
    test('classifies bodyweight exercises correctly', () {
      expect(ExerciseCatalog.classify('Push-ups'), ExerciseInputMode.bodyweight);
      expect(ExerciseCatalog.classify('Standard or Incline Push-ups'), ExerciseInputMode.bodyweight);
      expect(ExerciseCatalog.classify('pushups'), ExerciseInputMode.bodyweight);
      expect(ExerciseCatalog.classify('Pull-ups'), ExerciseInputMode.bodyweight);
      expect(ExerciseCatalog.classify('Dips'), ExerciseInputMode.bodyweight);
      expect(ExerciseCatalog.classify('Glute Bridges'), ExerciseInputMode.bodyweight);
      expect(ExerciseCatalog.classify('Bird-Dog'), ExerciseInputMode.bodyweight);
    });

    test('does NOT misclassify assisted or machine/weighted exercises as bodyweight', () {
      expect(ExerciseCatalog.classify('Assisted Pull-ups'), ExerciseInputMode.weighted);
      expect(ExerciseCatalog.classify('Weighted Pull-ups'), ExerciseInputMode.weighted);
      expect(ExerciseCatalog.classify('Bench Press'), ExerciseInputMode.weighted);
      expect(ExerciseCatalog.classify('Lat Pulldown Machine'), ExerciseInputMode.weighted);
      expect(ExerciseCatalog.classify('Chest Press Machine'), ExerciseInputMode.weighted);
      expect(ExerciseCatalog.classify('Dumbbell Reverse Lunges'), ExerciseInputMode.weighted);
      expect(ExerciseCatalog.classify('Squats'), ExerciseInputMode.weighted);
    });

    test('classifies timed holds and Incline Treadmill Walk correctly', () {
      expect(ExerciseCatalog.classify('Plank'), ExerciseInputMode.timedHold);
      expect(ExerciseCatalog.classify('Dead Hang'), ExerciseInputMode.timedHold);
      expect(ExerciseCatalog.classify('Incline Treadmill Walk'), ExerciseInputMode.cardioDuration);
      expect(ExerciseCatalog.defaultExercises, contains('Incline Treadmill Walk'));
    });
  });

  group('ExerciseFormRow', () {
    test('saves bodyweight exercise with weight 0 and unit BW', () {
      final row = ExerciseFormRow.empty();
      row.nameController.text = 'Push-ups';
      row.repsController.text = '25';
      final log = row.toExerciseLog();
      expect(log, isNotNull);
      expect(log!.weight, 0);
      expect(log.unit, 'BW');
      expect(log.reps, 25);
      row.dispose();
    });

    test('preserves weighted mode when editing weighted Pull-ups', () {
      final existing = const ExerciseLog(name: 'Pull-ups', weight: 10, unit: 'kg', reps: 8);
      final row = ExerciseFormRow.fromLog(existing);
      expect(row.effectiveMode, ExerciseInputMode.weighted);
      final saved = row.toExerciseLog();
      expect(saved!.weight, 10);
      expect(saved.unit, 'kg');
      expect(saved.reps, 8);
      row.dispose();
    });

    test('saves Incline Treadmill Walk with incline and minutes', () {
      final row = ExerciseFormRow.empty();
      row.nameController.text = 'Incline Treadmill Walk';
      row.weightController.text = '5';
      row.repsController.text = '20';
      final log = row.toExerciseLog();
      expect(log, isNotNull);
      expect(log!.weight, 5);
      expect(log.unit, 'min');
      expect(log.reps, 20);
      row.dispose();
    });
  });

  group('ExerciseCatalog formatters', () {
    test('formats Trends compact summary without 0 kg bug', () {
      expect(
        ExerciseCatalog.formatCompactSummary(weight: 0, unit: 'kg', reps: 20, exerciseName: 'Push-ups'),
        'BW × 20',
      );
      expect(
        ExerciseCatalog.formatCompactSummary(weight: 0, unit: 'BW', reps: 15, exerciseName: 'Pull-ups'),
        'BW × 15',
      );
      expect(
        ExerciseCatalog.formatCompactSummary(weight: 5, unit: 'min', reps: 25, exerciseName: 'Incline Treadmill Walk'),
        '5% · 25 min',
      );
      expect(
        ExerciseCatalog.formatCompactSummary(weight: 0, unit: 'sec', reps: 60, exerciseName: 'Plank'),
        'BW · 60 sec',
      );
      expect(
        ExerciseCatalog.formatCompactSummary(weight: 60, unit: 'kg', reps: 10, exerciseName: 'Bench Press'),
        '60 kg × 10',
      );
    });
  });
}
