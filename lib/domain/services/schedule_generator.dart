import 'dart:math';

import '../entities/enums.dart';
import '../entities/exercise.dart';
import '../entities/plan.dart';
import '../entities/user_profile.dart';
import 'exercise_catalog.dart';
import 'nutrition_calculator.dart';

class ScheduleResult {
  final WeeklyPlan plan;
  final List<String> notes;
  final List<String> warnings;
  const ScheduleResult(this.plan, this.notes, this.warnings);
}

/// Builds a weekly plan that fits the user's life: busy days, sports, duration, equipment, injuries.
class ScheduleGenerator {
  final ExerciseCatalog catalog;
  ScheduleGenerator(this.catalog);

  static const _s = MovementPattern.squat, _h = MovementPattern.hinge, _l = MovementPattern.lunge;
  static const _ph = MovementPattern.pushH, _pv = MovementPattern.pushV, _rh = MovementPattern.pullH, _rv = MovementPattern.pullV;
  static const _c = MovementPattern.core, _a = MovementPattern.arms, _si = MovementPattern.shoulderIso;
  static const _li = MovementPattern.legIso, _cv = MovementPattern.calves;

  static const Map<SessionType, List<Slot>> templates = {
    SessionType.fullBodyA: [
      (pattern: _s, muscle: null),
      (pattern: _ph, muscle: null),
      (pattern: _rv, muscle: null),
      (pattern: _c, muscle: null),
      (pattern: _si, muscle: null),
      (pattern: _a, muscle: Muscle.biceps),
      (pattern: _cv, muscle: null),
    ],
    SessionType.fullBodyB: [
      (pattern: _h, muscle: null),
      (pattern: _pv, muscle: null),
      (pattern: _rh, muscle: null),
      (pattern: _l, muscle: null),
      (pattern: _c, muscle: null),
      (pattern: _a, muscle: Muscle.triceps),
      (pattern: _li, muscle: null),
    ],
    SessionType.fullBodyC: [
      (pattern: _s, muscle: null),
      (pattern: _ph, muscle: null),
      (pattern: _rh, muscle: null),
      (pattern: _a, muscle: Muscle.biceps),
      (pattern: _a, muscle: Muscle.triceps),
      (pattern: _c, muscle: null),
      (pattern: _cv, muscle: null),
    ],
    SessionType.upper: [
      (pattern: _ph, muscle: null),
      (pattern: _rv, muscle: null),
      (pattern: _pv, muscle: null),
      (pattern: _rh, muscle: null),
      (pattern: _si, muscle: null),
      (pattern: _a, muscle: Muscle.biceps),
      (pattern: _a, muscle: Muscle.triceps),
    ],
    SessionType.lower: [
      (pattern: _s, muscle: null),
      (pattern: _h, muscle: null),
      (pattern: _l, muscle: null),
      (pattern: _li, muscle: null),
      (pattern: _cv, muscle: null),
      (pattern: _c, muscle: null),
    ],
    SessionType.push: [
      (pattern: _ph, muscle: null),
      (pattern: _pv, muscle: null),
      (pattern: _ph, muscle: null),
      (pattern: _si, muscle: null),
      (pattern: _a, muscle: Muscle.triceps),
      (pattern: _c, muscle: null),
    ],
    SessionType.pull: [
      (pattern: _rv, muscle: null),
      (pattern: _rh, muscle: null),
      (pattern: _rh, muscle: null),
      (pattern: _si, muscle: null),
      (pattern: _a, muscle: Muscle.biceps),
      (pattern: _c, muscle: null),
    ],
    SessionType.legs: [
      (pattern: _s, muscle: null),
      (pattern: _h, muscle: null),
      (pattern: _l, muscle: null),
      (pattern: _li, muscle: null),
      (pattern: _cv, muscle: null),
      (pattern: _c, muscle: null),
    ],
  };

  static List<SessionType> splitFor(int n, [Level level = Level.beginner]) => switch (n) {
    <= 1 => [SessionType.fullBodyA],
    2 => [SessionType.fullBodyA, SessionType.fullBodyB],
    3 when level == Level.advanced => [SessionType.push, SessionType.pull, SessionType.legs],
    3 => [SessionType.fullBodyA, SessionType.fullBodyB, SessionType.fullBodyC],
    4 => [SessionType.upper, SessionType.lower, SessionType.upper, SessionType.lower],
    5 => [SessionType.upper, SessionType.lower, SessionType.push, SessionType.pull, SessionType.legs],
    _ => [SessionType.push, SessionType.pull, SessionType.legs, SessionType.push, SessionType.pull, SessionType.legs],
  };

