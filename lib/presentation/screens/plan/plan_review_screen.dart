import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../domain/entities/plan.dart';
import '../../../domain/services/schedule_generator.dart';
import '../../providers.dart';
import '../../widgets/common.dart';
import '../../widgets/session_widgets.dart';

/// "إنشاء الجدول": proposes a plan, explains why, lets the user edit before confirming.
class PlanReviewScreen extends ConsumerStatefulWidget {
  const PlanReviewScreen({super.key});
  @override
  ConsumerState<PlanReviewScreen> createState() => _PlanReviewScreenState();
}

class _PlanReviewScreenState extends ConsumerState<PlanReviewScreen> {
  late WeeklyPlan _plan;
  late List<String> _notes;
  List<String> _warnings = [];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final r = ref.read(actionsProvider).generatePlan();
    _plan = r.plan;
    _notes = r.notes;
    _warnings = r.warnings;
  }

  void _revalidate() {
    final sports = ref.read(profileProvider)!.sports;
    _warnings = ref.read(scheduleGeneratorProvider).validatePlan(_plan, sports);
  }

  Future<void> _move(int from) async {
    final to = await pickDay(context, from: from);
    if (to == null) return;
    setState(() {
      _plan = ScheduleGenerator.moveSession(_plan, from, to);
      _revalidate();
    });
  }

  Future<void> _swap(String id) async {
    final to = await pickAlternative(context, ref, id);
    if (to == null) return;
    setState(() {
      _plan = _plan.copyWith(
        days: {
          for (final e in _plan.days.entries)
            e.key: e.value.copyWith(
              exercises: [for (final pe in e.value.exercises) pe.exerciseId == id ? pe.copyWith(exerciseId: to) : pe],
            ),
        },
      );
    });
  }

  Future<void> _confirm() async {
    setState(() => _saving = true);
    final existing = ref.read(planProvider);
    final plan = existing == null ? _plan : _plan.copyWith(lastDeloadOrStart: existing.lastDeloadOrStart);
    await ref.read(actionsProvider).confirmPlan(plan);
    if (mounted && existing != null) context.go('/schedule');
  }

  @override
  Widget build(BuildContext context) {
    final canClose = ref.read(planProvider) != null;
    return Scaffold(
      appBar: AppBar(title: const Text('جدولك المقترح'), leading: canClose ? const CloseButton() : null, automaticallyImplyLeading: false),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                children: [
                  const Dim('رفّاع بنى هذا الجدول من إجاباتك. يمكنك نقل أي يوم أو استبدال أي تمرين قبل الاعتماد.'),
                  const SizedBox(height: 16),
                  for (final n in _notes)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.auto_awesome, size: 18, color: RC.green),
                          const SizedBox(width: 8),
                          Expanded(child: Text(n, style: const TextStyle(fontSize: 14, height: 1.5))),
                        ],
                      ),
                    ),
                  for (final w in _warnings)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.info_outline, size: 18, color: RC.danger),
                          const SizedBox(width: 8),
                          Expanded(child: Text(w, style: const TextStyle(fontSize: 14, height: 1.5))),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                  WeekPlanView(plan: _plan, onMove: _move, onSwap: _swap),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: FilledButton(onPressed: _saving || _plan.days.isEmpty ? null : _confirm, child: const Text('اعتمد الجدول')),
            ),
          ],
        ),
      ),
    );
  }
}
