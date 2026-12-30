import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../providers.dart';
import '../../widgets/brand.dart';

/// Welcome hero followed by three short slides, matching the brand mockups.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});
  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pc = PageController();
  int _i = 0;

  static const _slides = [
    (Icons.track_changes, 'هدفك أولًا', 'نصمم لك جدولًا وتدريبات تناسب هدفك ووقتك ومكان تمرينك.'),
    (Icons.event_available, 'جدول يناسب حياتك', 'نرتب التمارين حول دوامك ورياضاتك، فما فيه تمرين أرجل قبل مباراتك.'),
    (Icons.auto_awesome, 'مدرب ذكي', 'يحلل أداءك بعد كل تمرين، ويقترح الأوزان والتمارين المناسبة للحصة القادمة.'),
  ];

  Future<void> _finish({required bool hasAccount}) async {
    await ref.read(actionsProvider).completeOnboarding();
    if (mounted) context.go(hasAccount ? '/login' : '/register');
  }

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final last = _i == _slides.length;
    return Scaffold(
      body: GlowBackdrop(
        center: const Alignment(0, -.25),
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: PageView.builder(
                  controller: _pc,
                  onPageChanged: (i) => setState(() => _i = i),
                  itemCount: _slides.length + 1,
                  itemBuilder: (_, i) => i == 0 ? _welcome() : _slide(_slides[i - 1]),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                child: Column(
                  children: [
                    if (_i > 0)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var k = 0; k < _slides.length; k++)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              width: k == _i - 1 ? 26 : 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: k == _i - 1 ? RC.green : const Color(0xFF2A322A),
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                        ],
                      ),
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: () => last
                          ? _finish(hasAccount: false)
                          : _pc.nextPage(duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic),
                      child: Text(_i == 0 ? 'ابدأ الآن' : (last ? 'ابدأ' : 'التالي')),
                    ),
                    TextButton(
                      onPressed: () => _finish(hasAccount: true),
                      child: Text(_i == 0 ? 'عندي حساب بالفعل' : 'تخطّ'),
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

  Widget _welcome() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24),
    child: Column(
      children: [
        const SizedBox(height: 24),
        const Spacer(),
        const RaffaWordmark(logo: 96, title: 44),
        const Spacer(),
        const Text.rich(
          TextSpan(
            children: [
              TextSpan(text: 'رفّاع يفكر... ', style: TextStyle(color: RC.green)),
              TextSpan(text: 'وأنت تتمرن'),
            ],
          ),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 27, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        const Text(
          'مدربك الشخصي الذكي يقرر عنك وش تتمرن، وكم، وبأي وزن.',
          textAlign: TextAlign.center,
          style: TextStyle(color: RC.dim, fontSize: 15, height: 1.6),
        ),
      ],
    ),
  );

  Widget _slide((IconData, String, String) s) {
    final (icon, title, body) = s;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          GlowIcon(icon),
          const SizedBox(height: 16),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Text(body, textAlign: TextAlign.center, style: const TextStyle(color: RC.dim, fontSize: 16, height: 1.6)),
        ],
      ),
    );
  }
}

