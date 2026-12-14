class WorkoutEntry {
  final int? id;
  final String? syncId;
  final DateTime date;
  final int energy;
  final int enjoyment;
  final int backComfort;
  final int difficulty;
  final String improvement;
  final String type; // 'Gym', 'Walk', 'Badminton', 'Swimming', 'Rest'
  final double? distance; // in km (or meters for swimming)
  final int? duration; // in minutes (active workout time)
  final int? activeKcal;
  final int? totalKcal;
  final double? elevationGain;
  final String? avgPace;
  final int? avgHeartRate;
  final String? effort; // 'Easy', 'Moderate', 'Hard'
  final int? laps;
  final double? poolLength;
  final int? elapsedTime; // in minutes
  final bool isDeleted;
  final int? updatedAt;

  const WorkoutEntry({
    this.id,
    this.syncId,
    required this.date,
    required this.energy,
    required this.enjoyment,
    required this.backComfort,
    required this.difficulty,
    required this.improvement,
    this.type = 'Gym',
    this.distance,
    this.duration,
    this.activeKcal,
    this.totalKcal,
    this.elevationGain,
    this.avgPace,
    this.avgHeartRate,
    this.effort,
    this.laps,
    this.poolLength,
    this.elapsedTime,
    this.isDeleted = false,
    this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'syncId': syncId,
      'date': date.toIso8601String(),
      'energy': energy,
      'enjoyment': enjoyment,
      'backComfort': backComfort,
      'difficulty': difficulty,
      'improvement': improvement,
      'type': type,
      'distance': distance,
      'duration': duration,
      'activeKcal': activeKcal,
      'totalKcal': totalKcal,
      'elevationGain': elevationGain,
      'avgPace': avgPace,
      'avgHeartRate': avgHeartRate,
      'effort': effort,
      'laps': laps,
      'poolLength': poolLength,
      'elapsedTime': elapsedTime,
      'isDeleted': isDeleted ? 1 : 0,
      'updatedAt': updatedAt ?? DateTime.now().millisecondsSinceEpoch,
    };
  }

  factory WorkoutEntry.fromMap(Map<String, dynamic> map) {
    return WorkoutEntry(
      id: map['id'] as int?,
      syncId: map['syncId'] as String?,
      date: DateTime.parse(map['date'] as String),
      energy: map['energy'] as int,
      enjoyment: map['enjoyment'] as int,
      backComfort: map['backComfort'] as int,
      difficulty: map['difficulty'] as int,
      improvement: map['improvement'] as String,
      type: map['type'] as String? ?? 'Gym',
      distance: (map['distance'] as num?)?.toDouble(),
      duration: map['duration'] as int?,
      activeKcal: map['activeKcal'] as int?,
      totalKcal: map['totalKcal'] as int?,
      elevationGain: (map['elevationGain'] as num?)?.toDouble(),
      avgPace: map['avgPace'] as String?,
      avgHeartRate: map['avgHeartRate'] as int?,
      effort: map['effort'] as String?,
      laps: map['laps'] as int?,
      poolLength: (map['poolLength'] as num?)?.toDouble(),
      elapsedTime: map['elapsedTime'] as int?,
      isDeleted: (map['isDeleted'] as int? ?? 0) == 1,
      updatedAt: map['updatedAt'] as int?,
    );
  }

  WorkoutEntry copyWith({
    int? id,
    String? syncId,
    DateTime? date,
    int? energy,
    int? enjoyment,
    int? backComfort,
    int? difficulty,
    String? improvement,
    String? type,
    double? distance,
    int? duration,
    int? activeKcal,
    int? totalKcal,
    double? elevationGain,
    String? avgPace,
    int? avgHeartRate,
    String? effort,
    int? laps,
    double? poolLength,
    int? elapsedTime,
    bool? isDeleted,
    int? updatedAt,
  }) {
    return WorkoutEntry(
      id: id ?? this.id,
      syncId: syncId ?? this.syncId,
      date: date ?? this.date,
      energy: energy ?? this.energy,
      enjoyment: enjoyment ?? this.enjoyment,
      backComfort: backComfort ?? this.backComfort,
      difficulty: difficulty ?? this.difficulty,
      improvement: improvement ?? this.improvement,
      type: type ?? this.type,
      distance: distance ?? this.distance,
      duration: duration ?? this.duration,
      activeKcal: activeKcal ?? this.activeKcal,
      totalKcal: totalKcal ?? this.totalKcal,
      elevationGain: elevationGain ?? this.elevationGain,
      avgPace: avgPace ?? this.avgPace,
      avgHeartRate: avgHeartRate ?? this.avgHeartRate,
      effort: effort ?? this.effort,
      laps: laps ?? this.laps,
      poolLength: poolLength ?? this.poolLength,
      elapsedTime: elapsedTime ?? this.elapsedTime,
      isDeleted: isDeleted ?? this.isDeleted,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class ExerciseLog {
  final int? id;
  final int? entryId;
  final String name;
  final double weight;
  final String unit;
  final int? sets;
  final int reps;
  final int? duration; // seconds (carries/holds) or minutes (treadmill)
  final String? durationUnit; // 'sec' or 'min'

  const ExerciseLog({
    this.id,
    this.entryId,
    required this.name,
    required this.weight,
    required this.unit,
    this.sets,
    required this.reps,
    this.duration,
    this.durationUnit,
  });

  /// Effective duration value supporting both the new [duration] column and
  /// legacy entries that stored minutes/seconds in [reps] with unit 'min'/'sec'.
  int? get effectiveDuration {
    if (duration != null && duration! > 0) return duration;
    if ((unit == 'min' || unit == 'sec') && reps > 0) return reps;
    return null;
  }

  /// Effective duration unit ('sec' or 'min') when a duration is present.
  String? get effectiveDurationUnit {
    if (durationUnit != null && durationUnit!.isNotEmpty) return durationUnit;
    if (unit == 'min' || unit == 'sec') return unit;
    return null;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'entryId': entryId,
      'name': name,
      'weight': weight,
      'unit': unit,
      'sets': sets,
      'reps': reps,
      'duration': duration,
      'durationUnit': durationUnit,
    };
  }

  factory ExerciseLog.fromMap(Map<String, dynamic> map) {
    return ExerciseLog(
      id: map['id'] as int?,
      entryId: map['entryId'] as int?,
      name: map['name'] as String,
      weight: (map['weight'] as num).toDouble(),
      unit: map['unit'] as String,
      sets: map['sets'] as int?,
      reps: (map['reps'] as int? ?? 0),
      duration: map['duration'] as int?,
      durationUnit: map['durationUnit'] as String?,
    );
  }
}
