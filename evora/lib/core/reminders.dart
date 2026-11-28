import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../data/models.dart';

/// Pengingat event (notifikasi lokal, tanpa Firebase): H-1 dan 1 jam sebelum mulai.
class Reminders {
  static final _p = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static Future<void> init() async {
    try {
      tzdata.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
      await _p.initialize(const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
            requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
      ));
      _ready = true;
    } catch (_) {
      _ready = false;
    }
  }

  static Future<void> _askPermission() async {
    await _p
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    await _p
        .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);
  }

  // id notifikasi harus int 32-bit
  static int _id(String eventId, int n) => (eventId.hashCode & 0x3fffffff) * 2 + n;

  static Future<void> schedule(EventItem e) async {
    if (!_ready) return;
    await _askPermission();
    final slots = <int, ({Duration before, String text})>{
      0: (before: const Duration(days: 1), text: 'Besok dimulai'),
      1: (before: const Duration(hours: 1), text: '1 jam lagi dimulai'),
    };
    for (final s in slots.entries) {
      final when = e.startAt.subtract(s.value.before);
      if (!when.isAfter(DateTime.now())) continue;
      await _p.zonedSchedule(
        _id(e.id, s.key),
        e.title,
        '${s.value.text} - ${e.orgName}',
        tz.TZDateTime.from(when, tz.local),
        const NotificationDetails(
          android: AndroidNotificationDetails('evora_reminder', 'Pengingat Event',
              importance: Importance.high, priority: Priority.high),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
  }

  static Future<void> cancel(String eventId) async {
    if (!_ready) return;
    await _p.cancel(_id(eventId, 0));
    await _p.cancel(_id(eventId, 1));
  }
}