  ScheduleResult generate(UserProfile p) {
    final available = Weekdays.order.where((d) => !p.busyDays.contains(d)).toList();
    final warnings = <String>[];
    var n = min(p.daysPerWeek, 6);
    if (available.length < n) {
      n = available.length;
      warnings.add('أيامك المتاحة أقل من العدد الذي اخترته، فبنينا الجدول على $n أيام.');
    }
    final now = DateTime.now();
    if (n == 0) {
      return ScheduleResult(WeeklyPlan(days: const {}, createdAt: now, lastDeloadOrStart: now), const [], [
        'لا توجد أيام متاحة للتمرين. قلّل الأيام المشغولة.',
      ]);
    }
    final types = splitFor(n, p.level);
    final assignment = bestAssignment(available, types, p.sports);
    final days = <int, PlannedSession>{};
    final notes = <String>[_splitNote(n, p.level), goalNote(p)];
    for (final e in assignment.entries) {
      final session = buildSession(e.value, p, avoid: avoidFor(e.key, p.sports));
      days[e.key] = session;
      if (session.eased.isNotEmpty) notes.add(_easeNote(e.key, session.eased, p.sports));
    }
    notes.addAll(_restNotes(days, p.sports));
    if (p.focus.isNotEmpty) {
      notes.add('زدنا جولة على تمارين ${p.focus.map((m) => m.label).join('، ')} لأنك اخترت تركز عليها.');
    }
    if ((p.goal == Goal.fatLoss || p.goal == Goal.recomp) && NutritionCalculator.isUnderweight(p)) {
      notes.add('وزنك أقل من الطبيعي لطولك، فما حطينا عجز في السعرات وخلّيناها على احتياجك. ننصحك تستشير طبيب أو أخصائي تغذية قبل ما تحاول تنزل وزن.');
    }
    if (p.age >= 50) notes.add('إحماء 12 دقيقة وراحة أطول شوي بين الجولات، عشان مفاصلك وعضلاتك تتجهز صح.');
    if (p.level == Level.beginner && n >= 5) {
      notes.add('للمبتدئ، 3 إلى 4 أيام كافية للتقدم. يمكنك تقليل الأيام في أي وقت.');
    }
    notes.addAll(coverageGaps(p));
    final plan = WeeklyPlan(days: days, createdAt: now, lastDeloadOrStart: now, notes: notes);
    return ScheduleResult(plan, notes, warnings);
  }

  /// One line that tells the user how the goal shapes the plan.
  static String goalNote(UserProfile p) => switch (p.goal) {
    Goal.fatLoss =>
      'هدفك خسارة الدهون: أوزان متوسطة لثقيلة (8–12 عدة) عشان تحافظ على عضلك، وراحة أقصر، و15 دقيقة كارديو خفيف اختياري آخر الحصة. وهدف خطواتك اليومي ${stepsTarget(p.goal)} خطوة.',
    Goal.fitness =>
      'هدفك اللياقة: عدات أعلى وراحة أقصر، ودائرة لياقة 8 دقائق اختيارية آخر الحصة ترفع نبضك. وهدف خطواتك اليومي ${stepsTarget(p.goal)} خطوة.',
    Goal.strength => p.level == Level.beginner
        ? 'هدفك القوة: عدات قليلة (5–8) بأوزان أثقل وراحة أطول بين الجولات.'
        : 'هدفك القوة: عدات قليلة (5–8) بأوزان أثقل، وراحة أطول، وجولة زيادة على التمارين الأساسية.',
    Goal.recomp =>
      'هدفك تنشيف وبناء عضل: عجز بسيط في السعرات (حوالي 10%) وبروتين عالي، مع تمارين تضخيم (8–12 عدة) وزيادة تدريجية في الأوزان. وزنك بينزل ببطء، بس شكلك بيتغير أوضح. وهدف خطواتك اليومي ${stepsTarget(p.goal)} خطوة.',
    Goal.muscle => 'هدفك بناء العضل: 8–12 عدة لأغلب التمارين، وهو أفضل نطاق للتضخيم، مع زيادة تدريجية في الأوزان.',
  };

