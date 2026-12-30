import 'package:firebase_analytics/firebase_analytics.dart';

/// Product analytics. Never send health values or PII — only events and coarse buckets.
abstract interface class AnalyticsService {
  Future<void> log(String event, [Map<String, Object>? params]);
  Future<void> setUser(String? uid);
}

class FirebaseAnalyticsService implements AnalyticsService {
  final _fa = FirebaseAnalytics.instance;
  @override
  Future<void> log(String event, [Map<String, Object>? params]) => _fa.logEvent(name: event, parameters: params);
  @override
  Future<void> setUser(String? uid) => _fa.setUserId(id: uid);
}

class NoopAnalyticsService implements AnalyticsService {
  @override
  Future<void> log(String event, [Map<String, Object>? params]) async {}
  @override
  Future<void> setUser(String? uid) async {}
}
