import 'dart:math';

import '../entities/enums.dart';
import '../entities/exercise.dart';
import '../entities/nutrition.dart';
import '../entities/plan.dart';
import '../entities/session_log.dart';
import '../entities/user_profile.dart';
import 'exercise_catalog.dart';
import 'load_math.dart';

class ProgressionOutcome {
  final ExerciseState state;
  final CoachDecision decision;
  final bool isPr;
  const ProgressionOutcome(this.state, this.decision, this.isPr);
}

/// What the user sees for one exercise today.
class WorkoutItem {
  final Exercise exercise;
  final int sets;
  final int repMin;
  final int repMax;
  final int restSec;
  final double? weightKg;
  final bool estimate;
  final String? note;
  const WorkoutItem({
    required this.exercise,
    required this.sets,
    required this.repMin,
    required this.repMax,
    required this.restSec,
    this.weightKg,
    this.estimate = false,
    this.note,
  });
}

/// The "background coach": deterministic, explainable rules that run on-device for every user.
/// The optional LLM review (Pro) only *suggests*; its output is clamped by these same rules.
class CoachEngine {
  final ExerciseCatalog catalog;
  CoachEngine(this.catalog);

  // ── Initial load estimate (conservative; first session doubles as calibration) ──
  double? initialWeight(Exercise e, UserProfile p) {
    final ratio = e.startRatio;
    if (ratio == null) return null;
    var w = p.weightKg * ratio;
    if (p.sex == Sex.female) w *= 0.65;
    w *= switch (p.level) {
      Level.beginner => 0.8,
      Level.novice => 1.0,
      Level.intermediate => 1.25,
      Level.advanced => 1.5,
    };
    if (p.age >= 50) w *= 0.8;
    if (p.age < 18) w *= 0.8;
    return roundTo(w, e.increment, min: max(e.minLoad, e.increment));
  }

  ExerciseState initialState(Exercise e, UserProfile p) => ExerciseState(exerciseId: e.id, weightKg: initialWeight(e, p));

  // ── Compose today's workout ──
  List<WorkoutItem> compose({
    required PlannedSession session,
    required Map<String, ExerciseState> states,
    required UserProfile profile,
    Readiness? readiness,
    required bool deload,
    required bool isPro,
  }) {
    final out = <WorkoutItem>[];
    for (final pe in session.exercises) {
      final ex = catalog.byId(pe.exerciseId);
      if (ex == null) continue;
      final st = states[ex.id] ?? initialState(ex, profile);
      var sets = pe.sets, rest = pe.restSec;
      var weight = st.weightKg;
      String? note;
      if (!st.calibrated && ex.isLoaded) note = 'وزن تقديري لأول مرة. إذا كان سهلًا جدًا أو صعبًا جدًا عدّله، ورفّاع سيتعلم منك.';
      if (deload) {
        sets = max(2, sets - 1);
        if (weight != null) weight = roundTo(weight * 0.9, ex.increment, min: ex.minLoad);
        note = 'أسبوع تخفيف: حمل أقل ليتعافى جسمك ويعود أقوى.';
      } else if (isPro && readiness != null && readiness.isLow) {
        sets = max(2, sets - 1);
        rest += 30;
        note = 'جاهزيتك اليوم منخفضة، فخففنا عدد المجموعات وزدنا الراحة.';
      }
      out.add(
        WorkoutItem(
          exercise: ex,
          sets: sets,
          repMin: pe.repMin + st.repBonus,
          repMax: pe.repMax + st.repBonus,
          restSec: rest,
          weightKg: weight,
          estimate: !st.calibrated && ex.isLoaded,
          note: note,
        ),
      );
    }
    return out;
  }

