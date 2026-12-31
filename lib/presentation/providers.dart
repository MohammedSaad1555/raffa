import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../core/services/analytics_service.dart';
import '../core/services/notification_service.dart';
import '../core/services/remote_coach_service.dart';
import '../core/services/subscription_service.dart';
import '../data/content/exercise_data.dart';
import '../data/local/local_store.dart';
import '../data/repositories/local_repositories.dart';
import '../domain/entities/enums.dart';
import '../domain/entities/nutrition.dart';
import '../domain/entities/plan.dart';
import '../domain/entities/session_log.dart';
import '../domain/entities/user_profile.dart';
import '../domain/repositories/repositories.dart';
import '../domain/services/achievement_engine.dart';
import '../domain/services/calorie_adjuster.dart';
import '../domain/services/coach_engine.dart';
import '../domain/services/exercise_catalog.dart';
import '../domain/services/nutrition_calculator.dart';
import '../domain/services/schedule_generator.dart';

// ── Infrastructure (overridden in bootstrap) ──
final localStoreProvider = Provider<LocalStore>((_) => throw UnimplementedError());
final authRepoProvider = Provider<AuthRepository>((_) => throw UnimplementedError());
final remoteSyncProvider = Provider<RemoteSync>((_) => throw UnimplementedError());
final notificationsProvider = Provider<NotificationService>((_) => throw UnimplementedError());
final analyticsProvider = Provider<AnalyticsService>((_) => throw UnimplementedError());
final subscriptionProvider = Provider<SubscriptionService>((_) => throw UnimplementedError());
final remoteCoachProvider = Provider<RemoteCoachService>((_) => throw UnimplementedError());

// ── Domain services ──
final catalogProvider = Provider((_) => ExerciseCatalog(kExercises));
final scheduleGeneratorProvider = Provider((ref) => ScheduleGenerator(ref.watch(catalogProvider)));
final coachProvider = Provider((ref) => CoachEngine(ref.watch(catalogProvider)));
final trainingRepoProvider = Provider<TrainingRepository>(
  (ref) => LocalTrainingRepository(ref.watch(localStoreProvider), ref.watch(remoteSyncProvider)),
);
final healthRepoProvider = Provider<HealthRepository>(
  (ref) => LocalHealthRepository(ref.watch(localStoreProvider), ref.watch(remoteSyncProvider)),
);

// ── Auth & subscription ──
final authStateProvider = StreamProvider<AppUser?>((ref) => ref.watch(authRepoProvider).changes());

final isProStreamProvider = StreamProvider<bool>((ref) async* {
  final s = ref.watch(subscriptionProvider);
  yield s.isPro;
  yield* s.changes;
});
final isProProvider = Provider<bool>((ref) => ref.watch(isProStreamProvider).valueOrNull ?? false);

// ── Settings ──
class AppSettings {
  final bool onboardingSeen;
  final bool workoutReminders;
  final bool waterReminders;
  final int waterInterval;
  final int weightIncreases;
  const AppSettings({
    this.onboardingSeen = false,
    this.workoutReminders = true,
    this.waterReminders = true,
    this.waterInterval = 2,
    this.weightIncreases = 0,
  });

  AppSettings copyWith({bool? onboardingSeen, bool? workoutReminders, bool? waterReminders, int? waterInterval, int? weightIncreases}) =>
      AppSettings(
        onboardingSeen: onboardingSeen ?? this.onboardingSeen,
        workoutReminders: workoutReminders ?? this.workoutReminders,
        waterReminders: waterReminders ?? this.waterReminders,
        waterInterval: waterInterval ?? this.waterInterval,
        weightIncreases: weightIncreases ?? this.weightIncreases,
      );

  Map<String, dynamic> toJson() => {
    'onboardingSeen': onboardingSeen,
    'workoutReminders': workoutReminders,
    'waterReminders': waterReminders,
    'waterInterval': waterInterval,
    'weightIncreases': weightIncreases,
  };
  factory AppSettings.fromJson(Map<String, dynamic> j) => AppSettings(
    onboardingSeen: j['onboardingSeen'] as bool? ?? false,
    workoutReminders: j['workoutReminders'] as bool? ?? true,
    waterReminders: j['waterReminders'] as bool? ?? true,
    waterInterval: j['waterInterval'] as int? ?? 2,
    weightIncreases: j['weightIncreases'] as int? ?? 0,
  );
}

