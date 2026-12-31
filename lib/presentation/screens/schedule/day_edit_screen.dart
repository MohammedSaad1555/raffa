import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../domain/entities/enums.dart';
import '../../providers.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import '../../widgets/muscle_picker.dart';
import '../../widgets/session_widgets.dart';

/// Full control over one day: swap the whole day, swap single exercises with another day,
/// remove, or add from the library. Conflicts produce a warning, never a block.
class DayEditScreen extends ConsumerWidget {
  final int day;
  const DayEditScreen({super.key, required this.day});

  static void showWarnings(BuildContext context, List<String> w, String ok) =>
      toast(context, w.isEmpty ? ok : 'تنبيه: ${w.first} تقدر تكمل عادي.');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(planProvider);
    final catalog = ref.watch(catalogProvider);
    final actions = ref.read(actionsProvider);
    if (plan == null) return const Scaffold(body: SizedBox.shrink());
    final s = plan.days[day];

    Future<void> swapDay() async {
      final to = await showModalBottomSheet<int>(
        context: context,
        builder: (ctx) => _DayList(
          title: 'بدّل ${Weekdays.name(day)} مع...',
          hint: 'الحصتان تتبادلان مكانهما. لو اخترت يوم راحة تنتقل الحصة له.',
          days: [for (final d in Weekdays.order.where((d) => d != day)) (d, plan.days[d]?.title ?? 'راحة')],
        ),
      );
      if (to == null || !context.mounted) return;
      final w = await actions.swapDays(day, to);
      if (!context.mounted) return;
      showWarnings(context, w, 'بدّلنا ${Weekdays.name(day)} مع ${Weekdays.name(to)}');
      // The session moved to an empty day: follow it there.
      if (s != null && plan.days[to] == null) context.pushReplacement('/day/$to');
    }