  /// Daily steps target (null = no specific target for this goal).
  static int? stepsTarget(Goal g) => switch (g) {
    Goal.fatLoss => 9000,
    Goal.fitness => 8000,
    Goal.recomp => 8000,
    _ => null,
  };

  /// Areas to keep light on [day]: those used by a sport on the same day or the day after.
  static Set<BodyArea> avoidFor(int day, List<SportActivity> sports) => {
    for (final s in sports)
      if (!s.light && (s.weekday == day || s.weekday == Weekdays.next(day))) ...s.areas,
  };

  String _easeNote(int day, Set<BodyArea> eased, List<SportActivity> sports) {
    final same = {for (final s in sports) if (!s.light && s.weekday == day && s.areas.any(eased.contains)) s.name};
    final next = {for (final s in sports) if (!s.light && s.weekday == Weekdays.next(day) && s.areas.any(eased.contains)) s.name};
    final why = [
      if (next.isNotEmpty) 'عندك ${next.join(' و')} يوم ${Weekdays.name(Weekdays.next(day))}',
      if (same.isNotEmpty) 'عندك ${same.join(' و')} في نفس اليوم',
    ].join('، و');
    return 'خففنا تمارين ${BodyAreaL.join(eased)} يوم ${Weekdays.name(day)} لأن $why.';
  }

  List<String> _restNotes(Map<int, PlannedSession> days, List<SportActivity> sports) {
    final out = <String>[];
    final seen = <String>{};
    for (final s in sports.where((s) => !s.light)) {
      final before = Weekdays.prev(s.weekday);
      if (days.containsKey(before) || !seen.add('${s.name}$before')) continue;
      out.add('خلّينا يوم ${Weekdays.name(before)} راحة عشان تكون جاهز لـ${s.name} يوم ${Weekdays.name(s.weekday)}.');
    }
    return out;
  }

  // ── Day assignment: exhaustive search (≤ 35 combos × ≤ 720 perms) with a fatigue cost model ──

  static Map<int, SessionType> bestAssignment(List<int> available, List<SessionType> types, List<SportActivity> sports) {
    Map<int, SessionType>? best;
    var bestCost = 1 << 30;
    final perms = _uniquePerms(types).toList();
    for (final combo in _combos(available, types.length)) {
      for (final perm in perms) {
        final a = {for (var i = 0; i < combo.length; i++) combo[i]: perm[i]};
        final c = cost(a, sports);
        if (c < bestCost) {
          bestCost = c;
          best = a;
        }
      }
    }
    return best ?? {};
  }

  /// Main body area worked by a template slot.
  static BodyArea areaOfSlot(Slot slot) => slot.muscle?.area ?? areaOfPattern(slot.pattern);

  static BodyArea areaOfPattern(MovementPattern pattern) => switch (pattern) {
      MovementPattern.squat || MovementPattern.hinge || MovementPattern.lunge || MovementPattern.legIso || MovementPattern.calves =>
        BodyArea.legs,
      MovementPattern.pushH => BodyArea.chest,
      MovementPattern.pushV || MovementPattern.shoulderIso => BodyArea.shoulders,
      MovementPattern.pullH || MovementPattern.pullV => BodyArea.back,
      MovementPattern.core => BodyArea.core,
      MovementPattern.arms => BodyArea.arms,
    };

  /// An exercise loads its main muscle's area and its movement's area (a deadlift = back + legs).
  static Set<BodyArea> areasOf(Exercise e) => {e.primary.first.area, areaOfPattern(e.pattern)};

  static final Map<SessionType, Map<BodyArea, double>> _loads = {
    for (final e in templates.entries) e.key: _loadOf(e.value),
  };

  static Map<BodyArea, double> _loadOf(List<Slot> slots) {
    final m = <BodyArea, double>{};
    void add(BodyArea a, double v) => m[a] = (m[a] ?? 0) + v;
    for (final s in slots) {
      add(areaOfSlot(s), s.pattern == MovementPattern.calves ? .5 : 1);
      if (s.muscle != null) continue;
      // Presses and pulls also tire the arms; flat presses the front shoulders.
      if (s.pattern == MovementPattern.pushH) {
        add(BodyArea.arms, .5);
        add(BodyArea.shoulders, .5);
      } else if (s.pattern == MovementPattern.pushV || s.pattern == MovementPattern.pullH || s.pattern == MovementPattern.pullV) {
        add(BodyArea.arms, .5);
      }
    }
    return m;
  }