  // ── Post-session progression (double progression + calibration + fail/stall handling) ──
  ProgressionOutcome evaluate({
    required Exercise ex,
    required ExerciseState prev,
    required ExerciseLog log,
    required Set<Equipment> eq,
    required Set<Injury> injuries,
  }) {
    final done = log.doneSets;
    if (done.isEmpty) {
      return ProgressionOutcome(
        prev,
        CoachDecision(DecisionKind.keep, '${ex.nameAr}: لم تُسجَّل مجموعات، سنعيده كما هو.', exerciseId: ex.id),
        false,
      );
    }
    final complete = done.length >= log.sets.length;
    final allTop = complete && done.every((s) => s.reps >= log.repMax);
    final anyFail = !complete || done.any((s) => s.reps < log.repMin);
    final effort = log.effort ?? Effort.ok;
    final totalReps = done.fold<int>(0, (a, s) => a + s.reps);
    final base = done.last.weightKg ?? prev.weightKg;
    final e1 = done.map((s) => epley(s.weightKg ?? 0, s.reps)).fold<double>(0, max);
    final bestReps = done.map((s) => s.reps).fold<int>(0, max);
    final isPr = ex.isLoaded ? (prev.bestE1rm > 0 && e1 > prev.bestE1rm + 0.01) : (prev.bestReps > 0 && bestReps > prev.bestReps);

    var s = prev.copyWith(
      weightKg: base,
      calibrated: true,
      bestE1rm: max(prev.bestE1rm, e1),
      bestReps: max(prev.bestReps, bestReps),
      lastTotalReps: totalReps,
    );
    final improved = totalReps > prev.lastTotalReps || (base ?? 0) > (prev.weightKg ?? 0);

    CoachDecision d(DecisionKind k, String m) => CoachDecision(k, m, exerciseId: ex.id);

    // 1) Calibration after the first session with an estimated load.
    if (!prev.calibrated && ex.isLoaded && base != null) {
      if (allTop && effort == Effort.easy) {
        final w = roundTo(base + ex.increment * 2, ex.increment, min: ex.minLoad);
        return ProgressionOutcome(
          s.copyWith(weightKg: w),
          d(DecisionKind.increase, '${ex.nameAr}: كان خفيفًا عليك، المرة القادمة ${fmtKg(w)} كجم.'),
          false,
        );
      }
      if (anyFail && effort == Effort.hard) {
        final w = roundTo(base * 0.85, ex.increment, min: ex.minLoad);
        return ProgressionOutcome(
          s.copyWith(weightKg: w),
          d(DecisionKind.decrease, '${ex.nameAr}: خففنا الوزن إلى ${fmtKg(w)} كجم لتؤدي الحركة بشكل صحيح.'),
          false,
        );
      }
    }

    // 2) Bodyweight / band / timed: progress reps, then a harder variation.
    if (!ex.isLoaded) {
      if (allTop && effort != Effort.hard) {
        if (prev.repBonus >= 6) {
          final harder = catalog.harderVariant(ex, eq, injuries);
          if (harder != null) {
            return ProgressionOutcome(
              s.copyWith(stallCount: 0),
              CoachDecision(DecisionKind.swap, 'أتقنت ${ex.nameAr}! جاهز للانتقال إلى ${harder.nameAr}.', exerciseId: ex.id, proOnly: true),
              isPr,
            );
          }
        }
        return ProgressionOutcome(
          s.copyWith(repBonus: prev.repBonus + 2, stallCount: 0),
          d(DecisionKind.addReps, '${ex.nameAr}: ممتاز، سنرفع هدف العدات قليلًا.'),
          isPr,
        );
      }
      return ProgressionOutcome(
        s.copyWith(stallCount: improved ? 0 : prev.stallCount + 1),
        d(DecisionKind.keep, '${ex.nameAr}: حاول تزيد عدة واحدة في كل مجموعة.'),
        isPr,
      );
    }

    // 3) Loaded exercises: double progression.
    if (allTop && effort != Effort.hard) {
      final w = roundTo((base ?? 0) + ex.increment, ex.increment, min: ex.minLoad);
      return ProgressionOutcome(
        s.copyWith(weightKg: w, failStreak: 0, stallCount: 0),
        d(DecisionKind.increase, '${ex.nameAr}: وصلت لأعلى العدات، الوزن القادم ${fmtKg(w)} كجم.'),
        isPr,
      );
    }
    if (allTop) {
      return ProgressionOutcome(
        s.copyWith(failStreak: 0, stallCount: 0),
        d(DecisionKind.keep, '${ex.nameAr}: أكملت العدات لكنها كانت صعبة؛ ثبّت الوزن حتى يصبح أسهل.'),
        isPr,
      );
    }
    if (anyFail) {
      final fs = prev.failStreak + 1;
      if (fs >= 2 && base != null) {
        final w = roundTo(base * 0.9, ex.increment, min: ex.minLoad);
        return ProgressionOutcome(
          s.copyWith(weightKg: w, failStreak: 0, stallCount: 0),
          d(DecisionKind.decrease, '${ex.nameAr}: خففنا الوزن إلى ${fmtKg(w)} كجم لتبني عليه من جديد.'),
          isPr,
        );
      }
      final stall = improved ? 0 : prev.stallCount + 1;
      return ProgressionOutcome(
        s.copyWith(failStreak: fs, stallCount: stall),
        d(DecisionKind.keep, '${ex.nameAr}: نفس الوزن المرة القادمة، ركّز على الأداء الصحيح.'),
        isPr,
      );
    }
    final stall = improved ? 0 : prev.stallCount + 1;
    s = s.copyWith(failStreak: 0, stallCount: stall);
    if (stall >= 3) {
      final alts = catalog.alternativesFor(ex, eq, injuries);
      if (alts.isNotEmpty) {
        return ProgressionOutcome(
          s,
          CoachDecision(
            DecisionKind.swap,
            '${ex.nameAr} متوقف عن التقدم منذ 3 حصص. نقترح استبداله بـ${alts.first.nameAr}.',
            exerciseId: ex.id,
            proOnly: true,
          ),
          isPr,
        );
      }
    }
    return ProgressionOutcome(s, d(DecisionKind.addReps, '${ex.nameAr}: زِد عدة واحدة في كل مجموعة بنفس الوزن.'), isPr);
  }

