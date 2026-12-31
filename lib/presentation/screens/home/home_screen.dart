import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/services/notification_service.dart';
import '../../../domain/entities/enums.dart';
import '../../../domain/entities/nutrition.dart';
import '../../../domain/services/achievement_engine.dart';
import '../../providers.dart';
import '../../widgets/body_parts.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';

class HomeScreen extends ConsumerStatefulWidget {
  final bool askReady;
  const HomeScreen({super.key, this.askReady = false});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String? _motivation;
  bool _bell = false;

  bool _inReadyWindow() {
    final p = ref.read(profileProvider);
    if (p == null) return false;
    final now = DateTime.now();
    final t = DateTime(now.year, now.month, now.day, p.trainingHour, p.trainingMinute);
    final diff = now.difference(t).inMinutes;
    return diff >= -120 && diff <= 180;
  }

  String _greeting() {
    final h = DateTime.now().hour;
    final name = ref.read(profileProvider)?.displayName;
    final base = h < 12 ? 'صباح الخير' : 'مساء الخير';
    return name == null ? base : '$base، $name';
  }

  @override
  Widget build(BuildContext context) {
    final today = ref.watch(todaySessionProvider);
    final done = ref.watch(doneTodayProvider);
    final plan = ref.watch(planProvider);
    final decisions = ref.watch(coachDecisionsProvider);
    final isPro = ref.watch(isProProvider);
    final dismissed = ref.watch(readyPromptDismissedProvider);
    final showReady = today != null && done == null && (_bell || (!dismissed && (widget.askReady || _inReadyWindow())));

    final profile = ref.watch(profileProvider);
    final initial = (profile?.displayName?.trim().isNotEmpty ?? false) ? profile!.displayName!.trim().characters.first : 'ر';
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: () => context.go('/profile'),
                  child: Container(
                    width: 48,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF10180C),
                      border: Border.all(color: RC.green, width: 2),
                      boxShadow: RC.glow(.25, 16),
                    ),
                    child: Text(initial, style: const TextStyle(color: RC.green, fontSize: 19, fontWeight: FontWeight.w700)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_greeting(), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                      Dim(done != null ? 'أحسنت، أنهيت تمرين اليوم' : 'استمر، أنت على الطريق الصحيح', size: 13),
                    ],
                  ),
                ),
                SquareButton(Icons.notifications_none_rounded, label: 'مستعد لتمرينك؟', onTap: () => setState(() => _bell = true)),
              ],
            ),
            const SizedBox(height: 18),
            if (plan?.deloadActive ?? false)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: RCard(
                  child: Row(
                    children: [
                      Icon(Icons.spa_outlined, color: RC.green),
                      SizedBox(width: 10),
                      Expanded(child: Text('أسبوع تخفيف: أوزان أخف ليتعافى جسمك.')),
                    ],
                  ),
                ),
              ),
            if (showReady) _readyCard(),
            if (_motivation != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: RCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_motivation!, style: const TextStyle(height: 1.5)),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton(
                          onPressed: () async {
                            final ok = await ref.read(actionsProvider).postponeToday();
                            if (!mounted) return;
                            setState(() => _motivation = null);
                            toast(context, ok ? 'نقلنا تمرين اليوم إلى الغد.' : 'تعذر النقل.');
                          },
                          child: const Text('انقل تمرين اليوم إلى الغد'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            _todayCard(context),
            if (today != null && done == null) ...[const SizedBox(height: 14), _energyCard()],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: _nutritionTile(context)),
                const SizedBox(width: 12),
                Expanded(child: _waterTile(context)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _linkTile('الجدول', 'جدول الأسبوع', Icons.calendar_today_outlined, () => context.go('/schedule'))),
                const SizedBox(width: 12),
                Expanded(child: _linkTile('التقدم', 'شاهد تطورك', Icons.insights_outlined, () => context.go('/progress'))),
              ],
            ),
            const SizedBox(height: 18),
            _weekStrip(),
            if (decisions.isNotEmpty) ...[const SectionTitle('من مدربك'), for (final d in decisions) _decisionCard(d, isPro)],
            const SizedBox(height: 12),
            RCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              onTap: () => context.push('/library'),
              child: const Row(
                children: [
                  IconBox(Icons.menu_book_outlined, active: true),
                  SizedBox(width: 12),
                  Expanded(child: Text('مكتبة التمارين', style: TextStyle(fontWeight: FontWeight.w600))),
                  Icon(Icons.chevron_left, color: RC.dim),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _energyCard() {
    final e = ref.watch(homeEnergyProvider);
    const opts = [
      (Icons.sentiment_dissatisfied_outlined, 'منخفضة'),
      (Icons.sentiment_neutral_outlined, 'عادية'),
      (Icons.sentiment_satisfied_alt_outlined, 'عالية'),
    ];
    return RCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Expanded(child: Text('كيف طاقتك اليوم؟', style: TextStyle(fontWeight: FontWeight.w700))),
              Dim('يضبط تمرينك', size: 12),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var i = 0; i < opts.length; i++) ...[
                Expanded(
                  child: GestureDetector(
                    onTap: () => ref.read(homeEnergyProvider.notifier).state = i,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: e == i ? RC.greenTint : RC.surface2,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: e == i ? RC.green : RC.line, width: e == i ? 1.5 : 1),
                      ),
                      child: Column(
                        children: [
                          Icon(opts[i].$1, color: e == i ? RC.green : RC.dim, size: 28),
                          const SizedBox(height: 4),
                          Text(opts[i].$2, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ),
                ),
                if (i < opts.length - 1) const SizedBox(width: 10),
              ],
            ],
          ),
          if (e == 0) const Padding(padding: EdgeInsets.only(top: 10), child: Dim('خفّف الأوزان شوي اليوم. في Pro يعدّل رفّاع الحصة تلقائيًا.', size: 13)),
        ],
      ),
    );
  }

  Widget _linkTile(String title, String sub, IconData icon, VoidCallback onTap) => RCard(
    padding: const EdgeInsets.all(14),
    onTap: onTap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700))),
            Icon(icon, color: RC.green, size: 20),
          ],
        ),
        const SizedBox(height: 4),
        Dim(sub, size: 12),
      ],
    ),
  );

  Widget _readyCard() => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: RCard(
      highlight: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('مستعد لتمرينك؟', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton(onPressed: () => context.push('/workout'), child: const Text('نعم')),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    ref.read(readyPromptDismissedProvider.notifier).state = true;
                    setState(() => _motivation = randomMotivation());
                  },
                  child: const Text('لا'),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _todayCard(BuildContext context) {
    final today = ref.watch(todaySessionProvider);
    final done = ref.watch(doneTodayProvider);
    if (done != null) {
      return RCard(
        onTap: () => context.push('/summary/${done.id}'),
        child: Row(
          children: [
            const Icon(Icons.check_circle, color: RC.green, size: 36),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(done.type.label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  Dim(
                    '${done.completedSets} مجموعة • ${(done.durationSec / 60).round()} دقيقة${done.prs.isNotEmpty ? ' • ${done.prs.length} رقم قياسي' : ''}',
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_left, color: RC.dim),
          ],
        ),
      );
    }
    if (today == null) {
      final next = _nextSession();
      return RCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('الراحة جزء من التقدم. عضلاتك تُبنى الآن.', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            if (next != null) ...[const SizedBox(height: 8), Dim('تمرينك القادم: $next')],
            const SizedBox(height: 14),
            OutlinedButton(onPressed: () => context.push('/water'), child: const Text('تابع شرب الماء')),
          ],
        ),
      );
    }
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFF263A18)),
        gradient: RadialGradient(
          center: AlignmentDirectional.centerEnd.resolve(Directionality.of(context)),
          radius: 1.1,
          colors: [RC.green.withOpacity(.16), RC.surface],
        ),
      ),
      child: Stack(
        children: [
          const PositionedDirectional(end: 16, top: 18, child: GlowIcon(Icons.fitness_center, size: 66)),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('تمرين اليوم', style: TextStyle(color: RC.green, fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                SizedBox(
                  width: 200,
                  child: Text(today.title, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, height: 1.25)),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(Icons.schedule, size: 16, color: RC.green),
                    const SizedBox(width: 4),
                    Dim('${today.estMinutes} دقيقة', size: 13),
                    const SizedBox(width: 14),
                    const Icon(Icons.fitness_center, size: 16, color: RC.green),
                    const SizedBox(width: 4),
                    Dim('${today.exercises.length} تمارين', size: 13),
                  ],
                ),
                const SizedBox(height: 6),
                Text(today.isCustom ? 'اخترت عضلاتها بنفسك' : sessionMuscles(today.type), style: const TextStyle(color: RC.green, fontSize: 13)),
                if (today.finisher != null) ...[
                  const SizedBox(height: 4),
                  Dim('+ ${today.finisher!.label}: ${today.finisher!.minutes} دقيقة', size: 12),
                ],
                if (today.eased.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Dim('خففنا ${BodyAreaL.join(today.eased)} اليوم عشان رياضتك', size: 12),
                ],
                const SizedBox(height: 22),
                FilledButton(
                  onPressed: () => context.push('/workout'),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [Text('ابدأ التمرين'), SizedBox(width: 6), Icon(Icons.chevron_left, size: 20)],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String? _nextSession() {
    final plan = ref.read(planProvider);
    if (plan == null || plan.days.isEmpty) return null;
    var d = DateTime.now().weekday;
    for (var i = 0; i < 7; i++) {
      d = Weekdays.next(d);
      final s = plan.days[d];
      if (s != null) return '${Weekdays.name(d)} • ${s.title}';
    }
    return null;
  }

  Widget _weekStrip() {
    final plan = ref.watch(planProvider);
    final sessions = ref.watch(sessionsProvider);
    final now = DateTime.now();
    final sinceSat = (now.weekday + 1) % 7;
    final sat = DateTime(now.year, now.month, now.day).subtract(Duration(days: sinceSat));
    final doneDays = sessions.map((s) => dayKey(s.date)).toSet();
    return Row(
      children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: Builder(
              builder: (_) {
                final date = sat.add(Duration(days: i));
                final planned = plan?.days.containsKey(date.weekday) ?? false;
                final isDone = doneDays.contains(dayKey(date));
                final isToday = dayKey(date) == dayKey(now);
                return Column(
                  children: [
                    Text(Weekdays.short(date.weekday), style: TextStyle(fontSize: 12, color: isToday ? RC.text : RC.dim)),
                    const SizedBox(height: 6),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isDone ? RC.green : (planned ? RC.greenDeep : RC.surface),
                        border: Border.all(color: isToday ? RC.green : Colors.transparent, width: 1.5),
                      ),
                      child: isDone ? const Icon(Icons.check, size: 16, color: RC.onGreen) : null,
                    ),
                  ],
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _nutritionTile(BuildContext context) {
    final t = ref.watch(macroTargetsProvider);
    final meals = ref.watch(mealsProvider).where((m) => dayKey(m.time) == dayKey(DateTime.now()));
    final kcal = meals.fold<int>(0, (a, m) => a + m.kcal);
    return RCard(
      onTap: () => context.go('/nutrition'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.restaurant_outlined, color: RC.green, size: 20),
              SizedBox(width: 8),
              Text('التغذية', style: TextStyle(fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 12),
          Text('$kcal', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
          Dim('من ${t?.kcal ?? '—'} سعرة', size: 13),
          const SizedBox(height: 10),
          Bar(t == null ? 0 : kcal / t.kcal),
        ],
      ),
    );
  }

  Widget _waterTile(BuildContext context) {
    final ml = ref.watch(waterProvider)[dayKey(DateTime.now())] ?? 0;
    final target = ref.watch(waterTargetProvider);
    return RCard(
      onTap: () => context.push('/water'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.water_drop_outlined, color: RC.water, size: 20),
              SizedBox(width: 8),
              Text('الماء', style: TextStyle(fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 12),
          Text((ml / 1000).toStringAsFixed(1), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
          Dim('من ${(target / 1000).toStringAsFixed(1)} لتر', size: 13),
          const SizedBox(height: 10),
          Bar(ml / target, color: RC.water),
        ],
      ),
    );
  }

  Widget _decisionCard(CoachDecision d, bool isPro) {
    final locked = d.proOnly && !isPro;
    Widget? action;
    if (d.kind == DecisionKind.deload) {
      action = locked
          ? TextButton(onPressed: () => context.push('/paywall'), child: const Text('فعّل Pro'))
          : TextButton(
              onPressed: () async {
                await ref.read(actionsProvider).startDeload();
                if (mounted) toast(context, 'بدأ أسبوع التخفيف.');
              },
              child: const Text('ابدأ أسبوع التخفيف'),
            );
    } else if (d.kind == DecisionKind.reduceDays) {
      action = TextButton(onPressed: () => context.go('/schedule'), child: const Text('عدّل الجدول'));
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: RCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.auto_awesome, color: RC.green, size: 20),
                const SizedBox(width: 10),
                Expanded(child: Text(d.message, style: const TextStyle(height: 1.5))),
                if (d.proOnly) const ProBadge(),
              ],
            ),
            if (action != null) Align(alignment: AlignmentDirectional.centerEnd, child: action),
          ],
        ),
      ),
    );
  }
}
