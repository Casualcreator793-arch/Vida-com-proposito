import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzd;
import 'package:timezone/timezone.dart' as tz;
import 'store.dart';

class Notify {
  static final _p = FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    tzd.initializeTimeZones();
    await _p.initialize(const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher')));
  }

  static Future<bool> ask() async =>
      await _p
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission() ??
      false;

  static Future<void> cancel(int id) => _p.cancel(id);

  // Agenda (ou cancela) a notificação de um item.
  static Future<void> sync(Item it, bool on) async {
    await _p.cancel(it.id);
    if (!on || it.done || it.when.isBefore(DateTime.now())) return;
    try {
      await _p.zonedSchedule(
        it.id,
        it.title,
        it.cat,
        tz.TZDateTime.from(it.when, tz.local),
        const NotificationDetails(
            android: AndroidNotificationDetails('vcp', 'Lembretes',
                importance: Importance.high, priority: Priority.high)),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (_) {}
  }
}