  /// How hard a session type works the given areas (sum of slot weights).
  static double areaLoad(SessionType t, Set<BodyArea> areas) => areas.fold(0.0, (a, x) => a + (_loads[t]?[x] ?? 0));

  static int cost(Map<int, SessionType> a, List<SportActivity> sports) {
    var c = 0.0;
    for (final s in sports) {
      final same = a[s.weekday];
      if (s.light) {
        if (same != null) c += 4;
        continue;
      }
      if (same != null) c += 8 + 10 * areaLoad(same, s.areas);
      final before = a[Weekdays.prev(s.weekday)];
      if (before != null) c += 18 * areaLoad(before, s.areas);
      final after = a[Weekdays.next(s.weekday)];
      if (after != null) c += 4 * areaLoad(after, s.areas);
    }
    for (final e in a.entries) {
      final nx = a[Weekdays.next(e.key)];
      if (nx == null) continue;
      c += 3;
      if (e.value.legLoad > 0 && nx.legLoad > 0) c += 20;
      if (e.value == nx) c += 15;
      if (a[Weekdays.next(Weekdays.next(e.key))] != null) c += 6;
    }
    // Same session type only two days apart (e.g. lower Sat + lower Mon) → poorer alternation.
    for (final e in a.entries) {
      final two = a[Weekdays.next(Weekdays.next(e.key))];
      if (two == e.value) c += 10;
    }
    return c.round();
  }

  static Iterable<List<int>> _combos(List<int> items, int k, [int start = 0, List<int> acc = const []]) sync* {
    if (acc.length == k) {
      yield acc;
      return;
    }
    for (var i = start; i < items.length; i++) {
      yield* _combos(items, k, i + 1, [...acc, items[i]]);
    }
  }

  static Iterable<List<SessionType>> _uniquePerms(List<SessionType> items) sync* {
    final seen = <String>{};
    for (final p in _perms(items)) {
      if (seen.add(p.map((e) => e.index).join(','))) yield p;
    }
  }

  static Iterable<List<T>> _perms<T>(List<T> items) sync* {
    if (items.length <= 1) {
      yield items;
      return;
    }
    for (var i = 0; i < items.length; i++) {
      final rest = [...items]..removeAt(i);
      for (final p in _perms(rest)) {
        yield [items[i], ...p];
      }
    }
  }

  String _splitNote(int n, Level level) => switch (n) {
    3 when level == Level.advanced => 'قسّمنا أسبوعك دفع وسحب وأرجل لأن مستواك متقدم.',
    <= 3 => '«جسم كامل» يعني الحصة فيها تمارين لكل الجسم. كل حصة تركز على عضلات مختلفة عشان ما تكرر نفس التمارين، وكل عضلة تتمرن أكثر من مرة أسبوعيًا.',
    4 => 'قسّمنا الأسبوع إلى علوي وسفلي لتتمرن كل عضلة مرتين أسبوعيًا مع راحة كافية.',
    _ => 'قسّمنا الأسبوع حسب حركات الدفع والسحب والأرجل لتوزيع الجهد على $n أيام.',
  };

  // ── Session building ──

  int maxExercises(int minutes) => ((minutes - 8) / 8).floor().clamp(3, 7);

  static const _isolation = {
    MovementPattern.arms,
    MovementPattern.shoulderIso,
    MovementPattern.legIso,
    MovementPattern.calves,
    MovementPattern.core,
  };

  /// Fill-ins when easing removed too much: only areas not being kept fresh are used.
  static const List<Slot> _fillers = [
    (pattern: MovementPattern.pushH, muscle: null),
    (pattern: MovementPattern.pullH, muscle: null),
    (pattern: MovementPattern.pullV, muscle: null),
    (pattern: MovementPattern.pushV, muscle: null),
    (pattern: MovementPattern.hinge, muscle: null),
    (pattern: MovementPattern.core, muscle: null),
  ];

