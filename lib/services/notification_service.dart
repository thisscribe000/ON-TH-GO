import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    try {
      tz_data.initializeTimeZones();

      const androidSettings =
          AndroidInitializationSettings('notification_icon');
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      await _plugin.initialize(
        const InitializationSettings(
          android: androidSettings,
          iOS: iosSettings,
        ),
      );
      _initialized = true;
      if (kDebugMode) debugPrint('NotificationService: initialized');
    } catch (e) {
      if (kDebugMode) debugPrint('NotificationService: init failed — $e');
    }
  }

  Future<void> scheduleFollowUpReminder(
      String followUpId, DateTime dueDate, String contactName) async {
    if (!_initialized) return;
    try {
      final androidDetails = AndroidNotificationDetails(
        'follow_up_channel',
        'Follow-Up Reminders',
        channelDescription: 'Reminders for scheduled follow-up calls',
        importance: Importance.high,
        priority: Priority.high,
        icon: 'notification_icon',
      );
      const iosDetails = DarwinNotificationDetails();

      final scheduledDate = tz.TZDateTime.from(dueDate, tz.local);

      await _plugin.zonedSchedule(
        followUpId.hashCode,
        'Time to reach out',
        contactName,
        scheduledDate,
        NotificationDetails(android: androidDetails, iOS: iosDetails),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('NotificationService: schedule failed — $e');
    }
  }

  Future<void> cancelReminder(String followUpId) async {
    if (!_initialized) return;
    await _plugin.cancel(followUpId.hashCode);
  }
}
