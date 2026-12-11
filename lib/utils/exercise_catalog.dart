/// Input mode for an exercise row in the workout logger.
enum ExerciseInputMode {
  /// Standard weighted exercise (Weight + kg/lbs + Reps).
  weighted,

  /// Pure bodyweight exercise by default (BW badge + Reps, optional tap to add weight).
  bodyweight,

  /// Isometric bodyweight hold (BW badge + Seconds).
  timedHold,

  /// Cardio exercise logged inside a gym workout (Minutes only, e.g. Incline Treadmill Walk).
  cardioDuration,
}

/// Single source of truth for the default exercise library, smart mode classification,
/// and consistent exercise summary formatting across History, Detail, Trends, and Reports.
class ExerciseCatalog {
  static const List<String> defaultExercises = [
    'Standard or Incline Push-ups',
    'Assisted Pull-ups',
    'Lat Pulldown Machine',
    'Chest Press Machine',
    'Glute Bridges',
    'Cable Face Pulls',
    'Bird-Dog',
    'Dead Hang',
    'Incline Dumbbell Press',
    'Seated Cable Row',
    'Goblet Squat',
    'Dumbbell Lateral Raises',
    'Bicep Curls',
    'Tricep Pushdowns',
    'Dumbbell Reverse Lunges',
    "Heavy Farmer's Carries",
    'Pallof Press',
    'Pull-ups',
    'Push-ups',
    'Squats',
    'Dips',
    'Deadlift',
    'Bench Press',
    'Overhead Press',
    'Barbell Row',
    'Lunge',
    'Plank',
    'Half-Kneeling Single-Arm Dumbbell Press',
    'Incline Treadmill Walk',
    'Chest Press',
    'Vertical Traction',
    'Seated Leg Curl',
    'Leg Press',
    'Low Row',
  ];

  /// Modifiers that indicate an exercise uses external resistance or machine assistance
  /// and therefore should NOT auto-switch to pure bodyweight mode.
  static const List<String> _weightedEquipmentGuards = [
    'assisted',
    'weighted',
    'dumbbell',
    'barbell',
    'kettlebell',
    'cable',
    'machine',
    'smith',
    'goblet',
    'plate',
    'sled',
    'pulldown',
    'press',
    'curl',
    'row',
  ];

  static const List<String> _cardioDurationStems = [
    'treadmill',
    'incline walk',
    'stairmaster',
    'elliptical',
    'stationary bike',
    'cycling',
    'rowing machine',
    'jogging',
    'running',
  ];

  static const List<String> _timedHoldStems = [
    'plank',
    'dead hang',
    'wall sit',
    'hollow hold',
    'l-sit',
    'l sit',
  ];

  static const List<String> _bodyweightStems = [
    'push-up',
    'push up',
    'pushup',
    'pull-up',
    'pull up',
    'pullup',
    'chin-up',
    'chin up',
    'chinup',
    'dip',
    'glute bridge',
    'bird-dog',
    'bird dog',
    'crunch',
    'sit-up',
    'sit up',
    'situp',
    'leg raise',
    'knee raise',
    'burpee',
    'mountain climber',
    'muscle-up',
    'muscle up',
    'muscleup',
    'pistol squat',
    'bodyweight squat',
    'air squat',
    'box jump',
    'handstand',
    'superman',
    'flutter kick',
    'ab wheel',
  ];

  static String _normalize(String raw) {
    return raw.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }

  /// Classifies an exercise name into its default input mode.
  static ExerciseInputMode classify(String name) {
    final normalized = _normalize(name);
    if (normalized.isEmpty) return ExerciseInputMode.weighted;

    // 1. Cardio-in-gym duration exercises (e.g. Incline Treadmill Walk)
    for (final stem in _cardioDurationStems) {
      if (normalized.contains(stem)) return ExerciseInputMode.cardioDuration;
    }

    // 2. Isometric bodyweight holds (e.g. Plank, Dead Hang) — unless explicitly weighted
    if (!normalized.contains('weighted')) {
      for (final stem in _timedHoldStems) {
        if (normalized.contains(stem)) return ExerciseInputMode.timedHold;
      }
    }

    // 3. Equipment/assistance guards prevent false positives (e.g. "Assisted Pull-ups", "Dumbbell Reverse Lunges")
    for (final guard in _weightedEquipmentGuards) {
      if (normalized.contains(guard)) return ExerciseInputMode.weighted;
    }

    // 4. Bodyweight rep-based exercises (e.g. Push-ups, Pull-ups, Dips, Glute Bridges, Bird-Dog)
    for (final stem in _bodyweightStems) {
      if (normalized.contains(stem)) return ExerciseInputMode.bodyweight;
    }

    return ExerciseInputMode.weighted;
  }

  /// Sanitizes a unit string for the weighted kg/lbs dropdown so legacy/special units
  /// ('BW', 'min', 'sec') never crash DropdownButton.
  static String sanitizeWeightedUnit(String unit) {
    return unit == 'lbs' ? 'lbs' : 'kg';
  }

  /// Formats a numeric weight cleanly (integer if whole, otherwise 1 decimal).
  static String formatWeight(double v) {
    return v == v.truncateToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
  }

  /// Compact badge/pill summary used in Trends ("Last Time I Lifted") and similar compact displays.
  static String formatCompactSummary({
    required double weight,
    required String unit,
    required int reps,
    String? exerciseName,
  }) {
    if (unit == 'min' || (exerciseName != null && classify(exerciseName) == ExerciseInputMode.cardioDuration)) {
      if (weight > 0 && reps > 0) return '${formatWeight(weight)}% · $reps min';
      if (reps > 0) return '$reps min';
      if (weight > 0) return 'Incl ${formatWeight(weight)}%';
      return 'Cardio';
    }
    if (unit == 'sec' || (weight == 0 && exerciseName != null && classify(exerciseName) == ExerciseInputMode.timedHold)) {
      return reps > 0 ? 'BW · $reps sec' : 'BW';
    }
    if (weight <= 0) {
      return reps > 0 ? 'BW × $reps' : 'BW';
    }
    final wStr = formatWeight(weight);
    final displayUnit = sanitizeWeightedUnit(unit);
    return reps > 0 ? '$wStr $displayUnit × $reps' : '$wStr $displayUnit';
  }

  /// Human-readable exercise line for weekly text reports.
  static String formatReportLine({
    required String name,
    required double weight,
    required String unit,
    required int reps,
  }) {
    if (unit == 'min' || classify(name) == ExerciseInputMode.cardioDuration) {
      if (weight > 0 && reps > 0) return '$name — Incline ${formatWeight(weight)}%, $reps min';
      if (reps > 0) return '$name — $reps min';
      if (weight > 0) return '$name — Incline ${formatWeight(weight)}%';
      return name;
    }
    if (unit == 'sec' || (weight == 0 && classify(name) == ExerciseInputMode.timedHold)) {
      return reps > 0 ? '$name — BW, $reps sec' : '$name — BW';
    }
    final weightStr = weight <= 0 ? 'BW' : '${formatWeight(weight)} ${sanitizeWeightedUnit(unit)}';
    return '$name — $weightStr, $reps reps';
  }
}
