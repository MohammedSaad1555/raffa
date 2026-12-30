import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../domain/entities/enums.dart';
import '../../../domain/entities/plan.dart';
import '../../../domain/entities/session_log.dart';
import '../../../domain/services/coach_engine.dart';
import '../../../domain/services/load_math.dart';
import '../../providers.dart';
import '../../widgets/body_parts.dart' show homeEnergyProvider;
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import '../../widgets/session_widgets.dart';

class WorkoutScreen extends ConsumerStatefulWidget {
  const WorkoutScreen({super.key});
  @override
  ConsumerState<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends ConsumerState<WorkoutScreen> {
  // Readiness check-in
  int _sleep = 1, _energy = 1;
  bool _sore = false;
  Readiness? _readiness;

  // Session
  late DateTime _startedAt;
  PlannedSession? _session;
  List<WorkoutItem> _items = [];
  List<List<SetLog>> _sets = [];
  List<Effort?> _effort = [];
  int _idx = 0;
  int? _editing;
  Timer? _ticker;
  int _elapsed = 0;
  int _restLeft = 0;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _energy = ref.read(homeEnergyProvider) ?? 1;
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _start() {
    final session = ref.read(todaySessionProvider) ?? _fallbackSession();
    if (session == null) return;
    _session = session;
    final plan = ref.read(planProvider)!;
    _readiness = Readiness(sleep: _sleep, energy: _energy, sore: _sore);
    _items = ref
        .read(coachProvider)
        .compose(
          session: session,
          states: ref.read(statesProvider),
          profile: ref.read(profileProvider)!,
          readiness: _readiness,
          deload: plan.deloadActive,
          isPro: ref.read(isProProvider),
        );
    _sets = [for (final it in _items) _initialSets(it)];
    _effort = List.filled(_items.length, null);
    _startedAt = DateTime.now();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() {
        _elapsed++;
        if (_restLeft > 0) {
          _restLeft--;
          if (_restLeft == 0) HapticFeedback.heavyImpact();
        }
      });
    });
    ref.read(analyticsProvider).log('workout_started', {'type': session.type.name});
    setState(() {});
  }

  /// Off-day workouts: allow training the next planned session early.
  PlannedSession? _fallbackSession() {
    final plan = ref.read(planProvider);
    if (plan == null || plan.days.isEmpty) return null;
    var d = DateTime.now().weekday;
    for (var i = 0; i < 7; i++) {
      d = Weekdays.next(d);
      if (plan.days[d] != null) return plan.days[d];
    }
    return null;
  }

  List<SetLog> _initialSets(WorkoutItem it) {
    final last = ref.read(sessionsProvider).reversed.expand((s) => s.exercises).where((l) => l.exerciseId == it.exercise.id).firstOrNull;
    final mid = it.repMin + ((it.repMax - it.repMin) / 2).floor();
    return List.generate(it.sets, (i) {
      final prevReps = (last != null && i < last.sets.length && last.sets[i].done) ? last.sets[i].reps : null;
      final reps = (prevReps ?? mid).clamp(it.repMin, it.repMax).toInt();
      return SetLog(reps: reps, weightKg: it.weightKg);
    });
  }

  bool get _anyDone => _sets.any((l) => l.any((s) => s.done));
  bool get _currentComplete => _sets[_idx].every((s) => s.done);

  void _toggleSet(int i) {
    final s = _sets[_idx][i];
    setState(() {
      _sets[_idx][i] = s.copyWith(done: !s.done);
      _editing = null;
      if (!s.done) {
        HapticFeedback.mediumImpact();
        final last = i == _sets[_idx].length - 1;
        _restLeft = last ? 0 : _items[_idx].restSec;
      }
    });
  }

  Future<void> _next() async {
    if (_idx < _items.length - 1) {
      setState(() {
        _idx++;
        _editing = null;
        _restLeft = 0;
      });
    } else {
      await _finish();
    }
  }

  Future<void> _finish() async {
    if (_saving) return;
    final f = _session?.finisher;
    if (f != null && _anyDone) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('باقي: ${f.label}'),
          content: Text(f.detail),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('تخطي اليوم')),
            FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('سويته ✓')),
          ],
        ),
      );
      if (!mounted) return;
    }
    setState(() => _saving = true);
    _ticker?.cancel();
    final logs = [
      for (var i = 0; i < _items.length; i++)
        ExerciseLog(
          exerciseId: _items[i].exercise.id,
          sets: _sets[i],
          repMin: _items[i].repMin,
          repMax: _items[i].repMax,
          effort: _effort[i],
        ),
    ];
    final r = await ref.read(actionsProvider).finishWorkout(type: _session!.type, logs: logs, readiness: _readiness, startedAt: _startedAt);
    if (mounted) context.pushReplacement('/summary/${r.session.id}', extra: r.newAchievements);
  }

  Future<void> _confirmExit() async {
    if (!_anyDone) {
      context.pop();
      return;
    }
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: RC.surface,
        title: const Text('إنهاء التمرين؟'),
        content: const Text('يمكنك حفظ ما أنجزته حتى الآن، وسيستخدمه رفّاع لتعديل تمرينك القادم.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'discard'),
            child: const Text('تجاهل', style: TextStyle(color: RC.danger)),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('متابعة')),
          TextButton(onPressed: () => Navigator.pop(ctx, 'save'), child: const Text('حفظ وإنهاء')),
        ],
      ),
    );
    if (!mounted) return;
    if (choice == 'save') await _finish();
    if (choice == 'discard') context.pop();
  }

  Future<void> _swapCurrent() async {
    final it = _items[_idx];
    final to = await pickAlternative(context, ref, it.exercise.id);
    if (to == null) return;
    final ex = ref.read(catalogProvider).byId(to)!;
    final st = ref.read(statesProvider)[to] ?? ref.read(coachProvider).initialState(ex, ref.read(profileProvider)!);
    setState(() {
      _items[_idx] = WorkoutItem(
        exercise: ex,
        sets: it.sets,
        repMin: it.repMin,
        repMax: it.repMax,
        restSec: it.restSec,
        weightKg: st.weightKg,
        estimate: !st.calibrated && ex.isLoaded,
        note: 'تم الاستبدال لهذا اليوم فقط. للاستبدال الدائم استخدم الجدول.',
      );
      _sets[_idx] = _initialSets(_items[_idx]);
      _effort[_idx] = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty) return _readinessView();
    final it = _items[_idx];
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmExit();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Row(
                  children: [
                    SquareButton(Icons.close, label: 'إغلاق التمرين', onTap: _confirmExit),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            fmtDuration(_elapsed),
                            style: const TextStyle(
                              color: RC.green,
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          Dim('من ${_session?.estMinutes ?? 0} دقيقة', size: 12),
                        ],
                      ),
                    ),
                    SizedBox(width: 44, child: Dim('${_idx + 1}/${_items.length}', align: TextAlign.center)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Row(
                  children: [
                    for (var k = 0; k < _items.length; k++)
                      Expanded(
                        child: Container(
                          height: 4,
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          decoration: BoxDecoration(
                            color: k < _idx || (k == _idx && _currentComplete) ? RC.green : (k == _idx ? RC.greenEdge : RC.surface2),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: ListView(
                    key: ValueKey('${_idx}_${it.exercise.id}'),
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                    children: [
                      Text(it.exercise.nameAr, textAlign: TextAlign.center, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w700)),
                      Dim('${it.sets} مجموعات · ${repsLabel(it.repMin, it.repMax, timed: it.exercise.timed)}${it.exercise.timed ? '' : ' عدة'}', size: 13, align: TextAlign.center),
                      const SizedBox(height: 12),
                      Stack(
                        children: [
                          GestureDetector(
                            onTap: () => context.push('/exercise/${it.exercise.id}'),
                            child: ExerciseMedia(it.exercise, height: 180),
                          ),
                          PositionedDirectional(
                            start: 12,
                            top: 12,
                            child: GestureDetector(
                              onTap: _swapCurrent,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: RC.surface.withOpacity(.9),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: RC.line),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [Icon(Icons.swap_horiz, size: 16), SizedBox(width: 4), Text('بدّل', style: TextStyle(fontSize: 12))],
                                ),
                              ),
                            ),
                          ),
                          PositionedDirectional(
                            end: 12,
                            bottom: 12,
                            child: GestureDetector(
                              onTap: () => context.push('/exercise/${it.exercise.id}'),
                              child: Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(color: RC.green, shape: BoxShape.circle, boxShadow: RC.glow(.5, 16)),
                                child: const Icon(Icons.play_arrow_rounded, color: RC.onGreen, size: 28),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: StatBox(
                              label: 'الوزن',
                              value: it.weightKg != null ? fmtKg(it.weightKg) : 'جسم',
                              unit: it.weightKg != null ? (it.exercise.perHand ? 'كجم لكل يد' : 'كجم') : null,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(child: StatBox(label: 'الراحة', value: '${it.restSec}', unit: 'ثانية')),
                          const SizedBox(width: 10),
                          Expanded(
                            child: StatBox(
                              label: it.exercise.timed ? 'المدة' : 'العدات',
                              value: repsLabel(it.repMin, it.repMax, timed: it.exercise.timed).split(' ').first,
                              unit: it.exercise.timed ? 'ثانية' : 'عدة',
                            ),
                          ),
                        ],
                      ),
                      if (it.note != null) ...[
                        const SizedBox(height: 10),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.auto_awesome, size: 16, color: RC.green),
                            const SizedBox(width: 6),
                            Expanded(child: Dim(it.note!, size: 13)),
                          ],
                        ),
                      ],
                      const SizedBox(height: 14),
                      for (var i = 0; i < _sets[_idx].length; i++) _setRow(i, it),
                      if (_currentComplete) ...[
                        const SizedBox(height: 10),
                        const Text('كيف كان هذا التمرين؟', style: TextStyle(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            for (final e in Effort.values) ...[
                              Expanded(
                                child: Center(
                                  child: Pill(e.label, selected: _effort[_idx] == e, onTap: () => setState(() => _effort[_idx] = e)),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                      const SizedBox(height: 14),
                      RCard(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        child: Row(
                          children: [
                            const IconBox(Icons.track_changes, active: true),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Dim('العضلات المستهدفة', size: 12),
                                  Text(it.exercise.primary.map((m) => m.label).join(' · '), style: const TextStyle(fontWeight: FontWeight.w600)),
                                ],
                              ),
                            ),
                            SquareButton(Icons.info_outline, label: 'شرح التمرين', onTap: () => context.push('/exercise/${it.exercise.id}')),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_restLeft > 0) _restBar(),
              Container(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                decoration: const BoxDecoration(border: Border(top: BorderSide(color: RC.surface2))),
                child: Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: _idx > 0 ? () => setState(() => _idx--) : null,
                        child: const Text('السابق'),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: FilledButton(
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52), shape: const StadiumBorder()),
                        onPressed: _saving ? null : _primaryAction,
                        child: Text(
                          !_currentComplete ? 'تم ✓' : (_idx == _items.length - 1 ? 'إنهاء التمرين' : 'التمرين التالي'),
                        ),
                      ),
                    ),
                    Expanded(
                      child: TextButton(
                        onPressed: _saving ? null : _next,
                        child: Text(_idx == _items.length - 1 ? 'إنهاء' : 'التالي'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Big centre button: completes the next set, then moves on.
  void _primaryAction() {
    if (_currentComplete) {
      _next();
      return;
    }
    final i = _sets[_idx].indexWhere((x) => !x.done);
    if (i >= 0) _toggleSet(i);
  }

  Widget _setRow(int i, WorkoutItem it) {
    final s = _sets[_idx][i];
    final editing = _editing == i;
    final unit = it.exercise.timed ? 'ث' : 'عدة';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: s.done ? RC.greenDeep : RC.surface,
          borderRadius: BorderRadius.circular(RC.rSmall),
          border: Border.all(color: s.done ? RC.green.withOpacity(.6) : RC.line),
        ),
        child: Column(
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(RC.rSmall),
              onTap: s.done ? null : () => setState(() => _editing = editing ? null : i),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
                child: Row(
                  children: [
                    SizedBox(
                      width: 30,
                      child: Text(
                        '${i + 1}',
                        style: const TextStyle(color: RC.dim, fontWeight: FontWeight.w700),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        '${s.reps} $unit${s.weightKg != null ? '  ×  ${fmtKg(s.weightKg)} كجم' : ''}',
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                      ),
                    ),
                    if (!s.done) Icon(editing ? Icons.expand_less : Icons.edit_outlined, color: RC.dim, size: 18),
                    const SizedBox(width: 4),
                    IconButton(
                      onPressed: () => _toggleSet(i),
                      icon: Icon(s.done ? Icons.check_circle : Icons.radio_button_unchecked, color: s.done ? RC.green : RC.dim, size: 30),
                    ),
                  ],
                ),
              ),
            ),
            if (editing && !s.done)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Stepper2(
                      label: it.exercise.timed ? 'ثواني' : 'العدات',
                      value: '${s.reps}',
                      onMinus: () => _setValue(i, reps: (s.reps - (it.exercise.timed ? 5 : 1)).clamp(0, 300)),
                      onPlus: () => _setValue(i, reps: (s.reps + (it.exercise.timed ? 5 : 1)).clamp(0, 300)),
                    ),
                    if (s.weightKg != null)
                      Stepper2(
                        label: 'الوزن (كجم)',
                        value: fmtKg(s.weightKg),
                        onMinus: () => _setValue(i, weight: (s.weightKg! - it.exercise.increment).clamp(0, 500).toDouble()),
                        onPlus: () => _setValue(i, weight: s.weightKg! + it.exercise.increment),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Editing a set also updates the following unfinished sets (what users expect).
  void _setValue(int i, {int? reps, double? weight}) {
    setState(() {
      for (var k = i; k < _sets[_idx].length; k++) {
        final s = _sets[_idx][k];
        if (s.done) continue;
        if (k != i && reps != null) continue;
        _sets[_idx][k] = s.copyWith(reps: reps, weightKg: weight);
      }
    });
  }

  Widget _restBar() => Container(
    margin: const EdgeInsets.symmetric(horizontal: 20),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    decoration: BoxDecoration(color: RC.greenTint, borderRadius: BorderRadius.circular(18), border: Border.all(color: RC.greenEdge)),
    child: Row(
      children: [
        const Icon(Icons.timer_outlined, color: RC.green),
        const SizedBox(width: 10),
        const Text('راحة'),
        const SizedBox(width: 10),
        Text(
          fmtDuration(_restLeft),
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, fontFeatures: [FontFeature.tabularFigures()]),
        ),
        const Spacer(),
        TextButton(onPressed: () => setState(() => _restLeft += 15), child: const Text('+15')),
        TextButton(onPressed: () => setState(() => _restLeft = 0), child: const Text('تخطّ')),
      ],
    ),
  );

  Widget _readinessView() {
    final hasSession = ref.watch(todaySessionProvider) != null || _fallbackSession() != null;
    final isToday = ref.watch(todaySessionProvider) != null;
    Widget q(String title, List<String> opts, int value, ValueChanged<int> on) => Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [for (var i = 0; i < opts.length; i++) Pill(opts[i], selected: value == i, onTap: () => setState(() => on(i)))],
          ),
        ],
      ),
    );
    return Scaffold(
      appBar: AppBar(leading: const CloseButton(), title: const Text('قبل أن نبدأ')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isToday && hasSession)
                const Padding(padding: EdgeInsets.only(bottom: 16), child: Dim('اليوم يوم راحة في جدولك. سنبدأ تمرينك القادم مبكرًا.')),
              q('كيف كان نومك؟', ['أقل من 6 ساعات', '6–8 ساعات', 'أكثر من 8'], _sleep, (v) => _sleep = v),
              q('طاقتك الآن؟', ['منخفضة', 'عادية', 'عالية'], _energy, (v) => _energy = v),
              q('هل تشعر بألم عضلي من تمرين سابق؟', ['لا', 'نعم'], _sore ? 1 : 0, (v) => _sore = v == 1),
              const Spacer(),
              const Dim('إجاباتك تساعد رفّاع على ضبط تمرين اليوم.', size: 13),
              const SizedBox(height: 12),
              FilledButton(onPressed: hasSession ? _start : null, child: const Text('ابدأ')),
            ],
          ),
        ),
      ),
    );
  }
}