class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    final m = ref.read(localStoreProvider).getMap(Keys.settings);
    return m == null ? const AppSettings() : AppSettings.fromJson(m);
  }

  Future<void> update(AppSettings s) async {
    state = s;
    await ref.read(localStoreProvider).putMap(Keys.settings, s.toJson());
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);

// ── Training state ──
class ProfileNotifier extends Notifier<UserProfile?> {
  @override
  UserProfile? build() => ref.read(trainingRepoProvider).loadProfile();
  Future<void> save(UserProfile p) async {
    await ref.read(trainingRepoProvider).saveProfile(p);
    state = p;
  }

  void reload() => state = ref.read(trainingRepoProvider).loadProfile();
}

final profileProvider = NotifierProvider<ProfileNotifier, UserProfile?>(ProfileNotifier.new);

class PlanNotifier extends Notifier<WeeklyPlan?> {
  @override
  WeeklyPlan? build() => ref.read(trainingRepoProvider).loadPlan();
  Future<void> save(WeeklyPlan p) async {
    await ref.read(trainingRepoProvider).savePlan(p);
    state = p;
  }

  void reload() => state = ref.read(trainingRepoProvider).loadPlan();
}

final planProvider = NotifierProvider<PlanNotifier, WeeklyPlan?>(PlanNotifier.new);

class StatesNotifier extends Notifier<Map<String, ExerciseState>> {
  @override
  Map<String, ExerciseState> build() => ref.read(trainingRepoProvider).loadStates();
  Future<void> save(Map<String, ExerciseState> s) async {
    await ref.read(trainingRepoProvider).saveStates(s);
    state = s;
  }

  void reload() => state = ref.read(trainingRepoProvider).loadStates();
}

final statesProvider = NotifierProvider<StatesNotifier, Map<String, ExerciseState>>(StatesNotifier.new);

class SessionsNotifier extends Notifier<List<SessionLog>> {
  @override
  List<SessionLog> build() => ref.read(trainingRepoProvider).loadSessions();
  Future<void> add(SessionLog s) async {
    await ref.read(trainingRepoProvider).addSession(s);
    state = [...state, s];
  }

  void reload() => state = ref.read(trainingRepoProvider).loadSessions();
}

final sessionsProvider = NotifierProvider<SessionsNotifier, List<SessionLog>>(SessionsNotifier.new);

// ── Health ──
class MealsNotifier extends Notifier<List<MealEntry>> {
  @override
  List<MealEntry> build() => ref.read(healthRepoProvider).loadMeals();
  Future<void> add(MealEntry m) async {
    await ref.read(healthRepoProvider).addMeal(m);
    state = [...state, m];
  }

  Future<void> remove(String id) async {
    await ref.read(healthRepoProvider).deleteMeal(id);
    state = state.where((m) => m.id != id).toList();
  }

  void reload() => state = ref.read(healthRepoProvider).loadMeals();
}

final mealsProvider = NotifierProvider<MealsNotifier, List<MealEntry>>(MealsNotifier.new);

class WaterNotifier extends Notifier<Map<String, int>> {
  @override
  Map<String, int> build() => ref.read(healthRepoProvider).loadWater();
  int today() => state[dayKey(DateTime.now())] ?? 0;
  Future<void> add(int ml) async {
    final k = dayKey(DateTime.now());
    final v = ((state[k] ?? 0) + ml).clamp(0, 10000);
    await ref.read(healthRepoProvider).setWater(k, v);
    state = {...state, k: v};
  }

  void reload() => state = ref.read(healthRepoProvider).loadWater();
}

final waterProvider = NotifierProvider<WaterNotifier, Map<String, int>>(WaterNotifier.new);

