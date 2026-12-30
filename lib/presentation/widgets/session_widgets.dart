import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../domain/entities/enums.dart';
import '../../domain/entities/plan.dart';
import '../../domain/services/load_math.dart';
import '../providers.dart';
import 'brand.dart';
import 'common.dart';

String repsLabel(int min, int max, {bool timed = false}) => timed ? '$min–$max ث' : '$min–$max';

/// Read-only list of a planned session's exercises with today's suggested loads.
class SessionExerciseList extends ConsumerWidget {
  final PlannedSession session;
  final void Function(String exerciseId)? onSwap;
  const SessionExerciseList({super.key, required this.session, this.onSwap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(catalogProvider);
    final states = ref.watch(statesProvider);
    final profile = ref.watch(profileProvider);
    final coach = ref.watch(coachProvider);
    return Column(
      children: [
        for (final pe in session.exercises)
          Builder(
            builder: (context) {
              final ex = catalog.byId(pe.exerciseId);
              if (ex == null) return const SizedBox.shrink();
              final st = states[ex.id] ?? (profile == null ? null : coach.initialState(ex, profile));
              final w = st?.weightKg;
              return ListTile(
                contentPadding: EdgeInsets.zero,
                onTap: () => context.push('/exercise/${ex.id}'),
                title: Text(ex.nameAr, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(
                  '${pe.sets} × ${repsLabel(pe.repMin + (st?.repBonus ?? 0), pe.repMax + (st?.repBonus ?? 0), timed: ex.timed)}'
                  '${w != null ? ' • ${fmtKg(w)} كجم${ex.perHand ? ' لكل يد' : ''}' : ''} • راحة ${pe.restSec} ث',
                  style: const TextStyle(color: RC.dim),
                ),
                trailing: onSwap == null
                    ? const Icon(Icons.chevron_left, color: RC.dim)
                    : IconButton(
                        icon: const Icon(Icons.swap_horiz, color: RC.dim),
                        tooltip: 'استبدال',
                        onPressed: () => onSwap!(ex.id),
                      ),
              );
            },
          ),
      ],
    );
  }
}

/// Bottom sheet listing safe, available alternatives for an exercise.
Future<String?> pickAlternative(BuildContext context, WidgetRef ref, String exerciseId) {
  final catalog = ref.read(catalogProvider);
  final p = ref.read(profileProvider)!;
  final ex = catalog.byId(exerciseId)!;
  final alts = catalog.alternativesFor(ex, p.availableEquipment, p.injuries);
  return showModalBottomSheet<String>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('بدائل ${ex.nameAr}', style: Theme.of(ctx).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (alts.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Dim('لا توجد بدائل مناسبة لمعداتك حاليًا.')),
            for (final a in alts)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(a.nameAr),
                subtitle: Text(
                  '${a.primary.map((m) => m.label).join('، ')} • صعوبة ${a.difficulty}/3',
                  style: const TextStyle(color: RC.dim),
                ),
                onTap: () => Navigator.pop(ctx, a.id),
              ),
          ],
        ),
      ),
    ),
  );
}

/// Week view used by plan review and schedule. Long-press a training day to move it.
class WeekPlanView extends ConsumerWidget {
  final WeeklyPlan plan;
  final void Function(int from) onMove;
  final void Function(String exerciseId)? onSwap;

  /// Saved plan (schedule tab): tapping a day opens its edit screen. Plan review keeps the inline list.
  final bool openDays;
  const WeekPlanView({super.key, required this.plan, required this.onMove, this.onSwap, this.openDays = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sports = ref.watch(profileProvider)?.sports ?? const [];
    final today = DateTime.now().weekday;
    return Column(
      children: [
        for (final day in Weekdays.order)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Builder(
              builder: (context) {
                final s = plan.days[day];
                final sport = sports.where((x) => x.weekday == day).map((x) => x.name).join('، ');
                final header = Row(
                  children: [
                    if (s != null)
                      const Padding(
                        padding: EdgeInsetsDirectional.only(end: 12),
                        child: IconBox(Icons.fitness_center, active: true, size: 48),
                      ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            Weekdays.name(day),
                            style: TextStyle(fontSize: 12, color: day == today ? RC.green : RC.dim, fontWeight: FontWeight.w600),
                          ),
                          Text(
                            s?.type.label ?? (sport.isNotEmpty ? sport : 'راحة'),
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: s == null && sport.isEmpty ? RC.faint : RC.text),
                          ),
                          if (s != null) Dim('${s.exercises.length} تمارين • ${s.estMinutes} د', size: 12),
                          if (s != null && sport.isNotEmpty) Text('+ $sport', style: const TextStyle(fontSize: 12, color: RC.water)),
                          if (s == null && sport.isNotEmpty) const Text('نشاطك الثابت', style: TextStyle(fontSize: 12, color: RC.water)),
                        ],
                      ),
                    ),
                    if (s != null)
                      IconButton(
                        icon: const Icon(Icons.swap_vert, color: RC.dim),
                        tooltip: 'نقل ليوم آخر',
                        onPressed: () => onMove(day),
                      ),
                  ],
                );
                if (openDays || s == null) {
                  return RCard(
                    highlight: day == today && s != null,
                    color: s == null ? (sport.isNotEmpty ? const Color(0xFF0B141C) : Colors.transparent) : null,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    onTap: openDays ? () => context.push('/day/$day') : null,
                    child: header,
                  );
                }
                return RCard(
                  highlight: day == today,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: Theme(
                    data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      childrenPadding: EdgeInsets.zero,
                      iconColor: RC.dim,
                      collapsedIconColor: RC.dim,
                      title: header,
                      children: [SessionExerciseList(session: s, onSwap: onSwap)],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

Future<int?> pickDay(BuildContext context, {required int from}) => showModalBottomSheet<int>(
  context: context,
  builder: (ctx) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('انقل تمرين ${Weekdays.name(from)} إلى:', style: Theme.of(ctx).textTheme.titleMedium),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 10,
            children: [for (final d in Weekdays.order.where((d) => d != from)) Pill(Weekdays.name(d), onTap: () => Navigator.pop(ctx, d))],
          ),
          const SizedBox(height: 8),
          const Dim('إذا كان في اليوم الآخر تمرين، سيتم تبديل اليومين.', size: 13),
        ],
      ),
    ),
  ),
);

/// Warm-up length, the goal's optional finisher, and areas eased for a sport.
class SessionExtras extends StatelessWidget {
  final PlannedSession session;
  const SessionExtras({super.key, required this.session});

  @override
  Widget build(BuildContext context) {
    Widget row(IconData icon, String title, String body) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: RC.green),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 2),
                Dim(body, size: 12),
              ],
            ),
          ),
        ],
      ),
    );
    final f = session.finisher;
    return RCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 4),
      child: Column(
        children: [
          row(
            Icons.local_fire_department_outlined,
            'إحماء ${session.warmupMin} دقائق',
            session.warmupMin > 8
                ? 'إحماء أطول من المعتاد: 5 دقائق حركة خفيفة، ثم جولتين خفيفتين لأول تمرين.'
                : '3 دقائق حركة خفيفة، ثم جولة خفيفة لأول تمرين.',
          ),
          if (session.eased.isNotEmpty)
            row(Icons.sports, 'خففنا ${BodyAreaL.join(session.eased)}', 'عشان رياضتك: شلنا تمارين العزل لهذي العضلات ونقّصنا جولة من الأساسية.'),
          if (f != null) row(f == Finisher.cardio ? Icons.directions_walk : Icons.timer_outlined, f.label, f.detail),
        ],
      ),
    );
  }
}
