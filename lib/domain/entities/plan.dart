import 'enums.dart';

class PlannedExercise {
  final String exerciseId;
  final int sets;
  final int repMin;
  final int repMax; // for timed exercises these are seconds
  final int restSec;
  const PlannedExercise({required this.exerciseId, required this.sets, required this.repMin, required this.repMax, required this.restSec});

  PlannedExercise copyWith({String? exerciseId}) =>
      PlannedExercise(exerciseId: exerciseId ?? this.exerciseId, sets: sets, repMin: repMin, repMax: repMax, restSec: restSec);

  Map<String, dynamic> toJson() => {'id': exerciseId, 'sets': sets, 'min': repMin, 'max': repMax, 'rest': restSec};
  factory PlannedExercise.fromJson(Map<String, dynamic> j) => PlannedExercise(
    exerciseId: j['id'] as String,
    sets: j['sets'] as int,
    repMin: j['min'] as int,
    repMax: j['max'] as int,
    restSec: j['rest'] as int,
  );
}

class PlannedSession {
  final SessionType type;
  final List<PlannedExercise> exercises;
  final int estMinutes;

  /// Optional add-on after the last exercise (cardio for fat loss, circuit for fitness).
  final Finisher? finisher;

  /// Longer warm-up for 50+ (12 min) than the default (8 min).
  final int warmupMin;

  /// Body areas trained lighter this day because of a sport (for the explanation in the UI).
  final Set<BodyArea> eased;

  /// Muscles the user picked for a session they designed themselves (type == custom).
  final Set<Muscle> muscles;

  bool get isCustom => type == SessionType.custom;

  /// Name shown everywhere: the coach's session name, or the muscles the user picked.
  String get title => isCustom ? Muscle.values.where(muscles.contains).map((m) => m.label).join(' · ') : type.label;

  const PlannedSession({
    required this.type,
    required this.exercises,
    required this.estMinutes,
    this.finisher,
    this.warmupMin = 8,
    this.eased = const {},
    this.muscles = const {},
  });

  PlannedSession copyWith({List<PlannedExercise>? exercises, int? estMinutes}) => PlannedSession(
    type: type,
    exercises: exercises ?? this.exercises,
    estMinutes: estMinutes ?? this.estMinutes,
    finisher: finisher,
    warmupMin: warmupMin,
    eased: eased,
    muscles: muscles,
  );

  Map<String, dynamic> toJson() => {
    'type': type.name,
    'est': estMinutes,
    'ex': exercises.map((e) => e.toJson()).toList(),
    'fin': finisher?.name,
    'wu': warmupMin,
    'eased': eased.map((a) => a.name).toList(),
    if (muscles.isNotEmpty) 'mus': muscles.map((m) => m.name).toList(),
  };
  factory PlannedSession.fromJson(Map<String, dynamic> j) => PlannedSession(
    type: enumByName(SessionType.values, j['type'], SessionType.fullBodyA),
    estMinutes: j['est'] as int? ?? 45,
    exercises: [for (final e in j['ex'] as List) PlannedExercise.fromJson(Map<String, dynamic>.from(e as Map))],
    finisher: j['fin'] == null ? null : enumByName(Finisher.values, j['fin'], Finisher.cardio),
    warmupMin: j['wu'] as int? ?? 8,
    eased: enumSet(BodyArea.values, j['eased']),
    muscles: enumSet(Muscle.values, j['mus']),
  );
}

class WeeklyPlan {
  /// weekday (1..7) -> session. Missing day = rest.
  final Map<int, PlannedSession> days;
  final DateTime createdAt;
  final DateTime lastDeloadOrStart;
  final DateTime? deloadUntil;
  final List<String> notes;

  const WeeklyPlan({required this.days, required this.createdAt, required this.lastDeloadOrStart, this.deloadUntil, this.notes = const []});

  bool get deloadActive => deloadUntil != null && DateTime.now().isBefore(deloadUntil!);
  int get trainingDays => days.length;

