import 'package:flutter_test/flutter_test.dart';
import 'package:raffa/data/content/exercise_data.dart';
import 'package:raffa/data/content/sport_data.dart';
import 'package:raffa/domain/entities/enums.dart';
import 'package:raffa/domain/entities/plan.dart';
import 'package:raffa/domain/entities/user_profile.dart';
import 'package:raffa/domain/services/calorie_adjuster.dart';
import 'package:raffa/domain/services/exercise_catalog.dart';
import 'package:raffa/domain/services/nutrition_calculator.dart';
import 'package:raffa/domain/services/schedule_generator.dart';

// Test-only fixture.
UserProfile _p({
  Goal goal = Goal.muscle,
  Level level = Level.novice,
  int days = 3,
  int age = 25,
  List<SportActivity> sports = const [],
  Set<Muscle> focus = const {},
  int kcalAdjust = 0,
  DateTime? reviewed,
}) => UserProfile(
  age: age,
  sex: Sex.male,
  heightCm: 175,
  weightKg: 80,
  goal: goal,
  level: level,
  place: Place.gym,
  equipment: const {},
  daysPerWeek: days,
  busyDays: const {},
  sessionMinutes: 60,
  sports: sports,
  injuries: const {},
  focus: focus,
  trainingHour: 18,
  trainingMinute: 0,
  createdAt: DateTime(2026, 1, 1),
  kcalAdjust: kcalAdjust,
  kcalReviewedAt: reviewed,
);

SportActivity _sport(String name, int day) {
  final p = presetNamed(name)!;
  return SportActivity(name: p.name, weekday: day, areas: p.areas, met: p.met, light: p.light);
}

