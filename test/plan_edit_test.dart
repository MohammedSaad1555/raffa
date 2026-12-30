import 'package:flutter_test/flutter_test.dart';
import 'package:raffa/data/content/exercise_data.dart';
import 'package:raffa/data/content/food_data.dart';
import 'package:raffa/domain/entities/enums.dart';
import 'package:raffa/domain/entities/user_profile.dart';
import 'package:raffa/domain/services/exercise_catalog.dart';
import 'package:raffa/domain/services/schedule_generator.dart';

// Test-only fixture.
UserProfile _p({Level level = Level.beginner, int days = 3, List<SportActivity> sports = const []}) => UserProfile(
  age: 25,
  sex: Sex.male,
  heightCm: 175,
  weightKg: 75,
  goal: Goal.muscle,
  level: level,
  place: Place.gym,
  equipment: const {},
  daysPerWeek: days,
  busyDays: const {},
  sessionMinutes: 60,
  sports: sports,
  injuries: const {},
  focus: const {},
  trainingHour: 18,
  trainingMinute: 0,
  createdAt: DateTime(2026, 1, 1),
);

void main() {
  final catalog = ExerciseCatalog(kExercises);
  final gen = ScheduleGenerator(catalog);

  test('library is large, unique and complete', () {
    expect(kExercises.length, greaterThanOrEqualTo(110));
    expect(kExercises.map((e) => e.id).toSet().length, kExercises.length);
    for (final e in kExercises) {
      expect(e.steps.length, greaterThanOrEqualTo(3), reason: e.id);
      expect(e.mistakes, isNotEmpty, reason: e.id);
      expect(e.primary, isNotEmpty, reason: e.id);
    }
    for (final m in Muscle.values) {
      expect(kExercises.where((e) => e.primary.contains(m)).length, greaterThanOrEqualTo(4), reason: m.name);
    }
  });

  test('3-day beginner plan uses three different full-body sessions with clear names', () {
    final plan = gen.generate(_p()).plan;
    final types = plan.days.values.map((s) => s.type).toSet();
    expect(types, {SessionType.fullBodyA, SessionType.fullBodyB, SessionType.fullBodyC});
    for (final t in types) {
      expect(t.label, startsWith('جسم كامل · تركيز'));
    }
  });

  test('advanced 3-day plan is push / pull / legs with 4 sets on compounds', () {
    final plan = gen.generate(_p(level: Level.advanced)).plan;
    expect(plan.days.values.map((s) => s.type).toSet(), {SessionType.push, SessionType.pull, SessionType.legs});
    final first = plan.days.values.first.exercises.first;
    expect(first.sets, 4);
  });

  test('swap one exercise between two days keeps everything else', () {
    final plan = gen.generate(_p()).plan;
    final days = plan.days.keys.toList();
    final a = plan.days[days[0]]!.exercises, b = plan.days[days[1]]!.exercises;
    final next = ScheduleGenerator.swapExercisesBetweenDays(plan, days[0], 1, days[1], 2);
    expect(next.days[days[0]]!.exercises[1].exerciseId, b[2].exerciseId);
    expect(next.days[days[1]]!.exercises[2].exerciseId, a[1].exerciseId);
    expect(next.days[days[0]]!.exercises[0].exerciseId, a[0].exerciseId);
    expect(next.days[days[0]]!.type, plan.days[days[0]]!.type);
  });

  test('remove and add exercises on a day', () {
    final plan = gen.generate(_p()).plan;
    final d = plan.days.keys.first;
    final n = plan.days[d]!.exercises.length;
    final removed = ScheduleGenerator.removeExercise(plan, d, 0);
    expect(removed.days[d]!.exercises.length, n - 1);
    final ex = catalog.byId('hammer_curl')!;
    final added = ScheduleGenerator.addExercise(removed, d, ScheduleGenerator.prescribe(ex, _p()));
    expect(added.days[d]!.exercises.last.exerciseId, 'hammer_curl');
    expect(ScheduleGenerator.addExercise(added, d, ScheduleGenerator.prescribe(ex, _p())).days[d]!.exercises.length,
        added.days[d]!.exercises.length, reason: 'no duplicates');
  });

  test('moving a heavy leg day before a leg sport warns but does not block', () {
    const football = SportActivity(name: 'كرة القدم', weekday: 4);
    final plan = gen.generate(_p(days: 4, sports: const [football])).plan;
    final lowerDay = plan.days.entries.firstWhere((e) => e.value.type == SessionType.lower).key;
    final moved = ScheduleGenerator.moveSession(plan, lowerDay, 3);
    expect(moved.days[3]!.type, SessionType.lower);
    expect(gen.validatePlan(moved, const [football]), isNotEmpty);
  });

  test('every food is tagged with meals and common meals are present', () {
    for (final f in kFoods) {
      expect(RegExp(r'^[blds]+$').hasMatch(f.slots), isTrue, reason: f.id);
    }
    for (final id in ['cornflakes_milk', 'tuna_oil', 'kabsa_chicken', 'shawarma_chicken', 'chips']) {
      expect(kFoods.any((f) => f.id == id), isTrue, reason: id);
    }
    expect(kFoods.where((f) => f.fitsSlot('b')).length, greaterThanOrEqualTo(20));
  });
}
