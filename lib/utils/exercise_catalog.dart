/// Input mode for an exercise row in the workout logger.
enum ExerciseInputMode {
  /// Standard weighted strength exercise (Weight + kg/lbs + Sets + Reps).
  weighted,

  /// Weighted carry or timed weighted hold (Weight + kg/lbs + Sets + Duration in sec),
  /// e.g. Heavy Farmer's Carries.
  weightedDuration,

  /// Pure bodyweight rep-based exercise by default (BW + Sets + Reps, optional tap to add weight),
  /// e.g. Push-ups, Pull-ups, Dips.
  bodyweight,

  /// Isometric bodyweight hold (BW + Sets + Duration in sec, optional tap to add weight),
  /// e.g. Plank, Dead Hang.
  timedHold,

  /// Cardio exercise logged inside a gym workout (Incline % + Duration in min),
  /// e.g. Incline Treadmill Walk.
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

  static const List<String> _weightedDurationStems = [
    'farmer',
    'carry',
    'carries',
    'sled push',
    'sled pull',
    'weighted plank',
    'weighted hang',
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

    // 2. Weighted carry / timed weighted exercises (e.g. Heavy Farmer's Carries)
    for (final stem in _weightedDurationStems) {
      if (normalized.contains(stem)) return ExerciseInputMode.weightedDuration;
    }

    // 3. Isometric bodyweight holds (e.g. Plank, Dead Hang) — unless explicitly weighted
    if (!normalized.contains('weighted')) {
      for (final stem in _timedHoldStems) {
        if (normalized.contains(stem)) return ExerciseInputMode.timedHold;
      }
    }

    // 4. Equipment/assistance guards prevent false positives (e.g. "Assisted Pull-ups", "Dumbbell Reverse Lunges")
    for (final guard in _weightedEquipmentGuards) {
      if (normalized.contains(guard)) return ExerciseInputMode.weighted;
    }

    // 5. Bodyweight rep-based exercises (e.g. Push-ups, Pull-ups, Dips, Glute Bridges, Bird-Dog)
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

  /// Resolves effective duration & duration unit for both new rows and legacy rows.
  static ({int? value, String? unit}) resolveDuration({
    int? duration,
    String? durationUnit,
    required String unit,
    required int reps,
    String? exerciseName,
  }) {
    if (duration != null && duration > 0) {
      final resolvedUnit = (durationUnit != null && durationUnit.isNotEmpty)
          ? durationUnit
          : (unit == 'min' ? 'min' : 'sec');
      return (value: duration, unit: resolvedUnit);
    }
    if ((unit == 'min' || unit == 'sec') && reps > 0) {
      return (value: reps, unit: unit);
    }
    if (exerciseName != null && reps > 0) {
      final mode = classify(exerciseName);
      if (mode == ExerciseInputMode.cardioDuration) return (value: reps, unit: 'min');
      if (mode == ExerciseInputMode.timedHold) return (value: reps, unit: 'sec');
    }
    return (value: null, unit: null);
  }

  /// Compact badge/pill summary used in Trends ("Last Time I Lifted") and similar compact displays.
  static String formatCompactSummary({
    required double weight,
    required String unit,
    int? sets,
    required int reps,
    int? duration,
    String? durationUnit,
    String? exerciseName,
  }) {
    final mode = exerciseName != null ? classify(exerciseName) : null;
    final dur = resolveDuration(
      duration: duration,
      durationUnit: durationUnit,
      unit: unit,
      reps: reps,
      exerciseName: exerciseName,
    );

    // Cardio duration (Incline Treadmill Walk)
    if (unit == 'min' || dur.unit == 'min' || mode == ExerciseInputMode.cardioDuration) {
      final mins = dur.value;
      if (weight > 0 && mins != null) return '${formatWeight(weight)}% · $mins min';
      if (mins != null) return '$mins min';
      if (weight > 0) return 'Incl ${formatWeight(weight)}%';
      return 'Cardio';
    }

    // Duration-based strength / holds (Farmer's Carries, Plank, Dead Hang)
    if (dur.value != null && dur.unit == 'sec') {
      final secText = sets != null && sets > 0 ? '$sets×${dur.value}s' : '${dur.value}s';
      if (weight > 0) {
        return '${formatWeight(weight)} ${sanitizeWeightedUnit(unit)} · $secText';
      }
      return 'BW · $secText';
    }

    // Standard rep-based (weighted or bodyweight)
    final volumeText = sets != null && sets > 0
        ? (reps > 0 ? '$sets×$reps' : '$sets sets')
        : (reps > 0 ? '× $reps' : '');

    if (weight <= 0) {
      if (volumeText.isEmpty) return 'BW';
      return sets != null && sets > 0 ? 'BW · $volumeText' : 'BW $volumeText';
    }

    final wStr = '${formatWeight(weight)} ${sanitizeWeightedUnit(unit)}';
    if (volumeText.isEmpty) return wStr;
    return sets != null && sets > 0 ? '$wStr · $volumeText' : '$wStr $volumeText';
  }

  /// Human-readable exercise line for weekly text reports.
  static String formatReportLine({
    required String name,
    required double weight,
    required String unit,
    int? sets,
    required int reps,
    int? duration,
    String? durationUnit,
  }) {
    final mode = classify(name);
    final dur = resolveDuration(
      duration: duration,
      durationUnit: durationUnit,
      unit: unit,
      reps: reps,
      exerciseName: name,
    );

    // Cardio duration (Incline Treadmill Walk)
    if (unit == 'min' || dur.unit == 'min' || mode == ExerciseInputMode.cardioDuration) {
      final mins = dur.value;
      if (weight > 0 && mins != null) return '$name — Incline ${formatWeight(weight)}%, $mins min';
      if (mins != null) return '$name — $mins min';
      if (weight > 0) return '$name — Incline ${formatWeight(weight)}%';
      return name;
    }

    final loadStr = weight <= 0 ? 'BW' : '${formatWeight(weight)} ${sanitizeWeightedUnit(unit)}';

    // Timed carries / isometric holds
    if (dur.value != null && dur.unit == 'sec') {
      if (sets != null && sets > 0) {
        return '$name — $loadStr, $sets sets × ${dur.value} sec';
      }
      return '$name — $loadStr, ${dur.value} sec';
    }

    // Standard sets & reps
    if (sets != null && sets > 0 && reps > 0) {
      return '$name — $loadStr, $sets sets × $reps reps';
    }
    if (sets != null && sets > 0) {
      return '$name — $loadStr, $sets set${sets > 1 ? 's' : ''}';
    }
    return '$name — $loadStr, $reps reps';
  }
}
