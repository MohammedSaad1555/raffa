import 'package:flutter_test/flutter_test.dart';
import 'package:raffa/data/content/exercise_data.dart';
import 'package:raffa/domain/entities/enums.dart';
import 'package:raffa/domain/entities/plan.dart';
import 'package:raffa/domain/entities/user_profile.dart';
import 'package:raffa/domain/services/exercise_catalog.dart';
import 'package:raffa/domain/services/schedule_generator.dart';

UserProfile _p({Place place = Place.gym, Set<Equipment> eq = const {}, int minutes = 60}) => UserProfile(
  age: 25,
  sex: Sex.male,
  heightCm: 175,
  weightKg: 80,
  goal: Goal.muscle,
  level: Level.novice,
  place: place,
  equipment: eq,
  daysPerWeek: 3,
  busyDays: const {},
  sessionMinutes: minutes,
  sports: const [],
  injuries: const {},
  focus: const {},
  trainingHour: 18,
  trainingMinute: 0,
  createdAt: DateTime(2026),
);

void main() {
  final catalog = ExerciseCatalog(kExercises);
  final gen = ScheduleGenerator(catalog);

  test('a user-designed day trains exactly the picked muscles', () {
    const picked = {Muscle.chest, Muscle.triceps, Muscle.shoulders};
    final s = gen.buildCustomSession(picked, _p());
    expect(s.type, SessionType.custom);
    expect(s.title, contains('الصدر'));
    final mains = {for (final e in s.exercises) ...catalog.byId(e.exerciseId)!.primary};
    expect(mains, containsAll(picked), reason: 'every picked muscle gets an exercise');
    expect(s.exercises.where((e) => catalog.byId(e.exerciseId)!.primary.contains(Muscle.chest)).length, 2,
        reason: 'big muscles get two exercises when time allows');
  });

  test('custom sessions survive saving and loading', () {
    final s = gen.buildCustomSession({Muscle.back, Muscle.biceps}, _p());
    final back = PlannedSession.fromJson(s.toJson());
    expect(back.isCustom, isTrue);
    expect(back.muscles, {Muscle.back, Muscle.biceps});
    expect(gen.musclesOf(back), {Muscle.back, Muscle.biceps});
  });

  test('every single muscle can be trained at home with no equipment', () {
    for (final m in Muscle.values) {
      final s = gen.buildCustomSession({m}, _p(place: Place.home));
      final ex = s.exercises.map((e) => catalog.byId(e.exerciseId)!).toList();
      expect(ex, isNotEmpty, reason: '$m');
      expect(ex.any((e) => e.primary.contains(m) || e.secondary.contains(m)), isTrue, reason: '$m');
    }
  });

  test('short sessions still cover every picked muscle', () {
    final s = gen.buildCustomSession(Muscle.values.toSet(), _p(minutes: 20));
    expect(s.exercises.length, greaterThanOrEqualTo(Muscle.values.length));
  });
}
