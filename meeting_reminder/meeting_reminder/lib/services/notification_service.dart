import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../models/meeting.dart';

@pragma('vm:entry-point')
Future<void> notificationTapBackground(NotificationResponse r) async {
  if (r.actionId == 'snooze') {
    final id = int.tryParse(r.payload ?? '');
    if (id == null) return;
    await NotificationService.initBackground();
    await NotificationService.snoozeById(id, 'Meeting #$id');
  }
}

class NotificationService {
  NotificationService._();

  static final _plugin = FlutterLocalNotificationsPlugin();
  static const _channelId = 'meeting_channel';
  static const _channelName = 'Pengingat Meeting';
  static void Function(NotificationResponse r)? onResponse;

  static AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  static Future<void> init() async {
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Jakarta')); // WIB

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ),
      onDidReceiveNotificationResponse: (r) => onResponse?.call(r),
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );

    await _android?.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelId,
        _channelName,
        description: 'Pengingat sebelum meeting dimulai',
        importance: Importance.max,
      ),
    );
  }

  /// Inisialisasi ringan khusus isolate background.
  static Future<void> initBackground() async {
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ),
    );
  }

  /// Izin notifikasi (Android 13+) dan exact alarm (Android 12+).
  static Future<void> requestPermissions() async {
    final android = _android;
    if (android == null) return;
    await android.requestNotificationsPermission();
    final exact = await android.canScheduleExactNotifications() ?? false;
    if (!exact) await android.requestExactAlarmsPermission();
  }

  static Future<NotificationAppLaunchDetails?> launchDetails() =>
      _plugin.getNotificationAppLaunchDetails();

  static Future<AndroidScheduleMode> _mode() async {
    final exact = await _android?.canScheduleExactNotifications() ?? true;
    return exact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      importance: Importance.max,
      priority: Priority.max,
      actions: [
        AndroidNotificationAction(
          'detail',
          'Lihat Detail',
          showsUserInterface: true,
        ),
        AndroidNotificationAction(
          'snooze',
          'Snooze 10 menit',
          showsUserInterface: false, 
        ),
      ],
    ),
    iOS: DarwinNotificationDetails(),
  );

  static Future<void> _schedule(
    Meeting m,
    DateTime at,
    String title, {
    bool weekly = false,
  }) async {
    await _plugin.zonedSchedule(
      id: m.id!,
      title: title,
      body: '${DateFormat('HH:mm').format(m.dateTime)} - ${m.location}',
      scheduledDate: tz.TZDateTime.from(at, tz.local),
      notificationDetails: _details,
      androidScheduleMode: await _mode(),
      payload: '${m.id}',
      matchDateTimeComponents:
          weekly ? DateTimeComponents.dayOfWeekAndTime : null,
    );
  }

  static Future<bool> scheduleMeeting(Meeting m) async {
    if (!m.weekly && !m.reminderAt.isAfter(DateTime.now())) return false;
    await _schedule(
      m,
      m.reminderAt,
      '${m.title} - ${m.reminderMinutes} menit lagi',
      weekly: m.weekly,
    );
    return true;
  }

  static Future<void> snooze(Meeting m) => _schedule(
        m,
        DateTime.now().add(const Duration(minutes: 10)),
        '(Snooze) ${m.title}',
      );

  
  static Future<void> snoozeById(int id, String title) async {
    final at = DateTime.now().add(const Duration(minutes: 10));
    await _plugin.zonedSchedule(
      id: id,
      title: '(Snooze) $title',
      body: 'Pengingat ulang 10 menit kemudian',
      scheduledDate: tz.TZDateTime.from(at, tz.local),
      notificationDetails: _details,
      androidScheduleMode: await _mode(),
      payload: '$id',
    );
  }

  static Future<void> cancel(int id) => _plugin.cancel(id: id);

  static Future<List<PendingNotificationRequest>> pending() =>
      _plugin.pendingNotificationRequests();
}