class BodyWeightNotifier extends Notifier<Map<String, double>> {
  @override
  Map<String, double> build() => ref.read(healthRepoProvider).loadBodyWeight();
  /// Logs today's weight. Every two weeks this also reviews the trend and may change the
  /// calorie target; the returned text explains what happened (null = nothing to report).
  Future<String?> log(double kg) async {
    final now = DateTime.now();
    final k = dayKey(now);
    await ref.read(healthRepoProvider).setBodyWeight(k, kg);
    state = {...state, k: kg};
    final p = ref.read(profileProvider);
    if (p == null) return null;
    final r = CalorieAdjuster.review(p, state, now);
    await ref.read(profileProvider.notifier).save(
      r == null ? p.copyWith(weightKg: kg) : p.copyWith(weightKg: kg, kcalAdjust: p.kcalAdjust + r.delta, kcalReviewedAt: now),
    );
    if (r != null) ref.read(analyticsProvider).log('kcal_review', {'delta': r.delta, 'goal': p.goal.name});
    return r?.message;
  }

  void reload() => state = ref.read(healthRepoProvider).loadBodyWeight();
}

final bodyWeightProvider = NotifierProvider<BodyWeightNotifier, Map<String, double>>(BodyWeightNotifier.new);

// ── Derived ──
final macroTargetsProvider = Provider<MacroTargets?>((ref) {
  final p = ref.watch(profileProvider);
  final plan = ref.watch(planProvider);
  return p == null ? null : NutritionCalculator.targets(p, trainingDays: plan?.trainingDays);
});

final todaySessionProvider = Provider<PlannedSession?>((ref) => ref.watch(planProvider)?.days[DateTime.now().weekday]);

final doneTodayProvider = Provider<SessionLog?>((ref) {
  final today = dayKey(DateTime.now());
  for (final s in ref.watch(sessionsProvider).reversed) {
    if (dayKey(s.date) == today) return s;
  }
  return null;
});

final waterTargetProvider = Provider<int>((ref) {
  final p = ref.watch(profileProvider);
  if (p == null) return 2500;
  return NutritionCalculator.waterTargetMl(p, trainingDay: ref.watch(todaySessionProvider) != null);
});

final coachDecisionsProvider = Provider<List<CoachDecision>>((ref) {
  final plan = ref.watch(planProvider);
  if (plan == null) return const [];
  return ref
      .watch(coachProvider)
      .review(plan: plan, sessions: ref.watch(sessionsProvider), states: ref.watch(statesProvider), now: DateTime.now());
});

final unlockedProvider = Provider<Set<String>>(
  (ref) => AchievementEngine.unlocked(
    AchievementContext(
      sessions: ref.watch(sessionsProvider),
      waterByDay: ref.watch(waterProvider),
      waterTarget: ref.watch(waterTargetProvider),
      weightIncreases: ref.watch(settingsProvider).weightIncreases,
    ),
  ),
);

final coachReviewProvider = StateProvider<CoachReview?>((ref) {
  final m = ref.read(localStoreProvider).getMap(Keys.coachReview);
  return m == null ? null : CoachReview.fromJson(m);
});

/// Shown once per day on Home when the user dismisses the "ready?" prompt.
final readyPromptDismissedProvider = StateProvider<bool>((_) => false);

// ── Use cases ──
class FinishResult {
  final SessionLog session;
  final List<String> newAchievements;
  const FinishResult(this.session, this.newAchievements);
}

class AppActions {
  final Ref ref;
  AppActions(this.ref);

  Future<void> completeOnboarding() =>
      ref.read(settingsProvider.notifier).update(ref.read(settingsProvider).copyWith(onboardingSeen: true));

  Future<void> saveProfile(UserProfile p) async {
    await ref.read(profileProvider.notifier).save(p);
    ref.read(analyticsProvider).log('setup_completed', {'goal': p.goal.name, 'place': p.place.name, 'days': p.daysPerWeek});
  }

  ScheduleResult generatePlan() => ref.read(scheduleGeneratorProvider).generate(ref.read(profileProvider)!);

