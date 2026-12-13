import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../logic/reminder_plan.dart';
import 'store.dart';

class Notifications {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  static Future<void> _queue = Future.value();

  static Future<void> init() async {
    try {
      await _plugin.initialize(const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ));
      _ready = true;
    } catch (_) {
      _ready = false;
    }
  }

  static Future<bool> requestPermission() async {
    if (!_ready) return false;
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? true;
    }
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    return await ios?.requestPermissions(alert: true, sound: true) ?? false;
  }

  /// Calls are chained so two quick saves cannot interleave.
  static Future<void> reschedule(Store store) =>
      _queue = _queue.then((_) => _apply(store)).catchError((_) {});

  static Future<void> _apply(Store store) async {
    if (!_ready) return;
    await _plugin.cancelAll();
    final p = store.profile;
    if (!p.onboarded) return;
    final ar = p.lang == 'ar';
    final hide = p.reminders.hideContent;
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        hide ? 'hala_private' : 'hala',
        ar ? 'التذكيرات' : 'Reminders',
        visibility:
            hide ? NotificationVisibility.secret : NotificationVisibility.public,
      ),
      iOS: const DarwinNotificationDetails(),
    );
    var id = 0;
    for (final n in planReminders(store, DateTime.now())) {
      final body = hide
          ? (ar ? 'عندك تذكير' : 'You have a reminder')
          : (ar ? n.ar : n.en);
      await _plugin.zonedSchedule(
        id++,
        ar ? 'هالة' : 'Hala',
        body,
        // An absolute instant, so no time-zone database is needed.
        tz.TZDateTime.from(n.at, tz.UTC),
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
  }
}