  /// [avoid]: body areas a sport needs fresh on this day. Their isolation work is dropped
  /// and their compound lifts get one set less.
  PlannedSession buildSession(SessionType type, UserProfile p, {Set<BodyArea> avoid = const {}}) {
    final eq = p.availableEquipment;
    final maxEx = maxExercises(p.sessionMinutes);
    final chosen = <Exercise>[];
    final eased = <BodyArea>{};
    final exclude = <String>{};
    for (final slot in templates[type]!) {
      if (chosen.length >= maxEx) break;
      final area = areaOfSlot(slot);
      if (avoid.contains(area) && _isolation.contains(slot.pattern)) {
        eased.add(area);
        continue;
      }
      final ex = catalog.pick(slot, eq, p.injuries, p.level, exclude: exclude);
      if (ex != null) {
        chosen.add(ex);
        exclude.add(ex.id);
      }
    }
    final minEx = min(maxEx, 4);
    for (final slot in _fillers) {
      if (chosen.length >= minEx || avoid.isEmpty) break;
      if (avoid.contains(areaOfSlot(slot)) || !type.muscles.any((m) => m.area == areaOfSlot(slot))) continue;
      final ex = catalog.pick(slot, eq, p.injuries, p.level, exclude: exclude);
      if (ex != null && !chosen.any((c) => c.pattern == ex.pattern)) {
        chosen.add(ex);
        exclude.add(ex.id);
      }
    }
    // Focus muscles: add a dedicated exercise when the session has room or none covers it yet.
    for (final m in p.focus) {
      if (!type.muscles.contains(m) || avoid.contains(m.area)) continue;
      final covered = chosen.any((e) => e.primary.contains(m));
      if (covered && chosen.length >= maxEx) continue;
      if (chosen.length > maxEx) break;
      final ex = catalog.pickForMuscle(m, eq, p.injuries, p.level, exclude: exclude);
      if (ex != null) {
        chosen.add(ex);
        exclude.add(ex.id);
      }
    }
    // Safety net: very limited equipment plus injuries can leave a session almost empty.
    // Fill it with whatever safe exercises exist for this session's muscles, then the core.
    if (chosen.length < min(maxEx, 3)) {
      for (final m in [...type.muscles, Muscle.core, Muscle.glutes, Muscle.back, Muscle.chest, Muscle.quads]) {
        if (chosen.length >= min(maxEx, 3)) break;
        if (avoid.contains(m.area) && chosen.isNotEmpty) continue;
        final ex = catalog.pickForMuscle(m, eq, p.injuries, p.level, exclude: exclude);
        if (ex != null) {
          chosen.add(ex);
          exclude.add(ex.id);
        }
      }
    }
    final planned = <PlannedExercise>[];
    for (final e in chosen) {
      final hit = areasOf(e).intersection(avoid);
      eased.addAll(hit);
      planned.add(prescribe(e, p, ease: hit.isNotEmpty));
    }
    final warmup = warmupFor(p);
    return PlannedSession(
      type: type,
      exercises: planned,
      estMinutes: estimateMinutes(planned, warmup),
      finisher: finisherFor(p.goal),
      warmupMin: warmup,
      eased: eased,
    );
  }

  /// A session the user designed by picking muscles. One exercise per muscle first, then a
  /// second one for the big muscles while the session length allows. Compounds go first.
  PlannedSession buildCustomSession(Set<Muscle> muscles, UserProfile p, {Set<BodyArea> avoid = const {}}) {
    const order = [
      Muscle.chest, Muscle.back, Muscle.quads, Muscle.hamstrings, Muscle.glutes,
      Muscle.shoulders, Muscle.biceps, Muscle.triceps, Muscle.calves, Muscle.core,
    ];
    const big = {Muscle.chest, Muscle.back, Muscle.quads, Muscle.hamstrings, Muscle.glutes, Muscle.shoulders};
    final picked = order.where(muscles.contains).toList();
    final eq = p.availableEquipment;
    final maxEx = max(maxExercises(p.sessionMinutes), picked.length);
    final chosen = <Exercise>[];
    final exclude = <String>{};
    void add(Muscle m) {
      final ex = catalog.pickForMuscleOrHelper(m, eq, p.injuries, p.level, exclude: exclude);
      if (ex != null) {
        chosen.add(ex);
        exclude.add(ex.id);
      }
    }

    for (final m in picked) {
      add(m);
    }
    for (final m in picked.where(big.contains)) {
      if (chosen.length >= maxEx) break;
      add(m);
    }
    chosen.sort((a, b) => (b.isCompound ? 1 : 0) - (a.isCompound ? 1 : 0));
    final eased = <BodyArea>{};
    final planned = <PlannedExercise>[];
    for (final e in chosen) {
      final hit = areasOf(e).intersection(avoid);
      eased.addAll(hit);
      planned.add(prescribe(e, p, ease: hit.isNotEmpty));
    }
    final warmup = warmupFor(p);
    return PlannedSession(
      type: SessionType.custom,
      exercises: planned,
      estMinutes: estimateMinutes(planned, warmup),
      finisher: finisherFor(p.goal),
      warmupMin: warmup,
      eased: eased,
      muscles: muscles,
    );
  }

