// Core domain enums + Arabic labels. Pure Dart: no Flutter imports.

enum Sex { male, female }

enum Goal { muscle, fatLoss, strength, fitness, recomp }

enum Level { beginner, novice, intermediate, advanced }

enum Place { gym, home, outdoor, other }

enum Equipment { dumbbells, barbell, bench, kettlebell, bands, pullupBar, trx, cableMachine, machines }

enum Muscle { chest, back, shoulders, biceps, triceps, quads, hamstrings, glutes, calves, core }

enum Injury { lowerBack, knee, shoulder, wrist }

enum MovementPattern { squat, hinge, lunge, pushH, pushV, pullH, pullV, core, arms, shoulderIso, legIso, calves }

enum SessionType { fullBodyA, fullBodyB, upper, lower, push, pull, legs, fullBodyC, custom }

enum Effort { easy, ok, hard }

/// Coarse body regions used for sports fatigue and the "custom sport" picker.
enum BodyArea { chest, back, shoulders, arms, core, legs }

/// Optional add-on at the end of a session, driven by the goal.
enum Finisher { cardio, circuit }

enum MealSlot { breakfast, lunch, dinner, snack }

extension SexL on Sex {
  String get label => switch (this) {
    Sex.male => 'ذكر',
    Sex.female => 'أنثى',
  };
}

extension GoalL on Goal {
  String get label => switch (this) {
    Goal.muscle => 'بناء العضل',
    Goal.fatLoss => 'خسارة الدهون',
    Goal.strength => 'زيادة القوة',
    Goal.fitness => 'لياقة وصحة عامة',
    Goal.recomp => 'تنشيف وبناء عضل',
  };
  String get hint => switch (this) {
    Goal.muscle => 'تضخيم وشكل أفضل للجسم',
    Goal.fatLoss => 'نزول وزن أسرع مع الحفاظ على العضل',
    Goal.strength => 'رفع أوزان أثقل',
    Goal.fitness => 'نشاط وطاقة وصحة',
    Goal.recomp => 'تنزل دهون وتبني عضل بنفس الوقت',
  };
}

extension LevelL on Level {
  String get label => switch (this) {
    Level.beginner => 'مبتدئ تمامًا',
    Level.novice => 'عندي أساس',
    Level.intermediate => 'متوسط',
    Level.advanced => 'محترف',
  };

  String get hint => switch (this) {
    Level.beginner => 'لم أتمرن أو أقل من 3 أشهر',
    Level.novice => 'من 3 إلى 12 شهرًا',
    Level.intermediate => 'من سنة إلى 3 سنوات بانتظام',
    Level.advanced => 'أكثر من 3 سنوات بانتظام',
  };
}

extension PlaceL on Place {
  String get label => switch (this) {
    Place.gym => 'الجيم',
    Place.home => 'المنزل',
    Place.outdoor => 'الحديقة / الخارج',
    Place.other => 'مكان آخر',
  };
}

extension EquipmentL on Equipment {
  String get label => switch (this) {
    Equipment.dumbbells => 'دمبلز',
    Equipment.barbell => 'بار وأقراص',
    Equipment.bench => 'بنش',
    Equipment.kettlebell => 'كيتل بل',
    Equipment.bands => 'أحزمة مقاومة',
    Equipment.pullupBar => 'عقلة',
    Equipment.trx => 'حبال تعليق TRX',
    Equipment.cableMachine => 'جهاز كيبل',
    Equipment.machines => 'أجهزة مقاومة',
  };
}

extension MuscleL on Muscle {
  String get label => switch (this) {
    Muscle.chest => 'الصدر',
    Muscle.back => 'الظهر',
    Muscle.shoulders => 'الأكتاف',
    Muscle.biceps => 'البايسبس',
    Muscle.triceps => 'الترايسبس',
    Muscle.quads => 'الفخذ الأمامي',
    Muscle.hamstrings => 'الفخذ الخلفي',
    Muscle.glutes => 'المؤخرة',
    Muscle.calves => 'السمانة',
    Muscle.core => 'البطن والجذع',
  };
}

extension MuscleArea on Muscle {
  BodyArea get area => switch (this) {
    Muscle.chest => BodyArea.chest,
    Muscle.back => BodyArea.back,
    Muscle.shoulders => BodyArea.shoulders,
    Muscle.biceps || Muscle.triceps => BodyArea.arms,
    Muscle.core => BodyArea.core,
    _ => BodyArea.legs,
  };
}

extension BodyAreaL on BodyArea {
  String get label => switch (this) {
    BodyArea.chest => 'الصدر',
    BodyArea.back => 'الظهر',
    BodyArea.shoulders => 'الأكتاف',
    BodyArea.arms => 'الذراعين',
    BodyArea.core => 'البطن',
    BodyArea.legs => 'الأرجل',
  };

  /// Short form for chips: صدر، ظهر…
  String get short => switch (this) {
    BodyArea.chest => 'صدر',
    BodyArea.back => 'ظهر',
    BodyArea.shoulders => 'أكتاف',
    BodyArea.arms => 'ذراعين',
    BodyArea.core => 'بطن',
    BodyArea.legs => 'أرجل',
  };

