import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../domain/services/schedule_generator.dart';
import '../../providers.dart';
import '../../../domain/entities/enums.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import '../../widgets/session_widgets.dart';

class ScheduleScreen extends ConsumerWidget {
  const ScheduleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(planProvider);
    final profile = ref.watch(profileProvider);
    if (plan == null || profile == null) return const SizedBox.shrink();
    final gen = ref.watch(scheduleGeneratorProvider);
    final warnings = gen.validatePlan(plan, profile.sports);

    Future<void> move(int from) async {
      final to = await pickDay(context, from: from);
      if (to == null) return;
      final next = ScheduleGenerator.moveSession(plan, from, to);
      final w = gen.validatePlan(next, profile.sports);
      if (w.length > warnings.length && context.mounted) {
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: RC.surface,
            title: const Text('تنبيه'),
            content: Text(w.join('\n')),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
              TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('انقل على أي حال')),
            ],
          ),
        );
        if (ok != true) return;
      }
      await ref.read(planProvider.notifier).save(next);
      await ref.read(actionsProvider).rescheduleReminders();
    }

    Future<void> swap(String id) async {
      final to = await pickAlternative(context, ref, id);
      if (to == null) return;
      await ref.read(actionsProvider).swapExercise(id, to);
      if (context.mounted) toast(context, 'تم الاستبدال في كل أيام الجدول.');
    }

    final now = DateTime.now();
    final sat = DateTime(now.year, now.month, now.day - (now.weekday + 1) % 7);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
          children: [
          Row(
            children: [
              SquareButton(Icons.refresh, label: 'إعادة بناء الجدول', onTap: () => context.push('/plan-review?regen=1')),
              const Expanded(child: Text('الجدول', textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
              SquareButton(Icons.menu_book_outlined, label: 'مكتبة التمارين', onTap: () => context.push('/library')),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: Builder(
                    builder: (_) {
                      final date = DateTime(sat.year, sat.month, sat.day + i);
                      final isToday = date.day == now.day && date.month == now.month;
                      final planned = plan.days.containsKey(date.weekday);
                      return Column(
                        children: [
                          Text(Weekdays.letter(date.weekday), style: const TextStyle(fontSize: 11, color: RC.dim)),
                          const SizedBox(height: 6),
                          Container(
                            width: 36,
                            height: 36,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isToday ? RC.green : Colors.transparent,
                              border: !isToday && planned ? Border.all(color: RC.green, width: 1.5) : null,
                              boxShadow: isToday ? RC.glow(.5, 14) : null,
                            ),
                            child: Text(
                              '${date.day}',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                color: isToday ? RC.onGreen : (planned ? RC.text : const Color(0xFF6F7A6E)),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Dim(
            '${plan.trainingDays} أيام أسبوعيًا • ${profile.sessionMinutes} دقيقة • ${TimeOfDay(hour: profile.trainingHour, minute: profile.trainingMinute).format(context)}',
            align: TextAlign.center,
            size: 13,
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () => context.push('/week-builder'),
            icon: const Icon(Icons.edit_calendar_outlined),
            label: const Text('صمّم جدولك بنفسك'),
          ),
          const SizedBox(height: 6),
          const Dim('أو اضغط على أي يوم تحت: تخليه تمرين أو راحة، أو تختار عضلاته.', size: 12, align: TextAlign.center),
          const SizedBox(height: 14),
          for (final w in warnings)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: RCard(
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: RC.danger),
                    const SizedBox(width: 10),
                    Expanded(child: Text(w)),
                  ],
                ),
              ),
            ),
          if (plan.days.values.any((d) => d.type.isFullBody))
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: RCard(
                padding: EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, color: RC.green, size: 20),
                    SizedBox(width: 10),
                    Expanded(
                      child: Dim('«جسم كامل» يعني الحصة فيها تمارين لكل الجسم. كل حصة تركز على عضلات مختلفة عشان ما تكرر نفس التمارين.', size: 13),
                    ),
                  ],
                ),
              ),
            ),
          WeekPlanView(plan: plan, onMove: move, onSwap: swap, openDays: true),
          const SizedBox(height: 8),
          const Dim('اضغط على أي يوم عشان تعدّله: تبدّل الأيام، تبدّل تمارين بين يومين، تضيف أو تشيل تمارين.', size: 12, align: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
