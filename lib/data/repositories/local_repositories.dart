import '../../domain/entities/nutrition.dart';
import '../../domain/entities/plan.dart';
import '../../domain/entities/session_log.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/repositories.dart';
import '../local/local_store.dart';

/// Offline-first: write locally (instant UI), mirror to cloud in the background.
class LocalTrainingRepository implements TrainingRepository {
  final LocalStore store;
  final RemoteSync sync;
  LocalTrainingRepository(this.store, this.sync);

  @override
  UserProfile? loadProfile() {
    final m = store.getMap(Keys.profile);
    return m == null ? null : UserProfile.fromJson(m);
  }

  @override
  Future<void> saveProfile(UserProfile p) async {
    await store.putMap(Keys.profile, p.toJson());
    sync.put('data', 'profile', p.toJson());
  }

  @override
  WeeklyPlan? loadPlan() {
    final m = store.getMap(Keys.plan);
    return m == null ? null : WeeklyPlan.fromJson(m);
  }

  @override
  Future<void> savePlan(WeeklyPlan p) async {
    await store.putMap(Keys.plan, p.toJson());
    sync.put('data', 'plan', p.toJson());
  }

  @override
  Map<String, ExerciseState> loadStates() {
    final m = store.getMap(Keys.states) ?? {};
    return {for (final e in m.entries) e.key: ExerciseState.fromJson(Map<String, dynamic>.from(e.value as Map))};
  }

  @override
  Future<void> saveStates(Map<String, ExerciseState> s) async {
    final json = {for (final e in s.entries) e.key: e.value.toJson()};
    await store.putMap(Keys.states, json);
    sync.put('data', 'states', json);
  }

  @override
  List<SessionLog> loadSessions() =>
      [for (final m in store.getList(Keys.sessions)) SessionLog.fromJson(m)]..sort((a, b) => a.date.compareTo(b.date));

  @override
  Future<void> addSession(SessionLog s) async {
    final list = store.getList(Keys.sessions)..add(s.toJson());
    await store.putList(Keys.sessions, list);
    sync.put('sessions', s.id, s.toJson());
  }

  @override
  Future<void> clearAll() => store.clearUserData();
}

class LocalHealthRepository implements HealthRepository {
  final LocalStore store;
  final RemoteSync sync;
  LocalHealthRepository(this.store, this.sync);

  @override
  List<MealEntry> loadMeals() => [for (final m in store.getList(Keys.meals)) MealEntry.fromJson(m)];

  @override
  Future<void> addMeal(MealEntry m) async {
    await store.putList(Keys.meals, store.getList(Keys.meals)..add(m.toJson()));
    sync.put('meals', m.id, m.toJson());
  }

  @override
  Future<void> deleteMeal(String id) async {
    await store.putList(Keys.meals, store.getList(Keys.meals)..removeWhere((m) => m['id'] == id));
    sync.delete('meals', id);
  }

  @override
  Map<String, int> loadWater() => {for (final e in (store.getMap(Keys.water) ?? {}).entries) e.key: e.value as int};

  @override
  Future<void> setWater(String day, int ml) async {
    final m = store.getMap(Keys.water) ?? {};
    m[day] = ml;
    await store.putMap(Keys.water, m);
    sync.put('daily', day, {'waterMl': ml});
  }

  @override
  Map<String, double> loadBodyWeight() => {
    for (final e in (store.getMap(Keys.bodyWeight) ?? {}).entries) e.key: (e.value as num).toDouble(),
  };

  @override
  Future<void> setBodyWeight(String day, double kg) async {
    final m = store.getMap(Keys.bodyWeight) ?? {};
    m[day] = kg;
    await store.putMap(Keys.bodyWeight, m);
    sync.put('daily', day, {'bodyWeightKg': kg});
  }
}

/// Restores a cloud snapshot into the local store (login on a new device).
class RestoreService {
  static Future<bool> restore(LocalStore store, RemoteSync sync) async {
    final data = await sync.pullAll();
    if (data == null || data['profile'] == null) return false;
    await store.putMap(Keys.profile, Map<String, dynamic>.from(data['profile'] as Map));
    if (data['plan'] != null) await store.putMap(Keys.plan, Map<String, dynamic>.from(data['plan'] as Map));
    if (data['states'] != null) await store.putMap(Keys.states, Map<String, dynamic>.from(data['states'] as Map));
    await store.putList(Keys.sessions, [for (final s in data['sessions'] as List) Map<String, dynamic>.from(s as Map)]);
    await store.putList(Keys.meals, [for (final s in data['meals'] as List) Map<String, dynamic>.from(s as Map)]);
    final water = <String, dynamic>{}, bw = <String, dynamic>{};
    for (final e in Map<String, dynamic>.from(data['daily'] as Map).entries) {
      final v = Map<String, dynamic>.from(e.value as Map);
      if (v['waterMl'] != null) water[e.key] = v['waterMl'];
      if (v['bodyWeightKg'] != null) bw[e.key] = v['bodyWeightKg'];
    }
    await store.putMap(Keys.water, water);
    await store.putMap(Keys.bodyWeight, bw);
    return true;
  }
}
