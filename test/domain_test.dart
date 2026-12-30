import 'package:flutter_test/flutter_test.dart';
import 'package:raffa/data/content/exercise_data.dart';
import 'package:raffa/domain/entities/enums.dart';
import 'package:raffa/domain/entities/plan.dart';
import 'package:raffa/domain/entities/session_log.dart';
import 'package:raffa/domain/entities/user_profile.dart';
import 'package:raffa/domain/entities/nutrition.dart';
import 'package:raffa/domain/services/coach_engine.dart';
import 'package:raffa/domain/services/exercise_catalog.dart';
import 'package:raffa/domain/services/nutrition_calculator.dart';
import 'package:raffa/domain/services/schedule_generator.dart';

// Test fixtures (clearly test-only; never shown to users).
UserProfile testProfile({
  Place place = Place.gym,
  Set<Equipment> eq = const {},
  int days = 3,
  Set<int> busy = const {},
  List<SportActivity> sports = const [],
  Set<Injury> injuries = const {},
  Level level = Level.beginner,
  Goal goal = Goal.muscle,
  int minutes = 60,
}) => UserProfile(
  age: 25,
  sex: Sex.male,
  heightCm: 175,
  weightKg: 75,
  goal: goal,
  level: level,
  place: place,
  equipment: eq,
  daysPerWeek: days,
  busyDays: busy,
  sessionMinutes: minutes,
  sports: sports,
  injuries: injuries,
  focus: const {},
  trainingHour: 18,
  trainingMinute: 0,
  createdAt: DateTime(2026, 1, 1),
);

void main() {
  final catalog = ExerciseCatalog(kExercises);
  final gen = ScheduleGenerator(catalog);
  final coach = CoachEngine(catalog);

  group('schedule', () {
    test('no leg-heavy session the day before a Thursday football match', () {
      final p = testProfile(days: 3, sports: const [SportActivity(name: 'كرة القدم', weekday: 4)]);
      final plan = gen.generate(p).plan;
      expect(plan.days.length, 3);
      expect((plan.days[3]?.type.legLoad ?? 0) >= 2, isFalse, reason: 'Wednesday must not be a leg day');
      expect(plan.days.containsKey(4) && plan.days[4]!.type.legLoad >= 2, isFalse);
    });

    test('4-day upper/lower avoids football eve and busy days', () {
      final p = testProfile(
        days: 4,
        busy: {5},
        sports: const [SportActivity(name: 'كرة القدم', weekday: 4)],
      );
      final plan = gen.generate(p).plan;
      expect(plan.days.containsKey(5), isFalse);
      expect((plan.days[3]?.type.legLoad ?? 0), lessThan(2));
    });

    test('busy days reduce available days with a warning', () {
      final r = gen.generate(testProfile(days: 5, busy: {1, 2, 3, 4}));
      expect(r.plan.days.length, 3);
      expect(r.warnings, isNotEmpty);
    });

    test('home user without equipment gets only bodyweight exercises', () {
      final p = testProfile(place: Place.home, eq: const {});
      final plan = gen.generate(p).plan;
      for (final s in plan.days.values) {
        for (final pe in s.exercises) {
          expect(catalog.byId(pe.exerciseId)!.bodyweightOnly, isTrue, reason: pe.exerciseId);
        }
      }
    });

    test('gym user gets gym equipment without being asked', () {
      final p = testProfile(place: Place.gym, eq: const {});
      expect(p.availableEquipment.containsAll(Equipment.values), isTrue);
    });

    test('injuries exclude contraindicated exercises', () {
      final p = testProfile(injuries: {Injury.knee, Injury.lowerBack}, level: Level.intermediate, days: 4);
      for (final s in gen.generate(p).plan.days.values) {
        for (final pe in s.exercises) {
          final ex = catalog.byId(pe.exerciseId)!;
          expect(ex.avoidIf.contains(Injury.knee) || ex.avoidIf.contains(Injury.lowerBack), isFalse, reason: ex.id);
        }
      }
    });
  });

  group('progression', () {
    final ex = catalog.byId('db_bench_press')!;
    ExerciseLog log(int reps, double w, Effort e) => ExerciseLog(
      exerciseId: ex.id,
      repMin: 8,
      repMax: 12,
      effort: e,
      sets: List.generate(3, (_) => SetLog(reps: reps, weightKg: w, done: true)),
    );

    test('all top reps → increase by increment', () {
      const prev = ExerciseState(exerciseId: 'db_bench_press', weightKg: 20, calibrated: true);
      final out = coach.evaluate(ex: ex, prev: prev, log: log(12, 20, Effort.ok), eq: Equipment.values.toSet(), injuries: const {});
      expect(out.decision.kind, DecisionKind.increase);
      expect(out.state.weightKg, 22);
    });

    test('two failed sessions → deload exercise by ~10%', () {
      const prev = ExerciseState(exerciseId: 'db_bench_press', weightKg: 20, calibrated: true, failStreak: 1);
      final out = coach.evaluate(ex: ex, prev: prev, log: log(6, 20, Effort.hard), eq: Equipment.values.toSet(), injuries: const {});
      expect(out.decision.kind, DecisionKind.decrease);
      expect(out.state.weightKg, 18);
    });

    test('easy calibration session jumps two increments', () {
      const prev = ExerciseState(exerciseId: 'db_bench_press', weightKg: 10);
      final out = coach.evaluate(ex: ex, prev: prev, log: log(12, 10, Effort.easy), eq: Equipment.values.toSet(), injuries: const {});
      expect(out.state.weightKg, 14);
    });

    test('initial weights are conservative and rounded', () {
      final w = coach.initialWeight(catalog.byId('back_squat')!, testProfile())!;
      expect(w, greaterThanOrEqualTo(20));
      expect(w % 2.5, 0);
    });
  });

  group('nutrition', () {
    test('fat-loss calories never drop below BMR', () {
      final t = NutritionCalculator.targets(testProfile(goal: Goal.fatLoss));
      expect(t.kcal, greaterThan(1700));
      expect(t.protein, 150);
    });
  });
}