void main() {
  final catalog = ExerciseCatalog(kExercises);
  final gen = ScheduleGenerator(catalog);

  Set<BodyArea> areasOf(PlannedSession s) => {for (final e in s.exercises) catalog.byId(e.exerciseId)!.primary.first.area};

  group('sports tire more than legs', () {
    test('basketball keeps arms and shoulders light the day before and the same day', () {
      // 5 sessions in 7 days with basketball on Tuesday: some session must sit next to it.
      final p = _p(days: 5, sports: [_sport('كرة السلة', 2)]);
      final r = gen.generate(p);
      for (final day in [1, 2]) {
        final s = r.plan.days[day];
        if (s == null) continue;
        for (final pe in s.exercises) {
          final ex = catalog.byId(pe.exerciseId)!;
          final a = ex.primary.first.area;
          if (a == BodyArea.arms || a == BodyArea.shoulders) {
            expect(ex.isCompound, isTrue, reason: 'no arm/shoulder isolation on day $day');
          }
        }
      }
      expect(r.plan.days[1]?.eased.isNotEmpty ?? true, isTrue);
      expect(gen.validatePlan(r.plan, p.sports).where((w) => w.contains('كرة السلة')), isEmpty);
      expect(r.notes.any((n) => n.contains('كرة السلة')), isTrue);
    });

    test('swimming eases back, not legs', () {
      final p = _p(days: 6, sports: [_sport('السباحة', 3)]);
      final plan = gen.generate(p).plan;
      final eased = {...?plan.days[2]?.eased, ...?plan.days[3]?.eased};
      expect(eased.contains(BodyArea.legs), isFalse);
    });

    test('yoga is light and does not reshape the plan', () {
      final yoga = _sport('يوغا أو بيلاتس', 3);
      expect(yoga.light, isTrue);
      expect(ScheduleGenerator.avoidFor(2, [yoga]), isEmpty);
    });

    test('a custom sport uses the muscles the user picked', () {
      const padelLike = SportActivity(name: 'رياضتي', weekday: 4, areas: {BodyArea.arms}, met: 6);
      expect(ScheduleGenerator.avoidFor(3, [padelLike]), {BodyArea.arms});
      expect(ScheduleGenerator.avoidFor(4, [padelLike]), {BodyArea.arms});
      expect(ScheduleGenerator.avoidFor(5, [padelLike]), isEmpty);
    });

    test('old saved sports (legHeavy) still load', () {
      final s = SportActivity.fromJson({'name': 'كرة القدم', 'weekday': 4, 'legHeavy': true});
      expect(s.areas, {BodyArea.legs});
      expect(SportActivity.fromJson(s.toJson()).areas, {BodyArea.legs});
    });

    test('sport intensity changes calories', () {
      final none = NutritionCalculator.targets(_p()).kcal;
      final football = NutritionCalculator.targets(_p(sports: [_sport('كرة القدم', 4)])).kcal;
      final yoga = NutritionCalculator.targets(_p(sports: [_sport('يوغا أو بيلاتس', 4)])).kcal;
      expect(football, greaterThan(yoga));
      expect(yoga, greaterThan(none));
    });
  });

  group('every goal changes the plan', () {
    PlannedExercise firstCompound(UserProfile p) {
      final plan = gen.generate(p).plan;
      return plan.days.values
          .expand((s) => s.exercises)
          .firstWhere((pe) => catalog.byId(pe.exerciseId)!.isCompound && catalog.byId(pe.exerciseId)!.isLoaded);
    }

    test('reps, rest, sets and finisher differ by goal', () {
      final strength = firstCompound(_p(goal: Goal.strength));
      final muscle = firstCompound(_p(goal: Goal.muscle));
      final fat = firstCompound(_p(goal: Goal.fatLoss));
      final fit = firstCompound(_p(goal: Goal.fitness));
      expect(strength.repMax, 8);
      expect(strength.sets, greaterThan(muscle.sets));
      expect(strength.restSec, greaterThan(muscle.restSec));
      expect((fat.repMin, fat.repMax), (8, 12), reason: 'fat loss keeps loads heavy enough to protect muscle');
      expect(fat.restSec, lessThan(muscle.restSec));
      expect(fit.repMax, 15);

      Finisher? fin(Goal g) => gen.generate(_p(goal: g)).plan.days.values.first.finisher;
      expect(fin(Goal.fatLoss), Finisher.cardio);
      expect(fin(Goal.fitness), Finisher.circuit);
      expect(fin(Goal.muscle), isNull);
      expect(ScheduleGenerator.stepsTarget(Goal.fatLoss), isNotNull);
    });

    test('recomp: small deficit, highest protein, hypertrophy reps', () {
      final k = {for (final g in Goal.values) g: NutritionCalculator.targets(_p(goal: g, days: 5))};
      expect(k[Goal.recomp]!.kcal, lessThan(k[Goal.fitness]!.kcal));
      expect(k[Goal.recomp]!.kcal, greaterThan(k[Goal.fatLoss]!.kcal));
      expect(k[Goal.recomp]!.protein, greaterThanOrEqualTo(k[Goal.fatLoss]!.protein));
      final pe = firstCompound(_p(goal: Goal.recomp));
      expect((pe.repMin, pe.repMax), (8, 12));
      expect(ScheduleGenerator.goalNote(_p(goal: Goal.recomp)), contains('تنشيف'));
    });

    test('calories and protein differ by goal', () {
      final k = {for (final g in Goal.values) g: NutritionCalculator.targets(_p(goal: g))};
      expect(k[Goal.fatLoss]!.kcal, lessThan(k[Goal.fitness]!.kcal));
      expect(k[Goal.muscle]!.kcal, greaterThan(k[Goal.fitness]!.kcal));
      expect(k[Goal.fatLoss]!.protein, greaterThan(k[Goal.fitness]!.protein));
    });

    test('focus muscles get more work', () {
      final plain = gen.generate(_p()).plan;
      final focused = gen.generate(_p(focus: {Muscle.chest})).plan;
      int chestSets(WeeklyPlan p) => p.days.values
          .expand((s) => s.exercises)
          .where((e) => catalog.byId(e.exerciseId)!.primary.contains(Muscle.chest))
          .fold(0, (a, e) => a + e.sets);
      expect(chestSets(focused), greaterThan(chestSets(plain)));
    });

    test('50+ gets a longer warm-up and more rest', () {
      final young = gen.generate(_p()).plan.days.values.first;
      final older = gen.generate(_p(age: 60)).plan.days.values.first;
      expect(older.warmupMin, greaterThan(young.warmupMin));
      expect(older.exercises.first.restSec, greaterThan(young.exercises.first.restSec));
    });
  });

  group('calories follow the weight trend', () {
    final now = DateTime(2026, 3, 1);
    Map<String, double> log(double lastWeek, double thisWeek) => {
      '2026-02-17': lastWeek,
      '2026-02-20': lastWeek,
      '2026-02-24': thisWeek,
      '2026-02-28': thisWeek,
    };

    // 5 training days keeps the fat-loss target well above the safety floor.
    test('fat loss with a flat weight lowers the target', () {
      final r = CalorieAdjuster.review(_p(goal: Goal.fatLoss, days: 5), log(80, 80), now)!;
      expect(r.delta, -150);
    });

    test('losing too fast raises it', () {
      expect(CalorieAdjuster.review(_p(goal: Goal.fatLoss, days: 5), log(80, 78.8), now)!.delta, 150);
    });

    test('a healthy pace keeps it', () {
      expect(CalorieAdjuster.review(_p(goal: Goal.fatLoss, days: 5), log(80, 79.5), now)!.delta, 0);
    });

    test('never cuts below the safe floor; suggests moving more instead', () {
      final r = CalorieAdjuster.review(_p(goal: Goal.fatLoss, days: 2, kcalAdjust: -150), log(80, 80), now)!;
      expect(r.delta, 0);
      expect(r.message, contains('خطوات'));
    });

    test('muscle gain with no weight gain raises it', () {
      expect(CalorieAdjuster.review(_p(goal: Goal.muscle), log(80, 80), now)!.delta, 150);
    });

    test('waits two weeks between reviews and caps the total', () {
      expect(CalorieAdjuster.review(_p(reviewed: DateTime(2026, 2, 25)), log(80, 80), now), isNull);
      final capped = CalorieAdjuster.review(_p(goal: Goal.muscle, kcalAdjust: 500), log(80, 80), now)!;
      expect(capped.delta, 0);
    });

    test('the adjustment reaches the calorie target', () {
      final base = NutritionCalculator.targets(_p(goal: Goal.fitness)).kcal;
      final adjusted = NutritionCalculator.targets(_p(goal: Goal.fitness, kcalAdjust: 150)).kcal;
      expect(adjusted, base + 150);
    });
  });
}