  /// The muscles a session works (the user's pick, or the main muscle of each exercise).
  Set<Muscle> musclesOf(PlannedSession s) => s.isCustom
      ? s.muscles
      : {for (final pe in s.exercises) if (catalog.byId(pe.exerciseId) case final x?) x.primary.first};

  static Finisher? finisherFor(Goal g) => switch (g) {
    Goal.fatLoss => Finisher.cardio,
    Goal.fitness => Finisher.circuit,
    _ => null,
  };

  static int warmupFor(UserProfile p) => p.age >= 50 ? 12 : 8;

  /// Movement patterns the user's equipment can't cover (e.g. pulling with no equipment).
  List<String> coverageGaps(UserProfile p) {
    final eq = p.availableEquipment;
    final gaps = <String>[];
    bool can(MovementPattern m) => catalog.all.any((e) => e.pattern == m && catalog.usable(e, eq, p.injuries));
    if (!can(MovementPattern.pullH) && !can(MovementPattern.pullV)) {
      gaps.add('لا يوجد تمرين سحب للظهر بمعداتك الحالية. حزام مقاومة أو عقلة سيكمل جدولك.');
    }
    if (!can(MovementPattern.hinge)) gaps.add('لا يوجد تمرين مناسب للفخذ الخلفي حاليًا بسبب القيود المختارة.');
    return gaps;
  }

  /// Sets, reps and rest for one exercise. Goal → reps and rest; level → sets;
  /// strength → +1 set on compounds; focus muscle → +1 set; sport easing → −1 set; age 50+ → more rest.
  static PlannedExercise prescribe(Exercise e, UserProfile p, {bool ease = false}) {
    final older = p.age >= 50;
    final focus = e.primary.any(p.focus.contains);
    if (e.timed) {
      final sets = (3 + (focus ? 1 : 0) - (ease ? 1 : 0)).clamp(2, 4);
      return PlannedExercise(exerciseId: e.id, sets: sets, repMin: 20, repMax: 40, restSec: older ? 60 : 45);
    }
    final compound = e.isCompound;
    var (repMin, repMax, rest) = switch (p.goal) {
      Goal.strength => compound ? (5, 8, 150) : (8, 12, 90),
      Goal.muscle => compound ? (8, 12, 90) : (10, 15, 60),
      Goal.fatLoss => compound ? (8, 12, 75) : (12, 15, 45),
      Goal.fitness => compound ? (10, 15, 60) : (12, 15, 45),
      Goal.recomp => compound ? (8, 12, 90) : (10, 15, 60),
    };
    if (p.goal == Goal.strength && compound && p.age < 18) (repMin, repMax) = (6, 10);
    if (!e.isLoaded) {
      (repMin, repMax) = p.level == Level.beginner ? (6, 12) : (8, 15);
      rest = p.goal == Goal.fitness || p.goal == Goal.fatLoss ? 45 : 60;
    }
    if (older) rest += compound ? 30 : 15;
    var sets = switch (p.level) {
      Level.beginner => compound ? 3 : 2,
      Level.advanced => compound ? 4 : 3,
      _ => 3,
    };
    if (p.goal == Goal.strength && compound && e.isLoaded && p.level != Level.beginner) sets++;
    if (focus) sets++;
    if (ease) sets--;
    return PlannedExercise(exerciseId: e.id, sets: sets.clamp(2, 5), repMin: repMin, repMax: repMax, restSec: rest);
  }

