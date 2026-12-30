import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../domain/services/achievement_engine.dart';
import '../../providers.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';

class AchievementsScreen extends ConsumerWidget {
  const AchievementsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unlocked = ref.watch(unlockedProvider);
    return Scaffold(
      appBar: const TitleBar('الإنجازات'),
      body: GridView.count(
        padding: const EdgeInsets.all(20),
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: .95,
        children: [
          for (final a in AchievementEngine.all)
            Builder(
              builder: (_) {
                final on = unlocked.contains(a.id);
                return RCard(
                  highlight: on,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Opacity(
                        opacity: on ? 1 : .25,
                        child: Text(a.emoji, style: const TextStyle(fontSize: 40)),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        a.title,
                        style: TextStyle(fontWeight: FontWeight.w700, color: on ? RC.text : RC.dim),
                      ),
                      const SizedBox(height: 4),
                      Dim(a.description, size: 12, align: TextAlign.center),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
