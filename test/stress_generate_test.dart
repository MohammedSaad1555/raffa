import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:raffa/data/content/exercise_data.dart';
import 'package:raffa/data/content/sport_data.dart';
import 'package:raffa/domain/entities/enums.dart';
import 'package:raffa/domain/entities/user_profile.dart';
import 'package:raffa/domain/services/exercise_catalog.dart';
import 'package:raffa/domain/services/nutrition_calculator.dart';
import 'package:raffa/domain/services/schedule_generator.dart';

/// Builds plans for thousands of random setups (any place, equipment, level, goal, days,
/// sports, injuries, focus) and fails on the first one that throws or makes an empty day.
void main() {
  test('plan generation never fails', () {
    final gen = ScheduleGenerator(ExerciseCatalog(kExercises));
    final rnd = Random(7);
    T pick<T>(List<T> l) => l[rnd.nextInt(l.length)];
    Set<T> some<T>(List<T> l, int max) => {for (var i = 0; i < rnd.nextInt(max + 1); i++) pick(l)};
    for (var i = 0; i < 4000; i++) {
      final place = pick(Place.values);
      final sports = <SportActivity>[
        for (final s in some(kSports, 3))
          for (final d in some([1, 2, 3, 4, 5, 6, 7], 2))
            SportActivity(name: s.name, weekday: d, areas: s.areas, met: s.met, light: s.light),
        if (rnd.nextBool()) SportActivity(name: 'مخصصة', weekday: pick([1, 2, 3, 4, 5, 6, 7]), areas: some(BodyArea.values, 4)),
      ];
      final p = UserProfile(
        age: pick([16, 25, 40, 55, 70, 80]),
        sex: pick(Sex.values),
        heightCm: 175,
        weightKg: pick([45.0, 80.0, 150.0]),
        goal: pick(Goal.values),
        level: pick(Level.values),
        place: place,
        equipment: some(Equipment.values, 5),
        daysPerWeek: 1 + rnd.nextInt(7),
        busyDays: some([1, 2, 3, 4, 5, 6, 7], 3),
        sessionMinutes: pick([20, 30, 45, 60, 90]),
        sports: sports,
        injuries: some(Injury.values, 3),
        focus: some(Muscle.values, 3),
        trainingHour: 18,
        trainingMinute: 0,
        createdAt: DateTime(2026),
      );
      try {
        final r = gen.generate(p);
        for (final e in r.plan.days.entries) {
          expect(e.value.exercises, isNotEmpty, reason: 'empty day ${e.key} for case $i');
        }
        gen.validatePlan(r.plan, p.sports);
        NutritionCalculator.targets(p);
      } catch (e, st) {
        fail('case $i (place=${p.place} eq=${p.equipment} level=${p.level} goal=${p.goal} days=${p.daysPerWeek} '
            'busy=${p.busyDays} sports=${p.sports.map((s) => '${s.name}@${s.weekday}${s.areas}')} inj=${p.injuries} '
            'focus=${p.focus} min=${p.sessionMinutes}): $e\n$st');
      }
    }
  });
}
