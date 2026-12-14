import 'package:flutter_test/flutter_test.dart';
import 'package:metabolic/models/exercise_form_row.dart';
import 'package:metabolic/utils/exercise_catalog.dart';

void main() {
  group('ExerciseCatalog.classify', () {
    test('classifies bodyweight, weightedDuration, timedHold, and cardioDuration correctly', () {
      expect(ExerciseCatalog.classify('Push-ups'), ExerciseInputMode.bodyweight);
      expect(ExerciseCatalog.classify('Standard or Incline Push-ups'), ExerciseInputMode.bodyweight);
      expect(ExerciseCatalog.classify('Pull-ups'), ExerciseInputMode.bodyweight);
      expect(ExerciseCatalog.classify("Heavy Farmer's Carries"), ExerciseInputMode.weightedDuration);
      expect(ExerciseCatalog.classify('Plank'), ExerciseInputMode.timedHold);
      expect(ExerciseCatalog.classify('Dead Hang'), ExerciseInputMode.timedHold);
      expect(ExerciseCatalog.classify('Incline Treadmill Walk'), ExerciseInputMode.cardioDuration);
      expect(ExerciseCatalog.classify('Assisted Pull-ups'), ExerciseInputMode.weighted);
      expect(ExerciseCatalog.classify('Low Row'), ExerciseInputMode.weighted);
    });
  });

  group('ExerciseFormRow', () {
    test('saves weighted exercise with separate sets and reps', () {
      final row = ExerciseFormRow.empty();
      row.nameController.text = 'Bench Press';
      row.weightController.text = '60';
      row.setsController.text = '3';
      row.repsController.text = '10';
      final log = row.toExerciseLog();
      expect(log, isNotNull);
      expect(log!.weight, 60);
      expect(log.unit, 'kg');
      expect(log.sets, 3);
      expect(log.reps, 10);
      row.dispose();
    });

    test('saves bodyweight exercise with sets and reps and unit BW', () {
      final row = ExerciseFormRow.empty();
      row.nameController.text = 'Push-ups';
      row.setsController.text = '3';
      row.repsController.text = '15';
      final log = row.toExerciseLog();
      expect(log, isNotNull);
      expect(log!.weight, 0);
      expect(log.unit, 'BW');
      expect(log.sets, 3);
      expect(log.reps, 15);
      row.dispose();
    });

    test("saves Heavy Farmer's Carries with weight, sets, and duration in seconds", () {
      final row = ExerciseFormRow.empty();
      row.nameController.text = "Heavy Farmer's Carries";
      row.weightController.text = '24';
      row.setsController.text = '3';
      row.durationController.text = '45';
      final log = row.toExerciseLog();
      expect(log, isNotNull);
      expect(log!.weight, 24);
      expect(log.unit, 'kg');
      expect(log.sets, 3);
      expect(log.duration, 45);
      expect(log.durationUnit, 'sec');
      row.dispose();
    });

    test('saves Incline Treadmill Walk with incline % and duration in minutes', () {
      final row = ExerciseFormRow.empty();
      row.nameController.text = 'Incline Treadmill Walk';
      row.weightController.text = '5';
      row.durationController.text = '20';
      final log = row.toExerciseLog();
      expect(log, isNotNull);
      expect(log!.weight, 5);
      expect(log.unit, 'min');
      expect(log.duration, 20);
      expect(log.durationUnit, 'min');
      row.dispose();
    });
  });

  group('ExerciseCatalog formatters', () {
    test('formats compact summaries & report lines accurately for all modes', () {
      expect(
        ExerciseCatalog.formatCompactSummary(weight: 60, unit: 'kg', sets: 3, reps: 10, exerciseName: 'Bench Press'),
        '60 kg · 3×10',
      );
      expect(
        ExerciseCatalog.formatCompactSummary(weight: 0, unit: 'BW', sets: 3, reps: 15, exerciseName: 'Push-ups'),
        'BW · 3×15',
      );
      expect(
        ExerciseCatalog.formatCompactSummary(weight: 24, unit: 'kg', sets: 3, reps: 0, duration: 45, durationUnit: 'sec', exerciseName: "Heavy Farmer's Carries"),
        '24 kg · 3×45s',
      );
      expect(
        ExerciseCatalog.formatCompactSummary(weight: 5, unit: 'min', reps: 0, duration: 20, durationUnit: 'min', exerciseName: 'Incline Treadmill Walk'),
        '5% · 20 min',
      );
      expect(
        ExerciseCatalog.formatReportLine(name: "Heavy Farmer's Carries", weight: 24, unit: 'kg', sets: 3, reps: 0, duration: 45, durationUnit: 'sec'),
        "Heavy Farmer's Carries — 24 kg, 3 sets × 45 sec",
      );
    });
  });
}
