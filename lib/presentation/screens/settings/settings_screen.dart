import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/theme.dart';
import '../../../core/config/env.dart';
import '../../../data/remote/auth_repositories.dart';
import '../../providers.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import '../../widgets/time_picker.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final p = ref.watch(profileProvider);
    final actions = ref.read(actionsProvider);

    return Scaffold(
      appBar: const TitleBar('الإعدادات'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          const SectionTitle('التذكيرات'),
          RCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                SwitchListTile(
                  value: s.workoutReminders,
                  title: const Text('تذكير التمرين'),
                  subtitle: const Dim('«مستعد لتمرينك؟» في وقت تمرينك', size: 13),
                  onChanged: (v) async {
                    await ref.read(settingsProvider.notifier).update(s.copyWith(workoutReminders: v));
                    await actions.rescheduleReminders();
                  },
                ),
                if (p != null)
                  ListTile(
                    title: const Text('وقت التمرين'),
                    trailing: Text(
                      TimeOfDay(hour: p.trainingHour, minute: p.trainingMinute).format(context),
                      style: const TextStyle(color: RC.green),
                    ),
                    onTap: () async {
                      final t = await pickTrainingTime(context, TimeOfDay(hour: p.trainingHour, minute: p.trainingMinute));
                      if (t == null) return;
                      await ref.read(profileProvider.notifier).save(p.copyWith(trainingHour: t.hour, trainingMinute: t.minute));
                      await actions.rescheduleReminders();
                    },
                  ),
                SwitchListTile(
                  value: s.waterReminders,
                  title: const Text('تذكير الماء'),
                  onChanged: (v) async {
                    await ref.read(settingsProvider.notifier).update(s.copyWith(waterReminders: v));
                    await actions.rescheduleReminders();
                  },
                ),
              ],
            ),
          ),
          const SectionTitle('الاشتراك'),
          RCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(title: const Text('رفّاع Pro'), trailing: const Icon(Icons.chevron_left), onTap: () => context.push('/paywall')),
                ListTile(
                  title: const Text('استعادة المشتريات'),
                  onTap: () async {
                    final ok = await ref.read(subscriptionProvider).restore();
                    if (context.mounted) toast(context, ok ? 'تمت استعادة اشتراك Pro.' : 'لا يوجد اشتراك سابق على هذا الحساب.');
                  },
                ),
              ],
            ),
          ),
          const SectionTitle('الخصوصية والحساب'),
          RCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(title: const Text('سياسة الخصوصية'), onTap: () => launchUrl(Uri.parse(Env.privacyUrl))),
                ListTile(title: const Text('الشروط والأحكام'), onTap: () => launchUrl(Uri.parse(Env.termsUrl))),
                ListTile(
                  title: const Text('تسجيل الخروج'),
                  onTap: () async {
                    await actions.signOut();
                    if (context.mounted) context.go('/login');
                  },
                ),
                ListTile(
                  title: const Text('حذف الحساب وكل البيانات', style: TextStyle(color: RC.danger)),
                  onTap: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        backgroundColor: RC.surface,
                        title: const Text('حذف الحساب؟'),
                        content: const Text(
                          'سيتم حذف حسابك وجدولك وسجل تمارينك نهائيًا. لا يمكن التراجع. إذا كان لديك اشتراك، ألغه من متجر التطبيقات.',
                        ),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('احذف', style: TextStyle(color: RC.danger)),
                          ),
                        ],
                      ),
                    );
                    if (ok != true) return;
                    try {
                      await actions.deleteAccount();
                      if (context.mounted) context.go('/login');
                    } on AuthFailure catch (e) {
                      if (context.mounted) toast(context, e.message);
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Center(
            child: Dim('رفّاع 1.0.0 • المعلومات الصحية في التطبيق إرشادية ولا تغني عن الطبيب.', size: 12, align: TextAlign.center),
          ),
        ],
      ),
    );
  }
}
