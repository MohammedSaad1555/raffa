import '../entities/enums.dart';
import '../entities/exercise.dart';

typedef Slot = ({MovementPattern pattern, Muscle? muscle});

/// Read-only access + selection logic over the exercise library.
class ExerciseCatalog {
  final List<Exercise> all;
  final Map<String, Exercise> _byId;
  ExerciseCatalog(this.all) : _byId = {for (final e in all) e.id: e};

  Exercise? byId(String id) => _byId[id];

  bool usable(Exercise e, Set<Equipment> eq, Set<Injury> inj) => e.availableWith(eq) && e.safeFor(inj);

  int _score(Exercise e, Level level, Set<Equipment> eq) {
    final maxDiff = level.index + 1;
    var s = 0;
    if (e.difficulty > maxDiff) s += 20 * (e.difficulty - maxDiff);
    s += (maxDiff - e.difficulty).abs(); // prefer matching difficulty
    if (!e.isLoaded && eq.isNotEmpty) s += 3; // loadable exercises progress more precisely
    return s;
  }

  Exercise? pick(Slot slot, Set<Equipment> eq, Set<Injury> inj, Level level, {Set<String> exclude = const {}}) {
    final c = all
        .where(
          (e) =>
              e.pattern == slot.pattern &&
              (slot.muscle == null || e.primary.contains(slot.muscle)) &&
              !exclude.contains(e.id) &&
              usable(e, eq, inj),
        )
        .toList();
    if (c.isEmpty) return null;
    c.sort((a, b) => _score(a, level, eq).compareTo(_score(b, level, eq)));
    return c.first;
  }

  Exercise? pickForMuscle(Muscle m, Set<Equipment> eq, Set<Injury> inj, Level level, {Set<String> exclude = const {}}) {
    final c = all.where((e) => e.primary.contains(m) && !exclude.contains(e.id) && usable(e, eq, inj)).toList();
    if (c.isEmpty) return null;
    c.sort((a, b) {
      final ia = a.isCompound ? 1 : 0, ib = b.isCompound ? 1 : 0; // prefer isolation for "focus" add-ons
      final r = ia.compareTo(ib);
      return r != 0 ? r : _score(a, level, eq).compareTo(_score(b, level, eq));
    });
    return c.first;
  }

  /// Like [pickForMuscle], but when nothing usable trains [m] as a main muscle (e.g. biceps
  /// with no equipment) it settles for an exercise that trains it as a helper muscle.
  Exercise? pickForMuscleOrHelper(Muscle m, Set<Equipment> eq, Set<Injury> inj, Level level, {Set<String> exclude = const {}}) {
    final main = pickForMuscle(m, eq, inj, level, exclude: exclude);
    if (main != null) return main;
    final c = all.where((e) => e.secondary.contains(m) && !exclude.contains(e.id) && usable(e, eq, inj)).toList()
      ..sort((a, b) => _score(a, level, eq).compareTo(_score(b, level, eq)));
    return c.isEmpty ? null : c.first;
  }

  List<Exercise> alternativesFor(Exercise ex, Set<Equipment> eq, Set<Injury> inj) =>
      all.where((e) => e.id != ex.id && e.pattern == ex.pattern && e.primary.any(ex.primary.contains) && usable(e, eq, inj)).toList()
        ..sort((a, b) => a.difficulty.compareTo(b.difficulty));

  Exercise? harderVariant(Exercise ex, Set<Equipment> eq, Set<Injury> inj) {
    final alts = alternativesFor(ex, eq, inj).where((e) => e.difficulty > ex.difficulty || (e.isLoaded && !ex.isLoaded)).toList();
    return alts.isEmpty ? null : alts.first;
  }
}