  static String join(Iterable<BodyArea> areas) {
    final l = BodyArea.values.where(areas.contains).map((a) => a.label).toList();
    if (l.length <= 1) return l.join();
    return '${l.sublist(0, l.length - 1).join('، ')} و${l.last}';
  }
}

extension FinisherL on Finisher {
  String get label => switch (this) {
    Finisher.cardio => 'كارديو خفيف (اختياري)',
    Finisher.circuit => 'دائرة لياقة (اختياري)',
  };
  int get minutes => switch (this) {
    Finisher.cardio => 15,
    Finisher.circuit => 8,
  };
  String get detail => switch (this) {
    Finisher.cardio => '15 دقيقة مشي سريع أو دراجة أو جهاز إليبتيكال. تقدر تتكلم وأنت تسويه، يعني مو لازم تلهث. يزيد حرقك بدون ما يأثر على تمرينك الجاي.',
    Finisher.circuit => '8 دقائق: 40 ثانية شغل و20 ثانية راحة، تتنقل بين: جمبنق جاك، متسلق الجبال، سكوات بوزن الجسم، بلانك. يرفع نبضك ويحسّن لياقة القلب.',
  };
}

extension InjuryL on Injury {
  String get label => switch (this) {
    Injury.lowerBack => 'أسفل الظهر',
    Injury.knee => 'الركبة',
    Injury.shoulder => 'الكتف',
    Injury.wrist => 'المعصم',
  };
}

extension SessionTypeL on SessionType {
  String get label => switch (this) {
    SessionType.fullBodyA => 'جسم كامل · تركيز صدر وأرجل',
    SessionType.fullBodyB => 'جسم كامل · تركيز ظهر وأكتاف',
    SessionType.fullBodyC => 'جسم كامل · تركيز أرجل وذراعين',
    SessionType.upper => 'الجزء العلوي',
    SessionType.lower => 'الجزء السفلي',
    SessionType.push => 'دفع: صدر وأكتاف',
    SessionType.pull => 'سحب: ظهر وبايسبس',
    SessionType.legs => 'أرجل',
    SessionType.custom => 'تمرين مخصص',
  };

  bool get isFullBody => this == SessionType.fullBodyA || this == SessionType.fullBodyB || this == SessionType.fullBodyC;

  /// How taxing the session is on the legs (0 none … 3 heavy). Drives sport-aware scheduling.
  int get legLoad => switch (this) {
    SessionType.lower || SessionType.legs => 3,
    SessionType.fullBodyA || SessionType.fullBodyB => 2,
    SessionType.fullBodyC => 1,
    _ => 0,
  };

  Set<Muscle> get muscles => switch (this) {
    SessionType.fullBodyA || SessionType.fullBodyB || SessionType.fullBodyC => Muscle.values.toSet(),
    SessionType.upper => {Muscle.chest, Muscle.back, Muscle.shoulders, Muscle.biceps, Muscle.triceps, Muscle.core},
    SessionType.lower || SessionType.legs => {Muscle.quads, Muscle.hamstrings, Muscle.glutes, Muscle.calves, Muscle.core},
    SessionType.push => {Muscle.chest, Muscle.shoulders, Muscle.triceps, Muscle.core},
    SessionType.pull => {Muscle.back, Muscle.biceps, Muscle.shoulders, Muscle.core},
    SessionType.custom => Muscle.values.toSet(),
  };
}

extension EffortL on Effort {
  String get label => switch (this) {
    Effort.easy => 'سهل',
    Effort.ok => 'مناسب',
    Effort.hard => 'صعب',
  };
}

extension MealSlotL on MealSlot {
  String get label => switch (this) {
    MealSlot.breakfast => 'الفطور',
    MealSlot.lunch => 'الغداء',
    MealSlot.dinner => 'العشاء',
    MealSlot.snack => 'وجبة خفيفة',
  };
}

/// Weekdays use Dart's DateTime.weekday (1 = Monday … 7 = Sunday).
/// Display order follows the Arab week (starts Saturday).
class Weekdays {
  static const order = [6, 7, 1, 2, 3, 4, 5];
  static const _names = {1: 'الاثنين', 2: 'الثلاثاء', 3: 'الأربعاء', 4: 'الخميس', 5: 'الجمعة', 6: 'السبت', 7: 'الأحد'};
  static const _short = {1: 'اثن', 2: 'ثلا', 3: 'أرب', 4: 'خمي', 5: 'جمع', 6: 'سبت', 7: 'أحد'};
  static String name(int d) => _names[d]!;
  static const _letter = {1: 'ن', 2: 'ث', 3: 'ر', 4: 'خ', 5: 'ج', 6: 'س', 7: 'ح'};
  static String short(int d) => _short[d]!;
  static String letter(int d) => _letter[d]!;
  static int prev(int d) => d == 1 ? 7 : d - 1;
  static int next(int d) => d == 7 ? 1 : d + 1;
}

T enumByName<T extends Enum>(List<T> values, Object? name, T fallback) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return fallback;
}

Set<T> enumSet<T extends Enum>(List<T> values, Object? list) {
  if (list is! List) return <T>{};
  return {for (final n in list) ...values.where((v) => v.name == n)};
}