  static int estimateMinutes(List<PlannedExercise> list, [int warmup = 8]) {
    // warm-up + ~45 s per set + rest + ~1 min setup per exercise
    final sec = list.fold<int>(0, (a, e) => a + e.sets * (45 + e.restSec) + 60);
    return ((warmup + sec / 60) / 5).round() * 5;
  }

  /// Move/swap a session between days (user edit). Returns the new plan.
  static WeeklyPlan moveSession(WeeklyPlan plan, int from, int to) {
    final days = Map<int, PlannedSession>.from(plan.days);
    final a = days.remove(from);
    final b = days.remove(to);
    if (a != null) days[to] = a;
    if (b != null) days[from] = b;
    return plan.copyWith(days: days);
  }

  /// Swaps one exercise between two days (user edit). Each day keeps its own session type.
  static WeeklyPlan swapExercisesBetweenDays(WeeklyPlan plan, int dayA, int idxA, int dayB, int idxB) {
    final a = plan.days[dayA], b = plan.days[dayB];
    if (a == null || b == null || idxA >= a.exercises.length || idxB >= b.exercises.length) return plan;
    final la = [...a.exercises], lb = [...b.exercises];
    final x = la[idxA];
    la[idxA] = lb[idxB];
    lb[idxB] = x;
    return plan.copyWith(days: {...plan.days, dayA: _withExercises(a, la), dayB: _withExercises(b, lb)});
  }

  static WeeklyPlan removeExercise(WeeklyPlan plan, int day, int idx) {
    final s = plan.days[day];
    if (s == null || s.exercises.length <= 1 || idx >= s.exercises.length) return plan;
    return plan.copyWith(days: {...plan.days, day: _withExercises(s, [...s.exercises]..removeAt(idx))});
  }

  static WeeklyPlan addExercise(WeeklyPlan plan, int day, PlannedExercise pe) {
    final s = plan.days[day];
    if (s == null || s.exercises.any((e) => e.exerciseId == pe.exerciseId)) return plan;
    return plan.copyWith(days: {...plan.days, day: _withExercises(s, [...s.exercises, pe])});
  }

  static PlannedSession _withExercises(PlannedSession s, List<PlannedExercise> list) =>
      s.copyWith(exercises: list, estMinutes: estimateMinutes(list, s.warmupMin));

  /// Warnings based on the actual exercises (after free edits), not just the session type.
  List<String> validatePlan(WeeklyPlan plan, List<SportActivity> sports) {
    // Areas of [areas] that a session works hard (2+ exercises on them, not already eased).
    Set<BodyArea> hard(PlannedSession? s, Set<BodyArea> areas) {
      if (s == null) return const {};
      final hit = <BodyArea>{};
      var count = 0;
      for (final pe in s.exercises) {
        final x = catalog.byId(pe.exerciseId);
        if (x == null) continue;
        final a = areasOf(x).intersection(areas).difference(s.eased);
        if (a.isEmpty) continue;
        count++;
        hit.addAll(a);
      }
      return count >= 2 ? hit : const {};
    }

    Set<Muscle> mains(PlannedSession s) => {
      for (final e in s.exercises)
        if (catalog.byId(e.exerciseId) case final x? when x.primary.first != Muscle.core) x.primary.first,
    };
    final w = <String>[];
    for (final s in sports.where((s) => !s.light && s.areas.isNotEmpty)) {
      final before = Weekdays.prev(s.weekday);
      final hb = hard(plan.days[before], s.areas);
      if (hb.isNotEmpty) w.add('يوم ${Weekdays.name(before)} فيه تمارين ${BodyAreaL.join(hb)} قبل ${s.name} مباشرة؛ ممكن تتعب.');
      final hs = hard(plan.days[s.weekday], s.areas);
      if (hs.isNotEmpty) w.add('يوم ${Weekdays.name(s.weekday)} فيه تمارين ${BodyAreaL.join(hs)} في نفس يوم ${s.name}.');
    }
    for (final e in plan.days.entries) {
      final nx = plan.days[Weekdays.next(e.key)];
      if (nx == null) continue;
      final shared = mains(e.value).intersection(mains(nx));
      if (shared.length >= 2) {
        w.add('نفس العضلات يومي ${Weekdays.name(e.key)} و${Weekdays.name(Weekdays.next(e.key))} (${shared.map((m) => m.label).join('، ')}).');
      }
    }
    return w;
  }
}