    Future<void> swapExercise(int idx) async {
      final others = [for (final d in Weekdays.order.where((d) => d != day && plan.days[d] != null)) d];
      if (others.isEmpty) {
        toast(context, 'ما فيه أيام تمرين ثانية تبدّل معها');
        return;
      }
      final toDay = await showModalBottomSheet<int>(
        context: context,
        builder: (ctx) => _DayList(
          title: 'بدّل ${catalog.byId(s!.exercises[idx].exerciseId)?.nameAr ?? ''}',
          hint: 'اختر اليوم اللي فيه التمرين اللي تبي تبدّل معه:',
          days: [for (final d in others) (d, plan.days[d]!.title)],
        ),
      );
      if (toDay == null || !context.mounted) return;
      final target = plan.days[toDay]!;
      final toIdx = await showModalBottomSheet<int>(
        context: context,
        builder: (ctx) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            children: [
              Text('تمارين ${Weekdays.name(toDay)}', style: Theme.of(ctx).textTheme.titleMedium),
              const Dim('اختر التمرين اللي ياخذ مكانه', size: 13),
              const SizedBox(height: 8),
              for (var k = 0; k < target.exercises.length; k++)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(catalog.byId(target.exercises[k].exerciseId)?.nameAr ?? ''),
                  subtitle: Text(
                    catalog.byId(target.exercises[k].exerciseId)?.primary.map((m) => m.label).join(' · ') ?? '',
                    style: const TextStyle(color: RC.dim),
                  ),
                  trailing: const Icon(Icons.swap_horiz, color: RC.green),
                  onTap: () => Navigator.pop(ctx, k),
                ),
            ],
          ),
        ),
      );
      if (toIdx == null || !context.mounted) return;
      final w = await actions.swapExercisesBetweenDays(day, idx, toDay, toIdx);
      if (context.mounted) showWarnings(context, w, 'تم التبديل');
    }

    Future<void> pickDayMuscles() async {
      final initial = s == null ? <Muscle>{} : ref.read(scheduleGeneratorProvider).musclesOf(s);
      final m = await pickMuscles(context, initial: {...initial}, title: 'عضلات يوم ${Weekdays.name(day)}');
      if (m == null || !context.mounted) return;
      final w = await actions.setCustomDay(day, m);
      if (context.mounted) showWarnings(context, w, s == null ? 'صار ${Weekdays.name(day)} يوم تمرين 💪' : 'غيّرنا عضلات اليوم');
    }

    Future<void> makeRest() async {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('تخلّي ${Weekdays.name(day)} راحة؟'),
          content: const Text('بتنشال حصة هذا اليوم. تقدر ترجعه يوم تمرين في أي وقت.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('لا')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('خلّه راحة')),
          ],
        ),
      );
      if (ok != true || !context.mounted) return;
      final w = await actions.setRestDay(day);
      if (context.mounted) showWarnings(context, w, 'صار ${Weekdays.name(day)} يوم راحة');
    }

    return Scaffold(
      appBar: TitleBar(Weekdays.name(day)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          Text(s?.title ?? 'راحة', textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          Dim(s == null ? 'ما فيه حصة في هذا اليوم' : '${s.exercises.length} تمارين • ${s.estMinutes} دقيقة', align: TextAlign.center, size: 13),
          if (s?.type.isFullBody ?? false)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Dim('«جسم كامل» = تمارين لكل الجسم في نفس الحصة.', align: TextAlign.center, size: 12),
            ),
          if (s != null) ...[const SizedBox(height: 14), SessionExtras(session: s)],
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: pickDayMuscles,
            icon: Icon(s == null ? Icons.add : Icons.tune),
            label: Text(s == null ? 'خلّه يوم تمرين (اختر العضلات)' : 'اختر عضلات هذا اليوم بنفسك'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: swapDay,
            icon: const Icon(Icons.swap_horiz, color: RC.green),
            label: Text(s == null ? 'انقل حصة إلى هذا اليوم' : 'بدّل اليوم كامل مع يوم ثاني'),
          ),
          const SizedBox(height: 12),
          if (s != null)
            for (var i = 0; i < s.exercises.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: RCard(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 17,
                        backgroundColor: RC.greenDeep,
                        child: Text('${i + 1}', style: const TextStyle(color: RC.green, fontWeight: FontWeight.w700)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: InkWell(
                          onTap: () => context.push('/exercise/${s.exercises[i].exerciseId}'),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(catalog.byId(s.exercises[i].exerciseId)?.nameAr ?? '', style: const TextStyle(fontWeight: FontWeight.w700)),
                              Dim(catalog.byId(s.exercises[i].exerciseId)?.primary.map((m) => m.label).join(' · ') ?? '', size: 12),
                            ],
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'بدّل مع تمرين من يوم ثاني',
                        icon: const Icon(Icons.swap_horiz, color: RC.green),
                        onPressed: () => swapExercise(i),
                      ),
                      IconButton(
                        tooltip: 'شيل التمرين',
                        icon: const Icon(Icons.close, color: RC.danger),
                        onPressed: () async {
                          if (s.exercises.length <= 1) {
                            toast(context, 'خلّ تمرين واحد على الأقل، أو انقل الحصة');
                            return;
                          }
                          final w = await actions.removeFromDay(day, i);
                          if (context.mounted) showWarnings(context, w, 'شلنا التمرين');
                        },
                      ),
                    ],
                  ),
                ),
              ),
          if (s != null)
            OutlinedButton.icon(
              onPressed: () => context.push('/library?day=$day'),
              icon: const Icon(Icons.add, color: RC.green),
              label: const Text('أضف تمرين من المكتبة'),
            ),
          if (s != null) ...[
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: makeRest,
              icon: const Icon(Icons.bedtime_outlined, color: RC.danger),
              label: const Text('خلّه يوم راحة', style: TextStyle(color: RC.danger)),
            ),
          ],
          const SizedBox(height: 12),
          const Dim('رفّاع ينبّهك لو صار تعارض مع رياضتك أو تكررت نفس العضلات، والقرار لك.', size: 12, align: TextAlign.center),
        ],
      ),
    );
  }
}

class _DayList extends StatelessWidget {
  final String title;
  final String hint;
  final List<(int, String)> days;
  const _DayList({required this.title, required this.hint, required this.days});
  @override
  Widget build(BuildContext context) => SafeArea(
    child: ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        Dim(hint, size: 13),
        const SizedBox(height: 8),
        for (final (d, label) in days)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(Weekdays.name(d), style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(label, style: const TextStyle(color: RC.dim)),
            trailing: const Icon(Icons.chevron_left, color: RC.dim),
            onTap: () => Navigator.pop(context, d),
          ),
      ],
    ),
  );
}