  /// Saves the plan, seeds initial loads for new exercises, schedules reminders.
  Future<void> confirmPlan(WeeklyPlan plan) async {
    final profile = ref.read(profileProvider)!;
    final coach = ref.read(coachProvider);
    final catalog = ref.read(catalogProvider);
    final states = Map<String, ExerciseState>.from(ref.read(statesProvider));
    for (final s in plan.days.values) {
      for (final pe in s.exercises) {
        final ex = catalog.byId(pe.exerciseId);
        if (ex != null) states.putIfAbsent(ex.id, () => coach.initialState(ex, profile));
      }
    }
    await ref.read(statesProvider.notifier).save(states);
    await ref.read(planProvider.notifier).save(plan);
    await rescheduleReminders();
    ref.read(analyticsProvider).log('plan_confirmed', {'days': plan.trainingDays});
  }

  Future<void> rescheduleReminders() async {
    final n = ref.read(notificationsProvider);
    final s = ref.read(settingsProvider);
    final plan = ref.read(planProvider);
    final p = ref.read(profileProvider);
    if (plan == null || p == null) return;
    await n.requestPermission();
    if (s.workoutReminders) {
      await n.scheduleWorkouts(plan, p.trainingHour, p.trainingMinute);
    } else {
      await n.cancelWorkouts();
    }
    await n.scheduleWater(enabled: s.waterReminders, intervalHours: s.waterInterval);
  }

  Future<void> swapExercise(String fromId, String toId) async {
    final plan = ref.read(planProvider)!;
    final days = {
      for (final e in plan.days.entries)
        e.key: e.value.copyWith(
          exercises: [for (final pe in e.value.exercises) pe.exerciseId == fromId ? pe.copyWith(exerciseId: toId) : pe],
        ),
    };
    await confirmPlan(plan.copyWith(days: days));
  }

  /// Free plan edits. They never block: they return warnings the UI shows, and the user decides.
  Future<List<String>> editPlan(WeeklyPlan next) async {
    await confirmPlan(next);
    return ref.read(scheduleGeneratorProvider).validatePlan(next, ref.read(profileProvider)?.sports ?? const []);
  }

  Future<List<String>> swapDays(int a, int b) => editPlan(ScheduleGenerator.moveSession(ref.read(planProvider)!, a, b));

  Future<List<String>> swapExercisesBetweenDays(int dayA, int idxA, int dayB, int idxB) =>
      editPlan(ScheduleGenerator.swapExercisesBetweenDays(ref.read(planProvider)!, dayA, idxA, dayB, idxB));

  Future<List<String>> removeFromDay(int day, int idx) => editPlan(ScheduleGenerator.removeExercise(ref.read(planProvider)!, day, idx));

  /// Adds an exercise to a day with sets, reps and rest chosen by the coach for this user.
  Future<List<String>> addToDay(int day, String exerciseId) {
    final ex = ref.read(catalogProvider).byId(exerciseId)!;
    final pe = ScheduleGenerator.prescribe(ex, ref.read(profileProvider)!);
    ref.read(analyticsProvider).log('exercise_added_to_day');
    return editPlan(ScheduleGenerator.addExercise(ref.read(planProvider)!, day, pe));
  }

  /// Makes [day] a rest day.
  Future<List<String>> setRestDay(int day) {
    final plan = ref.read(planProvider)!;
    return editPlan(plan.copyWith(days: {...plan.days}..remove(day)));
  }

  /// Makes [day] a training day with the muscles the user picked.
  Future<List<String>> setCustomDay(int day, Set<Muscle> muscles) {
    final plan = ref.read(planProvider)!;
    return editPlan(plan.copyWith(days: {...plan.days, day: _customSession(day, muscles)}));
  }

  /// Saves a whole week designed by the user: day -> muscles (null = keep that day's session
  /// as it is). Days not in the map are rest days.
  Future<List<String>> setWeek(Map<int, Set<Muscle>?> week) {
    final plan = ref.read(planProvider)!;
    final days = <int, PlannedSession>{
      for (final e in week.entries)
        if (e.value == null && plan.days[e.key] != null)
          e.key: plan.days[e.key]!
        else if (e.value != null && e.value!.isNotEmpty)
          e.key: _customSession(e.key, e.value!),
    };
    ref.read(analyticsProvider).log('week_designed', {'days': days.length});
    return editPlan(plan.copyWith(days: days));
  }

