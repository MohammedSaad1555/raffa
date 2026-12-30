import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../domain/entities/enums.dart';
import '../../../domain/services/achievement_engine.dart';
import '../../../domain/services/load_math.dart';
import '../../providers.dart';
import '../../widgets/common.dart';

class WorkoutSummaryScreen extends ConsumerWidget {
  final String sessionId;
  final List<String> newAchievements;
  const WorkoutSummaryScreen({super.key, required this.sessionId, this.newAchievements = const []});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sessionsProvider).where((x) => x.id == sessionId).firstOrNull;
    final catalog = ref.watch(catalogProvider);
    if (s == null) return const Scaffold(body: Center(child: Dim('لم يتم العثور على التمرين')));
    final ach = AchievementEngine.all.where((a) => newAchievements.contains(a.id)).toList();

    Widget stat(String v, String l) => Expanded(
      child: RCard(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        child: Column(
          children: [
            Text(v, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Dim(l, size: 12),
          ],
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        leading: CloseButton(onPressed: () => context.go('/home')),
        title: Text(s.type.label),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: .8, end: 1),
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutBack,
              builder: (_, v, child) => Transform.scale(scale: v, child: child),
              child: const Column(
                children: [
                  Icon(Icons.verified, color: RC.green, size: 64),
                  SizedBox(height: 10),
                  Text('تمرين مكتمل', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                stat('${(s.durationSec / 60).round()}', 'دقيقة'),
                const SizedBox(width: 10),
                stat('${s.completedSets}', 'مجموعة'),
                const SizedBox(width: 10),
                stat(s.volume >= 1000 ? '${(s.volume / 1000).toStringAsFixed(1)}ط' : fmtKg(s.volume), 'الحجم (كجم)'),
              ],
            ),
            if (s.prs.isNotEmpty) ...[
              const SectionTitle('أرقام قياسية جديدة ⭐'),
              for (final id in s.prs) RCard(padding: const EdgeInsets.all(14), child: Text(catalog.byId(id)?.nameAr ?? id)),
            ],
            if (ach.isNotEmpty) ...[
              const SectionTitle('إنجازات جديدة'),
              Wrap(spacing: 10, runSpacing: 10, children: [for (final a in ach) Pill('${a.emoji} ${a.title}', selected: true)]),
            ],
            const SectionTitle('رفّاع جهّز تمرينك القادم'),
            for (final n in s.coachNotes)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 3),
                      child: Icon(Icons.auto_awesome, size: 16, color: RC.green),
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(n, style: const TextStyle(height: 1.5))),
                  ],
                ),
              ),
            const SizedBox(height: 20),
            FilledButton(onPressed: () => context.go('/home'), child: const Text('تم')),
          ],
        ),
      ),
    );
  }
}
