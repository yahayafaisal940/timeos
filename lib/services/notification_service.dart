// lib/services/notification_service.dart
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;
import '../models/models.dart';

class NotificationService {
  static final NotificationService instance = NotificationService._();
  NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const _taskChannelId = 'timeos_tasks';
  static const _lectureChannelId = 'timeos_lectures';
  static const _pomoChannelId = 'timeos_pomo';

  Future<void> init() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    try {
      final tzInfo = await FlutterTimezone.getLocalTimezone();
      final tzName = tzInfo is String ? tzInfo : (tzInfo as dynamic).name;
      if (tzName is! String || tzName.isEmpty) {
        throw StateError('Invalid timezone name');
      }
      tz.setLocalLocation(tz.getLocation(tzName));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(
      android: android,
    );
    await _plugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (_) {},
    );

    final androidImpl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    await androidImpl
        ?.createNotificationChannel(const AndroidNotificationChannel(
      _taskChannelId,
      'Task Reminders',
      description: 'Alarms for your to-do deadlines',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    ));
    await androidImpl
        ?.createNotificationChannel(const AndroidNotificationChannel(
      _lectureChannelId,
      'Lecture Reminders',
      description: 'Reminders before your lectures start',
      importance: Importance.high,
      playSound: true,
    ));
    await androidImpl
        ?.createNotificationChannel(const AndroidNotificationChannel(
      _pomoChannelId,
      'Pomodoro',
      description: 'Pomodoro session notifications',
      importance: Importance.defaultImportance,
    ));
    await androidImpl?.requestNotificationsPermission();
    _initialized = true;
  }

  // ── TASK ALARM ────────────────────────────────────────────────────────────

  Future<void> scheduleTaskAlarm(Task task) async {
    await init();
    if (task.id == null || task.alarmDateTime == null) return;
    final dt = task.alarmDateTime!;
    if (dt.isBefore(DateTime.now())) return;

    await _plugin.zonedSchedule(
      id: _taskId(task.id!),
      title: '⏰ Task Due: ${task.title}',
      body: task.dueTime != null
          ? 'Due at ${_fmt12(task.dueTime!)}'
          : 'Due today',
      scheduledDate: _toTZ(dt),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _taskChannelId,
          'Task Reminders',
          importance: Importance.max,
          priority: Priority.max,
          fullScreenIntent: true,
          category: AndroidNotificationCategory.alarm,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dateAndTime,
    );
  }

  Future<void> cancelTaskAlarm(int taskId) async {
    await init();
    await _plugin.cancel(id: _taskId(taskId));
  }

  // ── LECTURE REMINDER ──────────────────────────────────────────────────────

  Future<void> scheduleLectureReminder(
      LectureSlot slot, int minutesBefore) async {
    await init();
    if (slot.id == null) return;
    final next = _nextOccurrence(slot.day, slot.startTime);
    if (next == null) return;
    final remind = next.subtract(Duration(minutes: minutesBefore));
    if (remind.isBefore(DateTime.now())) return;

    await _plugin.zonedSchedule(
      id: _lectureId(slot.id!),
      title: '📚 ${slot.courseCode} in ${minutesBefore}min',
      body: '${slot.courseName} · ${slot.room} · ${_fmt12(slot.startTime)}',
      scheduledDate: _toTZ(remind),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _lectureChannelId,
          'Lecture Reminders',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dateAndTime,
    );
  }

  Future<void> cancelLectureReminder(int lectureId) async {
    await init();
    await _plugin.cancel(id: _lectureId(lectureId));
  }

  Future<void> rescheduleAll(List<LectureSlot> lectures) async {
    for (final l in lectures) {
      await cancelLectureReminder(l.id!);
      if (l.reminderMinutes != null) {
        await scheduleLectureReminder(l, l.reminderMinutes!);
      }
    }
  }

  // ── POMODORO NOTIFICATION ─────────────────────────────────────────────────

  Future<void> showPomoComplete(
      String taskTitle, int session, int total) async {
    await init();
    await _plugin.show(
      id: 9000,
      title: session >= total
          ? '🎉 All sessions done!'
          : '🍅 Session $session/$total complete',
      body: session >= total
          ? '"$taskTitle" is finished. Great work!'
          : 'Take a short break, then continue.',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _pomoChannelId,
          'Pomodoro',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      ),
    );
  }

  // ── HELPERS ───────────────────────────────────────────────────────────────

  int _taskId(int id) => 1000 + id;
  int _lectureId(int id) => 5000 + id;

  tz.TZDateTime _toTZ(DateTime dt) => tz.TZDateTime.from(dt, tz.local);

  DateTime? _nextOccurrence(String day, String startTime) {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday'
    ];
    final target = days.indexOf(day);
    if (target < 0) return null;
    final now = DateTime.now();
    final parts = startTime.split(':');
    final h = int.parse(parts[0]);
    final m = int.parse(parts[1]);
    for (int i = 0; i < 7; i++) {
      final d = now.add(Duration(days: i));
      if (d.weekday - 1 == target) {
        final candidate = DateTime(d.year, d.month, d.day, h, m);
        if (candidate.isAfter(now)) return candidate;
      }
    }
    return null;
  }

  String _fmt12(String t) {
    final p = t.split(':');
    final h = int.parse(p[0]);
    return '${h % 12 == 0 ? 12 : h % 12}:${p[1]} ${h >= 12 ? 'PM' : 'AM'}';
  }
}
