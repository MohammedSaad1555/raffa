import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'core/config/env.dart';
import 'core/services/analytics_service.dart';
import 'core/services/notification_service.dart';
import 'core/services/remote_coach_service.dart';
import 'core/services/subscription_service.dart';
import 'data/local/local_store.dart';
import 'data/remote/auth_repositories.dart';
import 'data/remote/firestore_sync.dart';
import 'presentation/providers.dart';

/// Composition root: wires infrastructure implementations into the provider graph.
Future<List<Override>> bootstrap() async {
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await Hive.initFlutter();
  final store = await LocalStore.open();

  var firebaseReady = false;
  try {
    // Requires google-services.json / GoogleService-Info.plist (run `flutterfire configure`).
    await Firebase.initializeApp();
    FirebaseFirestore.instance.settings = const Settings(persistenceEnabled: true);
    firebaseReady = true;
  } catch (e) {
    if (kReleaseMode && !Env.personal) rethrow; // a store build must have a real backend
    debugPrint('⚠️ Firebase not configured — running in local development mode.');
  }

  final notifications = NotificationService();
  await notifications.init();
  final subscriptions = SubscriptionService();
  await subscriptions.init();

  return [
    localStoreProvider.overrideWithValue(store),
    authRepoProvider.overrideWithValue(firebaseReady ? FirebaseAuthRepository() : LocalAuthRepository(store)),
    remoteSyncProvider.overrideWithValue(firebaseReady ? FirestoreSync() : NoopSync()),
    analyticsProvider.overrideWithValue(firebaseReady ? FirebaseAnalyticsService() : NoopAnalyticsService()),
    notificationsProvider.overrideWithValue(notifications),
    subscriptionProvider.overrideWithValue(subscriptions),
    remoteCoachProvider.overrideWithValue(RemoteCoachService(available: firebaseReady)),
  ];
}
