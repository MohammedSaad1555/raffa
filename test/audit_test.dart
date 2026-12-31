// ignore_for_file: avoid_print
import 'package:flutter_test/flutter_test.dart';
import 'package:raffa/data/content/exercise_data.dart';
import 'package:raffa/data/content/sport_data.dart';
import 'package:raffa/domain/entities/enums.dart';
import 'package:raffa/domain/entities/user_profile.dart';
import 'package:raffa/domain/services/exercise_catalog.dart';
import 'package:raffa/domain/services/nutrition_calculator.dart';
import 'package:raffa/domain/services/schedule_generator.dart';

/// A readable audit (printed in the CI log) that every input really changes the result.
UserProfile _p({
  double w = 70, double h = 170, int age = 25, Sex sex = Sex.male, Goal goal = Goal.recomp,
  int days = 4, List<SportActivity> sports = const [], Level level = Level.beginner,
}) => UserProfile(
  age: age, sex: sex, heightCm: h, weightKg: w, goal: goal, level: level, place: Place.gym,
  equipment: const {}, daysPerWeek: days, busyDays: const {}, sessionMinutes: 60, sports: sports,
  injuries: const {}, focus: const {}, trainingHour: 18, trainingMinute: 0, createdAt: DateTime(2026),
);

SportActivity _sport(String name, int day) {
  final s = presetNamed(name)!;
  return SportActivity(name: s.name, weekday: day, areas: s.areas, met: s.met, light: s.light);
}

void main() {
  final catalog = ExerciseCatalog(kExercises);
  final gen = ScheduleGenerator(catalog);
  int kcal(UserProfile p) => NutritionCalculator.targets(p).kcal;

  test('calories follow weight, height, age, sex and goal', () {
    print('── السعرات (هدف تنشيف وبناء عضل، 4 أيام) ──');
    final weights = [40.0, 50.0, 60.0, 70.0, 80.0, 100.0];
    for (final w in weights) {
      final t = NutritionCalculator.targets(_p(w: w));
      print('وزن $w كغ، طول 170: ${t.kcal} سعرة • بروتين ${t.protein} غ • ماء ${NutritionCalculator.waterTargetMl(_p(w: w), trainingDay: true)} مل');
    }
    // Same person, goal without a deficit, so the underweight rule doesn't mix in.
    final byW = weights.map((w) => kcal(_p(w: w, goal: Goal.fitness))).toList();
    for (var i = 1; i < byW.length; i++) {
      expect(byW[i], greaterThan(byW[i - 1]), reason: 'heavier must need more calories');
    }
    expect(kcal(_p(h: 190)), greaterThan(kcal(_p(h: 170))));
    // 40 kg at 170 cm is underweight: no deficit even with a fat-loss goal.
    expect(kcal(_p(w: 40, goal: Goal.fatLoss)), kcal(_p(w: 40, goal: Goal.fitness)));
    expect(kcal(_p(w: 40, goal: Goal.recomp)), kcal(_p(w: 40, goal: Goal.fitness)));
    expect(gen.generate(_p(w: 40)).notes.any((n) => n.contains('أقل من الطبيعي')), isTrue);
    expect(kcal(_p(age: 60)), lessThan(kcal(_p(age: 20))));
    expect(kcal(_p(sex: Sex.female)), lessThan(kcal(_p())));
    expect(kcal(_p(days: 6)), greaterThan(kcal(_p(days: 2))));
    print('طول 160 / 170 / 190: ${kcal(_p(h: 160))} / ${kcal(_p())} / ${kcal(_p(h: 190))}');
    print('40 كغ (أقل من الطبيعي) بهدف خسارة الدهون: ${kcal(_p(w: 40, goal: Goal.fatLoss))} = احتياجه بدون عجز');
    print('عمر 20 / 40 / 60: ${kcal(_p(age: 20))} / ${kcal(_p(age: 40))} / ${kcal(_p(age: 60))}');
    print('ذكر / أنثى: ${kcal(_p())} / ${kcal(_p(sex: Sex.female))}');
    print('يومين / 6 أيام تمرين: ${kcal(_p(days: 2))} / ${kcal(_p(days: 6))}');

    print('── نفس الشخص (70 كغ، 170 سم) بكل هدف ──');
    for (final g in Goal.values) {
      final t = NutritionCalculator.targets(_p(goal: g));
      print('${g.label}: ${t.kcal} سعرة • بروتين ${t.protein} غ');
    }
    final g = {for (final x in Goal.values) x: kcal(_p(goal: x))};
    expect(g[Goal.muscle], greaterThan(g[Goal.strength]!));
    expect(g[Goal.strength], greaterThan(g[Goal.fitness]!));
    expect(g[Goal.fitness], greaterThan(g[Goal.recomp]!));
    expect(g[Goal.recomp], greaterThan(g[Goal.fatLoss]!));
  });

  test('sports keep their muscles away from that day and the day before', () {
    print('── الرياضات (الخميس) ──');
    for (final preset in kSports.where((s) => !s.light)) {
      for (final days in [3, 4, 5, 6]) {
        final sport = _sport(preset.name, 4);
        final p = _p(days: days, sports: [sport]);
        final plan = gen.generate(p).plan;
        for (final d in [3, 4]) {
          final s = plan.days[d];
          if (s == null) continue;
          for (final pe in s.exercises) {
            final ex = catalog.byId(pe.exerciseId)!;
            final hit = ScheduleGenerator.areasOf(ex).intersection(preset.areas);
            if (hit.isEmpty) continue;
            expect(ex.isCompound, isTrue, reason: '${preset.name}, $days days: isolation on day $d for $hit');
          }
        }
        expect(gen.validatePlan(plan, p.sports).where((w) => w.contains(preset.name)), isEmpty,
            reason: '${preset.name} with $days days');
        if (days == 4 && (preset.name == 'البادل' || preset.name == 'كرة القدم')) {
          print('${preset.name} يوم الخميس، 4 أيام تمرين:');
          for (final d in Weekdays.order) {
            final s = plan.days[d];
            print('  ${Weekdays.name(d)}: ${s == null ? (d == 4 ? preset.name : 'راحة') : '${s.title}${s.eased.isEmpty ? '' : ' (مخففة: ${BodyAreaL.join(s.eased)})'}'}');
          }
        }
      }
    }
  });

  test('every goal gives different training', () {
    print('── أول تمرين أساسي بكل هدف ──');
    final seen = <String>{};
    for (final goal in Goal.values) {
      final plan = gen.generate(_p(goal: goal, level: Level.novice)).plan;
      final s = plan.days.values.first;
      final pe = s.exercises.firstWhere((e) => catalog.byId(e.exerciseId)!.isCompound);
      final line = '${pe.sets}×${pe.repMin}–${pe.repMax} راحة ${pe.restSec}ث ${s.finisher?.label ?? 'بدون إضافة'}';
      print('${goal.label}: ${catalog.byId(pe.exerciseId)!.nameAr} $line');
      seen.add('$line ${NutritionCalculator.targets(_p(goal: goal)).kcal}');
    }
    expect(seen.length, Goal.values.length, reason: 'no two goals behave the same');
  });
}
