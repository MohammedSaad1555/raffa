import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../presentation/providers.dart';
import '../presentation/screens/achievements/achievements_screen.dart';
import '../presentation/screens/auth/auth_screens.dart';
import '../presentation/screens/exercise/exercise_detail_screen.dart';
import '../presentation/screens/home/home_screen.dart';
import '../presentation/screens/home/shell.dart';
import '../presentation/screens/library/library_screen.dart';
import '../presentation/screens/schedule/day_edit_screen.dart';
import '../presentation/screens/nutrition/nutrition_screen.dart';
import '../presentation/screens/onboarding/onboarding_screen.dart';
import '../presentation/screens/paywall/paywall_screen.dart';
import '../presentation/screens/plan/plan_review_screen.dart';
import '../presentation/screens/profile/profile_screen.dart';
import '../presentation/screens/progress/progress_screen.dart';
import '../presentation/screens/schedule/schedule_screen.dart';
import '../presentation/screens/settings/settings_screen.dart';
import '../presentation/screens/schedule/week_builder_screen.dart';
import '../presentation/screens/setup/setup_screen.dart';
import '../presentation/screens/splash/splash_screen.dart';
import '../presentation/screens/water/water_screen.dart';
import '../presentation/screens/workout/workout_screen.dart';
import '../presentation/screens/workout/workout_summary_screen.dart';

final splashDoneProvider = StateProvider<bool>((_) => false);

/// Bridges Riverpod state to GoRouter so navigation follows app state (no duplicated setup screens).
class RouterNotifier extends ChangeNotifier {
  final Ref ref;
  RouterNotifier(this.ref) {
    ref.listen(splashDoneProvider, (_, __) => notifyListeners());
    ref.listen(settingsProvider, (_, __) => notifyListeners());
    ref.listen(profileProvider, (_, __) => notifyListeners());
    ref.listen(planProvider, (_, __) => notifyListeners());
    ref.listen(authStateProvider, (_, __) => notifyListeners());
    ref.listen(restoringProvider, (_, __) => notifyListeners());
  }

  static const _gate = {'/splash', '/onboarding', '/login', '/register', '/setup', '/plan-review'};

  String? redirect(BuildContext context, GoRouterState state) {
    final loc = state.matchedLocation;
    if (!ref.read(splashDoneProvider)) return loc == '/splash' ? null : '/splash';
    if (!ref.read(settingsProvider).onboardingSeen) return loc == '/onboarding' ? null : '/onboarding';
    final user = ref.read(authStateProvider).valueOrNull;
    if (user == null) return (loc == '/login' || loc == '/register') ? null : '/login';
    if (ref.read(restoringProvider)) return null; // stay on the login screen (it shows a spinner)
    final profile = ref.read(profileProvider);
    final editing = state.uri.queryParameters['edit'] == '1';
    if (profile == null) return loc == '/setup' ? null : '/setup';
    if (ref.read(planProvider) == null) return loc == '/plan-review' ? null : '/plan-review';
    if (_gate.contains(loc) && !(editing && loc == '/setup') && !(loc == '/plan-review' && state.uri.queryParameters['regen'] == '1')) {
      return '/home';
    }
    return null;
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final notifier = RouterNotifier(ref);
  final router = GoRouter(
    initialLocation: '/splash',
    refreshListenable: notifier,
    redirect: notifier.redirect,
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingScreen()),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, __) => const RegisterScreen()),
      GoRoute(
        path: '/setup',
        builder: (_, s) => SetupScreen(editing: s.uri.queryParameters['edit'] == '1'),
      ),
      GoRoute(path: '/plan-review', builder: (_, __) => const PlanReviewScreen()),
      StatefulShellRoute.indexedStack(
        builder: (_, __, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (_, s) => HomeScreen(askReady: s.uri.queryParameters['ready'] == '1'),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/schedule', builder: (_, __) => const ScheduleScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/progress', builder: (_, __) => const ProgressScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/nutrition', builder: (_, __) => const NutritionScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen())],
          ),
        ],
      ),
      GoRoute(path: '/workout', builder: (_, __) => const WorkoutScreen()),
      GoRoute(
        path: '/summary/:id',
        builder: (_, s) =>
            WorkoutSummaryScreen(sessionId: s.pathParameters['id']!, newAchievements: (s.extra as List<String>?) ?? const []),
      ),
      GoRoute(
        path: '/exercise/:id',
        builder: (_, s) => ExerciseDetailScreen(id: s.pathParameters['id']!, day: int.tryParse(s.uri.queryParameters['day'] ?? '')),
      ),
      GoRoute(path: '/water', builder: (_, __) => const WaterScreen()),
      GoRoute(path: '/library', builder: (_, s) => LibraryScreen(day: int.tryParse(s.uri.queryParameters['day'] ?? ''))),
      GoRoute(path: '/day/:d', builder: (_, s) => DayEditScreen(day: int.parse(s.pathParameters['d']!))),
      GoRoute(path: '/week-builder', builder: (_, __) => const WeekBuilderScreen()),
      GoRoute(path: '/achievements', builder: (_, __) => const AchievementsScreen()),
      GoRoute(path: '/settings', builder: (_, __) => const SettingsScreen()),
      GoRoute(path: '/paywall', builder: (_, __) => const PaywallScreen()),
    ],
  );
  // Notification taps → routes.
  final sub = ref.read(notificationsProvider).routes.listen(router.go);
  ref.onDispose(() {
    unawaited(sub.cancel());
    router.dispose();
  });
  return router;
});