  WeeklyPlan copyWith({
    Map<int, PlannedSession>? days,
    DateTime? deloadUntil,
    DateTime? lastDeloadOrStart,
    List<String>? notes,
    bool clearDeload = false,
  }) => WeeklyPlan(
    days: days ?? this.days,
    createdAt: createdAt,
    lastDeloadOrStart: lastDeloadOrStart ?? this.lastDeloadOrStart,
    deloadUntil: clearDeload ? null : (deloadUntil ?? this.deloadUntil),
    notes: notes ?? this.notes,
  );

  Map<String, dynamic> toJson() => {
    'days': {for (final e in days.entries) '${e.key}': e.value.toJson()},
    'createdAt': createdAt.toIso8601String(),
    'lastDeload': lastDeloadOrStart.toIso8601String(),
    'deloadUntil': deloadUntil?.toIso8601String(),
    'notes': notes,
  };

  factory WeeklyPlan.fromJson(Map<String, dynamic> j) {
    final created = DateTime.parse(j['createdAt'] as String);
    return WeeklyPlan(
      days: {
        for (final e in Map<String, dynamic>.from(j['days'] as Map).entries)
          int.parse(e.key): PlannedSession.fromJson(Map<String, dynamic>.from(e.value as Map)),
      },
      createdAt: created,
      lastDeloadOrStart: DateTime.tryParse(j['lastDeload'] as String? ?? '') ?? created,
      deloadUntil: DateTime.tryParse(j['deloadUntil'] as String? ?? ''),
      notes: [for (final n in (j['notes'] as List? ?? const [])) n as String],
    );
  }
}

/// Per-exercise progression memory used by the coach.
class ExerciseState {
  final String exerciseId;
  final double? weightKg;
  final bool calibrated;
  final int repBonus; // for bodyweight progression
  final int failStreak;
  final int stallCount;
  final int lastTotalReps;
  final double bestE1rm;
  final int bestReps;

  const ExerciseState({
    required this.exerciseId,
    this.weightKg,
    this.calibrated = false,
    this.repBonus = 0,
    this.failStreak = 0,
    this.stallCount = 0,
    this.lastTotalReps = 0,
    this.bestE1rm = 0,
    this.bestReps = 0,
  });

  ExerciseState copyWith({
    double? weightKg,
    bool? calibrated,
    int? repBonus,
    int? failStreak,
    int? stallCount,
    int? lastTotalReps,
    double? bestE1rm,
    int? bestReps,
  }) => ExerciseState(
    exerciseId: exerciseId,
    weightKg: weightKg ?? this.weightKg,
    calibrated: calibrated ?? this.calibrated,
    repBonus: repBonus ?? this.repBonus,
    failStreak: failStreak ?? this.failStreak,
    stallCount: stallCount ?? this.stallCount,
    lastTotalReps: lastTotalReps ?? this.lastTotalReps,
    bestE1rm: bestE1rm ?? this.bestE1rm,
    bestReps: bestReps ?? this.bestReps,
  );

  Map<String, dynamic> toJson() => {
    'id': exerciseId,
    'w': weightKg,
    'cal': calibrated,
    'rb': repBonus,
    'fs': failStreak,
    'st': stallCount,
    'ltr': lastTotalReps,
    'e1': bestE1rm,
    'br': bestReps,
  };

  factory ExerciseState.fromJson(Map<String, dynamic> j) => ExerciseState(
    exerciseId: j['id'] as String,
    weightKg: (j['w'] as num?)?.toDouble(),
    calibrated: j['cal'] as bool? ?? false,
    repBonus: j['rb'] as int? ?? 0,
    failStreak: j['fs'] as int? ?? 0,
    stallCount: j['st'] as int? ?? 0,
    lastTotalReps: j['ltr'] as int? ?? 0,
    bestE1rm: (j['e1'] as num?)?.toDouble() ?? 0,
    bestReps: j['br'] as int? ?? 0,
  );
}
