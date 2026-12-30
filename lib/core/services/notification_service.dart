import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../domain/entities/enums.dart';
import '../../domain/entities/plan.dart';

const _readyAction = 'ready';
const _notReadyAction = 'not_ready';
const _workoutCategory = 'workout_ready';

const motivations = [
  'ولا يهمك. حتى 10 دقائق حركة اليوم أفضل من لا شيء.',
  'الراحة جزء من التمرين. نكمل غدًا بإذن الله.',
  'خطوة صغيرة اليوم تكفي. جرب تمشي 15 دقيقة.',
  'الثبات أهم من الكمال. رفّاع بانتظارك.',
  'اسمع جسمك اليوم، وارجع أقوى في الحصة القادمة.',
];

String randomMotivation() => motivations[Random().nextInt(motivations.length)];

/// Runs in a background isolate when the user taps «لا» on the lock screen.
@pragma('vm:entry-point')
Future<void> notificationBackgroundHandler(NotificationResponse r) async {
  if (r.actionId == _notReadyAction) {
    final plugin = FlutterLocalNotificationsPlugin();
    await plugin.initialize(
      const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher'), iOS: DarwinInitializationSettings()),
    );
    await NotificationService.showMotivation(plugin);
  }
}

class NotificationService {
  final _plugin = FlutterLocalNotificationsPlugin();
  final _routes = StreamController<String>.broadcast();
  String? launchRoute;

  /// Routes to open when a notification is tapped (e.g. '/workout').
  Stream<String> get routes => _routes.stream;

  Future<void> init() async {
    if (kIsWeb) return; // the web version has no local notifications yet
    tzdata.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation(await FlutterTimezone.getLocalTimezone()));
    } catch (_) {}

    final darwin = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
      notificationCategories: [
        DarwinNotificationCategory(
          _workoutCategory,
          actions: [
            DarwinNotificationAction.plain(_readyAction, 'نعم', options: {DarwinNotificationActionOption.foreground}),
            DarwinNotificationAction.plain(_notReadyAction, 'لا'),
          ],
        ),
      ],
    );
    await _plugin.initialize(
      InitializationSettings(android: const AndroidInitializationSettings('@mipmap/ic_launcher'), iOS: darwin),
      onDidReceiveNotificationResponse: _onResponse,
      onDidReceiveBackgroundNotificationResponse: notificationBackgroundHandler,
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    final resp = launch?.notificationResponse;
    if ((launch?.didNotificationLaunchApp ?? false) && resp != null && resp.actionId != _notReadyAction) {
      launchRoute = resp.actionId == _readyAction ? '/workout' : resp.payload;
    }
  }

  void _onResponse(NotificationResponse r) {
    if (r.actionId == _notReadyAction) {
      showMotivation(_plugin);
      return;
    }
    if (r.actionId == _readyAction) {
      _routes.add('/workout');
      return;
    }
    final p = r.payload;
    if (p != null && p.isNotEmpty) _routes.add(p);
  }

  static Future<void> showMotivation(FlutterLocalNotificationsPlugin plugin) => plugin.show(
    9999,
    'رفّاع',
    randomMotivation(),
    const NotificationDetails(
      android: AndroidNotificationDetails('raffa_soft', 'رسائل لطيفة', importance: Importance.low, priority: Priority.low),
      iOS: DarwinNotificationDetails(presentSound: false),
    ),
  );

  Future<bool> requestPermission() async {
    if (kIsWeb) return false;
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    final a = await android?.requestNotificationsPermission();
    final i = await ios?.requestPermissions(alert: true, sound: true, badge: true);
    return a ?? i ?? false;
  }

  static const _workoutBase = 100; // ids 101..107
  static const _waterBase = 200; // ids 200..219

  /// One weekly notification per training day at the user's training time.
  Future<void> scheduleWorkouts(WeeklyPlan plan, int hour, int minute) async {
    if (kIsWeb) return;
    for (var d = 1; d <= 7; d++) {
      await _plugin.cancel(_workoutBase + d);
    }
    for (final e in plan.days.entries) {
      await _schedule(
        id: _workoutBase + e.key,
        title: 'مستعد لتمرينك؟',
        body: '${e.value.type.label} • ${e.value.estMinutes} دقيقة تقريبًا',
        when: _next(e.key, hour, minute),
        match: DateTimeComponents.dayOfWeekAndTime,
        payload: '/home?ready=1',
        details: const NotificationDetails(
          android: AndroidNotificationDetails(
            'raffa_workout',
            'تذكير التمرين',
            importance: Importance.high,
            priority: Priority.high,
            actions: [
              AndroidNotificationAction(_readyAction, 'نعم', showsUserInterface: true),
              AndroidNotificationAction(_notReadyAction, 'لا', cancelNotification: true),
            ],
          ),
          iOS: DarwinNotificationDetails(categoryIdentifier: _workoutCategory),
        ),
      );
    }
  }

  Future<void> cancelWorkouts() async {
    if (kIsWeb) return;
    for (var d = 1; d <= 7; d++) {
      await _plugin.cancel(_workoutBase + d);
    }
  }

  /// Daily water reminders every [intervalHours] between 9:00 and 21:00.
  Future<void> scheduleWater({required bool enabled, int intervalHours = 2}) async {
    if (kIsWeb) return;
    for (var i = 0; i < 20; i++) {
      await _plugin.cancel(_waterBase + i);
    }
    if (!enabled) return;
    var i = 0;
    for (var h = 9; h <= 21; h += intervalHours) {
      final now = tz.TZDateTime.now(tz.local);
      var t = tz.TZDateTime(tz.local, now.year, now.month, now.day, h);
      if (t.isBefore(now)) t = t.add(const Duration(days: 1));
      await _schedule(
        id: _waterBase + i++,
        title: 'وقت الماء 💧',
        body: 'كوب ماء الآن يقربك من هدفك اليوم.',
        when: t,
        match: DateTimeComponents.time,
        payload: '/water',
        details: const NotificationDetails(
          android: AndroidNotificationDetails('raffa_water', 'تذكير الماء', importance: Importance.defaultImportance),
          iOS: DarwinNotificationDetails(),
        ),
      );
    }
  }

  Future<void> _schedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime when,
    required DateTimeComponents match,
    required String payload,
    required NotificationDetails details,
  }) async {
    Future<void> go(AndroidScheduleMode mode) => _plugin.zonedSchedule(
      id,
      title,
      body,
      when,
      details,
      androidScheduleMode: mode,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: match,
      payload: payload,
    );
    try {
      await go(AndroidScheduleMode.exactAllowWhileIdle);
    } catch (e) {
      debugPrint('exact alarm unavailable, falling back: $e');
      await go(AndroidScheduleMode.inexactAllowWhileIdle);
    }
  }

  tz.TZDateTime _next(int weekday, int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var t = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    while (t.weekday != weekday || t.isBefore(now)) {
      t = t.add(const Duration(days: 1));
    }
    return t;
  }
}
