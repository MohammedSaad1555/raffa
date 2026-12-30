import 'enums.dart';

class Exercise {
  final String id;
  final String nameAr;
  final String nameEn;
  final MovementPattern pattern;
  final List<Muscle> primary;
  final List<Muscle> secondary;

  /// Any one option (a set of required equipment) being available makes the exercise doable.
  /// `<Equipment>{}` = bodyweight, always available.
  final List<Set<Equipment>> options;
  final int difficulty; // 1..3
  final List<String> steps;
  final List<String> mistakes;
  final Set<Injury> avoidIf;

  /// Conservative starting load as a fraction of body weight (per hand when [perHand]).
  /// null = no external load (bodyweight / band / timed).
  final double? startRatio;
  final double increment;
  final double minLoad;
  final bool perHand;
  final bool timed;

  const Exercise({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.pattern,
    required this.primary,
    this.secondary = const [],
    required this.options,
    this.difficulty = 1,
    required this.steps,
    required this.mistakes,
    this.avoidIf = const {},
    this.startRatio,
    this.increment = 2.5,
    this.minLoad = 0,
    this.perHand = false,
    this.timed = false,
  });

  bool get isLoaded => startRatio != null;
  bool get isCompound => const {
    MovementPattern.squat,
    MovementPattern.hinge,
    MovementPattern.lunge,
    MovementPattern.pushH,
    MovementPattern.pushV,
    MovementPattern.pullH,
    MovementPattern.pullV,
  }.contains(pattern);

  /// Cloud Storage path; media is served from Firebase Storage (exercise_media/<id>.mp4 / .jpg).
  String get videoPath => 'exercise_media/$id.mp4';
  String get imagePath => 'exercise_media/$id.jpg';

  bool availableWith(Set<Equipment> eq) => options.any(eq.containsAll);
  bool safeFor(Set<Injury> injuries) => !avoidIf.any(injuries.contains);

  Set<Equipment> get anyEquipment => {for (final o in options) ...o};
  bool get bodyweightOnly => options.any((o) => o.isEmpty);
}
