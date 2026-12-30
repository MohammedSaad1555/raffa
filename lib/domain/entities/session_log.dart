import 'enums.dart';

class Readiness {
  final int sleep; // 0: <6h, 1: 6-8h, 2: >8h
  final int energy; // 0 low, 1 ok, 2 high
  final bool sore;
  const Readiness({required this.sleep, required this.energy, required this.sore});

  int get score => [10, 35, 40][sleep] + [5, 25, 40][energy] + (sore ? 0 : 20);
  bool get isLow => score < 45;

  Map<String, dynamic> toJson() => {'sleep': sleep, 'energy': energy, 'sore': sore};
  factory Readiness.fromJson(Map<String, dynamic> j) =>
      Readiness(sleep: j['sleep'] as int, energy: j['energy'] as int, sore: j['sore'] as bool);
}

class SetLog {
  final int reps;
  final double? weightKg;
  final bool done;
  const SetLog({required this.reps, this.weightKg, this.done = false});

  SetLog copyWith({int? reps, double? weightKg, bool? done}) =>
      SetLog(reps: reps ?? this.reps, weightKg: weightKg ?? this.weightKg, done: done ?? this.done);

  Map<String, dynamic> toJson() => {'r': reps, 'w': weightKg, 'd': done};
  factory SetLog.fromJson(Map<String, dynamic> j) =>
      SetLog(reps: j['r'] as int, weightKg: (j['w'] as num?)?.toDouble(), done: j['d'] as bool? ?? false);
}

class ExerciseLog {
  final String exerciseId;
  final List<SetLog> sets;
  final int repMin;
  final int repMax;
  final Effort? effort;
  const ExerciseLog({required this.exerciseId, required this.sets, required this.repMin, required this.repMax, this.effort});

  List<SetLog> get doneSets => sets.where((s) => s.done).toList();
  double get volume => doneSets.fold(0, (a, s) => a + (s.weightKg ?? 0) * s.reps);

  Map<String, dynamic> toJson() => {
    'id': exerciseId,
    'min': repMin,
    'max': repMax,
    'eff': effort?.name,
    'sets': sets.map((s) => s.toJson()).toList(),
  };
  factory ExerciseLog.fromJson(Map<String, dynamic> j) => ExerciseLog(
    exerciseId: j['id'] as String,
    repMin: j['min'] as int,
    repMax: j['max'] as int,
    effort: j['eff'] == null ? null : enumByName(Effort.values, j['eff'], Effort.ok),
    sets: [for (final s in j['sets'] as List) SetLog.fromJson(Map<String, dynamic>.from(s as Map))],
  );
}

class SessionLog {
  final String id;
  final DateTime date;
  final SessionType type;
  final int durationSec;
  final List<ExerciseLog> exercises;
  final Readiness? readiness;
  final List<String> prs; // exercise ids that hit a personal record
  final List<String> coachNotes;

  const SessionLog({
    required this.id,
    required this.date,
    required this.type,
    required this.durationSec,
    required this.exercises,
    this.readiness,
    this.prs = const [],
    this.coachNotes = const [],
  });

  int get completedSets => exercises.fold(0, (a, e) => a + e.doneSets.length);
  double get volume => exercises.fold(0, (a, e) => a + e.volume);

  Map<String, dynamic> toJson() => {
    'id': id,
    'date': date.toIso8601String(),
    'type': type.name,
    'dur': durationSec,
    'ex': exercises.map((e) => e.toJson()).toList(),
    'ready': readiness?.toJson(),
    'prs': prs,
    'notes': coachNotes,
  };

  factory SessionLog.fromJson(Map<String, dynamic> j) => SessionLog(
    id: j['id'] as String,
    date: DateTime.parse(j['date'] as String),
    type: enumByName(SessionType.values, j['type'], SessionType.fullBodyA),
    durationSec: j['dur'] as int,
    exercises: [for (final e in j['ex'] as List) ExerciseLog.fromJson(Map<String, dynamic>.from(e as Map))],
    readiness: j['ready'] == null ? null : Readiness.fromJson(Map<String, dynamic>.from(j['ready'] as Map)),
    prs: [for (final p in (j['prs'] as List? ?? const [])) p as String],
    coachNotes: [for (final p in (j['notes'] as List? ?? const [])) p as String],
  );
}