  PlannedSession _customSession(int day, Set<Muscle> muscles) {
    final p = ref.read(profileProvider)!;
    return ref.read(scheduleGeneratorProvider).buildCustomSession(muscles, p, avoid: ScheduleGenerator.avoidFor(day, p.sports));
  }

  Future<void> startDeload() async {
    final plan = ref.read(planProvider)!;
    await ref.read(planProvider.notifier).save(ref.read(coachProvider).startDeload(plan, DateTime.now()));
    ref.read(analyticsProvider).log('deload_started');
  }

  /// Move today's session to tomorrow (used when the user says "not ready").
  Future<bool> postponeToday() async {
    final plan = ref.read(planProvider);
    if (plan == null) return false;
    final today = DateTime.now().weekday;
    final tomorrow = today == 7 ? 1 : today + 1;
    if (!plan.days.containsKey(today)) return false;
    await ref.read(planProvider.notifier).save(ScheduleGenerator.moveSession(plan, today, tomorrow));
    await rescheduleReminders();
    return true;
  }

  Future<FinishResult> finishWorkout({
    required SessionType type,
    required List<ExerciseLog> logs,
    required Readiness? readiness,
    required DateTime startedAt,
  }) async {
    final coach = ref.read(coachProvider);
    final catalog = ref.read(catalogProvider);
    final profile = ref.read(profileProvider)!;
    final isPro = ref.read(isProProvider);
    final before = ref.read(unlockedProvider);
    final states = Map<String, ExerciseState>.from(ref.read(statesProvider));
    final notes = <String>[];
    final prs = <String>[];
    var increases = 0;
    final autoSwaps = <(String, String)>[];

    for (final log in logs) {
      final ex = catalog.byId(log.exerciseId);
      if (ex == null) continue;
      final prev = states[ex.id] ?? coach.initialState(ex, profile);
      final out = coach.evaluate(ex: ex, prev: prev, log: log, eq: profile.availableEquipment, injuries: profile.injuries);
      states[ex.id] = out.state;
      if (out.isPr) prs.add(ex.id);
      if (out.decision.kind == DecisionKind.increase) increases++;
      if (out.decision.kind == DecisionKind.swap && isPro) {
        final alt =
            catalog.harderVariant(ex, profile.availableEquipment, profile.injuries) ??
            catalog.alternativesFor(ex, profile.availableEquipment, profile.injuries).firstOrNull;
        if (alt != null) {
          autoSwaps.add((ex.id, alt.id));
          notes.add('${out.decision.message} (تم الاستبدال تلقائيًا)');
          continue;
        }
      }
      notes.add(out.decision.proOnly && !isPro ? '${out.decision.message} — ميزة Pro' : out.decision.message);
    }

    final session = SessionLog(
      id: const Uuid().v4(),
      date: DateTime.now(),
      type: type,
      durationSec: DateTime.now().difference(startedAt).inSeconds,
      exercises: logs,
      readiness: readiness,
      prs: prs,
      coachNotes: notes,
    );
    await ref.read(statesProvider.notifier).save(states);
    await ref.read(sessionsProvider.notifier).add(session);
    if (increases > 0) {
      final s = ref.read(settingsProvider);
      await ref.read(settingsProvider.notifier).update(s.copyWith(weightIncreases: s.weightIncreases + increases));
    }
    for (final (from, to) in autoSwaps) {
      await swapExercise(from, to);
    }
    final after = ref.read(unlockedProvider);
    ref.read(analyticsProvider).log('workout_completed', {'type': type.name, 'sets': session.completedSets, 'prs': prs.length});
    return FinishResult(session, after.difference(before).toList());
  }

