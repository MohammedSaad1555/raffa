import 'enums.dart';

/// One weekly sport session. A sport played on several days = one entry per day.
class SportActivity {
  final String name;
  final int weekday;

  /// Body areas the sport tires. The plan keeps hard work for these areas away from
  /// the sport day and the day before it.
  final Set<BodyArea> areas;

  /// Metabolic equivalent (intensity). Used for calories: (met − 1) × kg × hours.
  final double met;

  /// Light activities (yoga…) don't reshape the plan.
  final bool light;

  const SportActivity({required this.name, required this.weekday, this.areas = const {BodyArea.legs}, this.met = 6, this.light = false});

  bool get legHeavy => !light && areas.contains(BodyArea.legs);

  /// Muscles to keep fresh around this sport (empty for light activities).
  Set<Muscle> get muscles => light ? const {} : {for (final m in Muscle.values) if (areas.contains(m.area)) m};

  Map<String, dynamic> toJson() => {
    'name': name,
    'weekday': weekday,
    'areas': areas.map((a) => a.name).toList(),
    'met': met,
    'light': light,
  };

  factory SportActivity.fromJson(Map<String, dynamic> j) {
    final areas = j['areas'] is List ? enumSet(BodyArea.values, j['areas']) : <BodyArea>{if (j['legHeavy'] == true) BodyArea.legs};
    return SportActivity(
      name: j['name'] as String,
      weekday: j['weekday'] as int,
      areas: areas,
      met: (j['met'] as num?)?.toDouble() ?? 6,
      light: j['light'] as bool? ?? false,
    );
  }
}

class UserProfile {
  final String? displayName;
  final int age;
  final Sex sex;
  final double heightCm;
  final double weightKg;
  final Goal goal;
  final Level level;
  final Place place;
  final Set<Equipment> equipment; // ignored when place == gym
  final int daysPerWeek;
  final Set<int> busyDays;
  final int sessionMinutes;
  final List<SportActivity> sports;
  final Set<Injury> injuries;
  final Set<Muscle> focus;
  final int trainingHour;
  final int trainingMinute;
  final DateTime createdAt;

  /// Calorie correction learned from the body-weight trend (see CalorieAdjuster).
  final int kcalAdjust;
  final DateTime? kcalReviewedAt;

  const UserProfile({
    this.displayName,
    required this.age,
    required this.sex,
    required this.heightCm,
    required this.weightKg,
    required this.goal,
    required this.level,
    required this.place,
    required this.equipment,
    required this.daysPerWeek,
    required this.busyDays,
    required this.sessionMinutes,
    required this.sports,
    required this.injuries,
    required this.focus,
    required this.trainingHour,
    required this.trainingMinute,
    required this.createdAt,
    this.kcalAdjust = 0,
    this.kcalReviewedAt,
  });

  /// Gym = full equipment is assumed; we never ask a gym user about equipment.
  Set<Equipment> get availableEquipment => place == Place.gym ? Equipment.values.toSet() : equipment;

  UserProfile copyWith({
    double? weightKg,
    int? trainingHour,
    int? trainingMinute,
    String? displayName,
    int? kcalAdjust,
    DateTime? kcalReviewedAt,
  }) => UserProfile(
    displayName: displayName ?? this.displayName,
    age: age,
    sex: sex,
    heightCm: heightCm,
    weightKg: weightKg ?? this.weightKg,
    goal: goal,
    level: level,
    place: place,
    equipment: equipment,
    daysPerWeek: daysPerWeek,
    busyDays: busyDays,
    sessionMinutes: sessionMinutes,
    sports: sports,
    injuries: injuries,
    focus: focus,
    trainingHour: trainingHour ?? this.trainingHour,
    trainingMinute: trainingMinute ?? this.trainingMinute,
    createdAt: createdAt,
    kcalAdjust: kcalAdjust ?? this.kcalAdjust,
    kcalReviewedAt: kcalReviewedAt ?? this.kcalReviewedAt,
  );

  Map<String, dynamic> toJson() => {
    'displayName': displayName,
    'age': age,
    'sex': sex.name,
    'heightCm': heightCm,
    'weightKg': weightKg,
    'goal': goal.name,
    'level': level.name,
    'place': place.name,
    'equipment': equipment.map((e) => e.name).toList(),
    'daysPerWeek': daysPerWeek,
    'busyDays': busyDays.toList(),
    'sessionMinutes': sessionMinutes,
    'sports': sports.map((s) => s.toJson()).toList(),
    'injuries': injuries.map((e) => e.name).toList(),
    'focus': focus.map((e) => e.name).toList(),
    'trainingHour': trainingHour,
    'trainingMinute': trainingMinute,
    'createdAt': createdAt.toIso8601String(),
    'kcalAdjust': kcalAdjust,
    'kcalReviewedAt': kcalReviewedAt?.toIso8601String(),
  };

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
    displayName: j['displayName'] as String?,
    age: j['age'] as int,
    sex: enumByName(Sex.values, j['sex'], Sex.male),
    heightCm: (j['heightCm'] as num).toDouble(),
    weightKg: (j['weightKg'] as num).toDouble(),
    goal: enumByName(Goal.values, j['goal'], Goal.fitness),
    level: enumByName(Level.values, j['level'], Level.beginner),
    place: enumByName(Place.values, j['place'], Place.gym),
    equipment: enumSet(Equipment.values, j['equipment']),
    daysPerWeek: j['daysPerWeek'] as int,
    busyDays: {for (final d in (j['busyDays'] as List? ?? const [])) d as int},
    sessionMinutes: j['sessionMinutes'] as int,
    sports: [for (final s in (j['sports'] as List? ?? const [])) SportActivity.fromJson(Map<String, dynamic>.from(s as Map))],
    injuries: enumSet(Injury.values, j['injuries']),
    focus: enumSet(Muscle.values, j['focus']),
    trainingHour: j['trainingHour'] as int? ?? 18,
    trainingMinute: j['trainingMinute'] as int? ?? 0,
    createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
    kcalAdjust: j['kcalAdjust'] as int? ?? 0,
    kcalReviewedAt: DateTime.tryParse(j['kcalReviewedAt'] as String? ?? ''),
  );
}

/// Input validation – rejects unrealistic values instead of storing them.
class ProfileValidator {
  static const minAge = 16;
  static String? age(int? v) {
    if (v == null) return 'أدخل عمرك';
    if (v < minAge || v > 80) return 'رفّاع مخصص للأعمار من $minAge إلى 80 سنة';
    return null;
  }

  static String? height(double? v) {
    if (v == null) return 'أدخل طولك';
    if (v < 120 || v > 230) return 'أدخل طولًا بين 120 و230 سم';
    return null;
  }

  static String? weight(double? v) {
    if (v == null) return 'أدخل وزنك';
    if (v < 35 || v > 250) return 'أدخل وزنًا بين 35 و250 كجم';
    return null;
  }
}