  // ── Weekly-level review: deload, adherence, recovery ──
  List<CoachDecision> review({
    required WeeklyPlan plan,
    required List<SessionLog> sessions,
    required Map<String, ExerciseState> states,
    required DateTime now,
  }) {
    final out = <CoachDecision>[];
    final weeksSince = now.difference(plan.lastDeloadOrStart).inDays / 7;
    final stalled = states.values.where((s) => s.stallCount >= 2 || s.failStreak >= 1).length;
    final recent = sessions.where((s) => now.difference(s.date).inDays <= 14).toList();
    final lowReadiness = recent.where((s) => s.readiness?.isLow ?? false).length;

    if (!plan.deloadActive && (weeksSince >= 8 || (weeksSince >= 5 && (stalled >= 3 || lowReadiness >= 3)))) {
      out.add(
        const CoachDecision(DecisionKind.deload, 'جسمك يحتاج أسبوع تخفيف: أوزان أخف ومجموعات أقل لمدة أسبوع، ثم تعود أقوى.', proOnly: true),
      );
    }

    final accountDays = now.difference(plan.createdAt).inDays;
    if (accountDays >= 21 && plan.trainingDays >= 4) {
      final done = sessions.where((s) => now.difference(s.date).inDays <= 21).length;
      final ratio = done / (plan.trainingDays * 3);
      if (ratio < 0.6) {
        out.add(
          CoachDecision(
            DecisionKind.reduceDays,
            'التزمت بـ${(ratio * 100).round()}% من الحصص آخر 3 أسابيع. جدول بـ${plan.trainingDays - 1} أيام قد يناسب حياتك أكثر.',
          ),
        );
      }
    }

    final last3 = [...sessions]..sort((a, b) => b.date.compareTo(a.date));
    if (last3.length >= 3 && last3.take(3).every((s) => s.readiness?.isLow ?? false)) {
      out.add(const CoachDecision(DecisionKind.rest, 'جاهزيتك منخفضة آخر 3 حصص. نم جيدًا واشرب ماء أكثر، وخذ يوم راحة إضافي إذا احتجت.'));
    }
    return out;
  }

  WeeklyPlan startDeload(WeeklyPlan plan, DateTime now) =>
      plan.copyWith(deloadUntil: now.add(const Duration(days: 7)), lastDeloadOrStart: now);
}