  /// Pro: asks the backend coach for a weekly review using aggregated, non-identifying stats.
  Future<CoachReview> requestWeeklyReview() async {
    final profile = ref.read(profileProvider)!;
    final plan = ref.read(planProvider)!;
    final catalog = ref.read(catalogProvider);
    final now = DateTime.now();
    final recent = ref.read(sessionsProvider).where((s) => now.difference(s.date).inDays <= 28).toList();
    final water = ref.read(waterProvider);
    final target = ref.read(waterTargetProvider);
    final waterDays = List<int>.generate(14, (i) => water[dayKey(now.subtract(Duration(days: i)))] ?? 0);
    final rated = recent.where((s) => s.readiness != null).toList();
    final planIds = <String>{for (final s in plan.days.values) ...s.exercises.map((e) => e.exerciseId)};
    final summary = <String, dynamic>{
      'goal': profile.goal.name,
      'level': profile.level.name,
      'daysPerWeek': plan.trainingDays,
      'sessionsLast28Days': recent.length,
      'avgReadiness': rated.isEmpty ? null : rated.fold<int>(0, (a, s) => a + s.readiness!.score) ~/ rated.length,
      'waterAdherence14d': waterDays.where((int v) => v >= target).length / 14,
      'exercises': [
        for (final id in planIds)
          {
            'id': id,
            'name': catalog.byId(id)?.nameEn,
            'alternatives': [
              for (final a in catalog.alternativesFor(catalog.byId(id)!, profile.availableEquipment, profile.injuries)) a.id,
            ],
            'history': [
              for (final s in recent)
                for (final l in s.exercises.where((l) => l.exerciseId == id))
                  {
                    'w': l.doneSets.isEmpty ? null : l.doneSets.last.weightKg,
                    'reps': l.doneSets.map((x) => x.reps).toList(),
                    'effort': l.effort?.name,
                  },
            ],
          },
      ],
    };
    final raw = await ref.read(remoteCoachProvider).weeklyReview(summary);
    // Guardrails: only allow swaps to valid, safe, available alternatives of exercises in the plan.
    final safe = CoachReview(
      headline: raw.headline,
      insights: raw.insights.take(5).toList(),
      swaps: [
        for (final s in raw.swaps)
          if (planIds.contains(s.exerciseId) &&
              catalog.byId(s.exerciseId) != null &&
              catalog
                  .alternativesFor(catalog.byId(s.exerciseId)!, profile.availableEquipment, profile.injuries)
                  .any((a) => a.id == s.replacementId))
            s,
      ],
      createdAt: raw.createdAt,
    );
    await ref.read(localStoreProvider).putMap(Keys.coachReview, safe.toJson());
    ref.read(coachReviewProvider.notifier).state = safe;
    return safe;
  }

  /// After login on a new device: pull cloud data so setup is never repeated.
  /// Throws when the cloud can't be reached (the caller decides what to show).
  Future<void> restoreIfNeeded() async {
    if (ref.read(profileProvider) != null) return;
    final ok = await RestoreService.restore(ref.read(localStoreProvider), ref.read(remoteSyncProvider));
    if (ok) reloadAll();
  }

  void reloadAll() {
    ref.read(profileProvider.notifier).reload();
    ref.read(planProvider.notifier).reload();
    ref.read(statesProvider.notifier).reload();
    ref.read(sessionsProvider.notifier).reload();
    ref.read(mealsProvider.notifier).reload();
    ref.read(waterProvider.notifier).reload();
    ref.read(bodyWeightProvider.notifier).reload();
  }

  Future<void> signOut() async {
    await ref.read(notificationsProvider).cancelWorkouts();
    await ref.read(notificationsProvider).scheduleWater(enabled: false);
    await ref.read(trainingRepoProvider).clearAll();
    await ref.read(subscriptionProvider).identify(null);
    await ref.read(authRepoProvider).signOut();
    reloadAll();
  }

  Future<void> deleteAccount() async {
    await ref.read(authRepoProvider).deleteAccount(); // Cloud Function purges Firestore data on auth delete
    await signOut();
  }
}

final actionsProvider = Provider((ref) => AppActions(ref));

/// True while a signed-in user's saved data is being pulled from the cloud. The router
/// waits instead of sending them to setup (an existing account never repeats setup).
final restoringProvider = StateProvider<bool>((_) => false);
