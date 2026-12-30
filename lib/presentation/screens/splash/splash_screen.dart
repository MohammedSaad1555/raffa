import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../providers.dart';
import '../../widgets/brand.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});
  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    final minDelay = Future<void>.delayed(const Duration(milliseconds: 1200));
    try {
      final user = await ref.read(authStateProvider.future).timeout(const Duration(seconds: 4));
      if (user != null) {
        await ref.read(subscriptionProvider).identify(user.uid);
        await ref.read(analyticsProvider).setUser(user.uid);
        await ref.read(actionsProvider).restoreIfNeeded();
      }
    } catch (_) {
      // Signed in but no local data and the cloud is unreachable: back to login (which explains)
      // instead of an empty setup that could overwrite the saved profile.
      if (ref.read(profileProvider) == null) await ref.read(authRepoProvider).signOut();
    }
    await minDelay;
    if (!mounted) return;
    final n = ref.read(notificationsProvider);
    final launch = n.launchRoute;
    n.launchRoute = null;
    final router = GoRouter.of(context);
    ref.read(splashDoneProvider.notifier).state = true;
    // App opened from a notification: continue to that screen once the gate allows it.
    if (launch != null) WidgetsBinding.instance.addPostFrameCallback((_) => router.go(launch));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fade = CurvedAnimation(parent: _c, curve: Curves.easeOut);
    return Scaffold(
      body: GlowBackdrop(
        center: Alignment.center,
        radius: .7,
        child: Center(
          child: FadeTransition(
            opacity: fade,
            child: ScaleTransition(
              scale: Tween(begin: .94, end: 1.0).animate(fade),
              child: const RaffaWordmark(logo: 104, title: 46),
            ),
          ),
        ),
      ),
    );
  }
}

/// Kept for existing call sites: the brand mark is now the "R" monogram.
class RaffaMark extends StatelessWidget {
  final double size;
  final bool glow;
  const RaffaMark({super.key, this.size = 64, this.glow = true});
  @override
  Widget build(BuildContext context) => RaffaLogo(size: size, glow: glow);
}
