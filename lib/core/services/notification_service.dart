import 'dart:io';

import 'package:flutter/foundation.dart';
import 'dart:ui' show Color;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Notificações locais: fim do descanso e lembretes de treino.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const restId = 1001;
  static const reminderBaseId = 2000;

  static const _restChannel = AndroidNotificationDetails(
    'rest_timer',
    'Timer de descanso',
    channelDescription: 'Avisa quando o descanso entre séries termina',
    importance: Importance.high,
    priority: Priority.high,
    category: AndroidNotificationCategory.alarm,
    color: Color.fromARGB(255, 255, 95, 31),
  );

  static const _reminderChannel = AndroidNotificationDetails(
    'workout_reminders',
    'Lembretes de treino',
    channelDescription: 'Lembretes configurados por você',
    importance: Importance.defaultImportance,
    color: Color.fromARGB(255, 255, 95, 31),
  );

  Future<void> init() async {
    if (_ready || kIsWeb) return;
    try {
      tzdata.initializeTimeZones();
      try {
        final info = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(info.identifier));
      } catch (_) {
        tz.setLocalLocation(tz.getLocation('America/Sao_Paulo'));
      }
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_stat_obsidian'),
        windows: WindowsInitializationSettings(
          appName: 'Obsidian Body',
          appUserModelId: 'io.obsidianbody.app',
          guid: '6f1d6c1e-2f43-4b8e-9a52-0b7d3c8e5a11',
        ),
      );
      await _plugin.initialize(settings: settings);
      _ready = true;
    } catch (e) {
      debugPrint('notifications init failed: $e');
    }
  }

  Future<bool> requestPermission() async {
    if (!_ready) await init();
    if (Platform.isAndroid) {
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      final granted = await android?.requestNotificationsPermission() ?? true;
      return granted;
    }
    return true;
  }

  NotificationDetails get _restDetails => const NotificationDetails(android: _restChannel, windows: WindowsNotificationDetails());

  Future<AndroidScheduleMode> _scheduleMode() async {
    if (!Platform.isAndroid) return AndroidScheduleMode.exactAllowWhileIdle;
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final canExact = await android?.canScheduleExactNotifications() ?? false;
    return canExact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  /// Agenda o aviso de fim de descanso.
  Future<void> scheduleRestEnd(Duration after, {String? exerciseName}) async {
    if (!_ready) return;
    try {
      await _plugin.cancel(id: restId);
      await _plugin.zonedSchedule(
        id: restId,
        title: 'Descanso concluído 🔥',
        body: exerciseName == null ? 'Hora da próxima série.' : 'Próxima série: $exerciseName',
        scheduledDate: tz.TZDateTime.now(tz.local).add(after),
        notificationDetails: _restDetails,
        androidScheduleMode: await _scheduleMode(),
      );
    } catch (e) {
      debugPrint('schedule rest failed: $e');
    }
  }

  Future<void> cancelRest() async {
    if (!_ready) return;
    try {
      await _plugin.cancel(id: restId);
    } catch (_) {}
  }

  /// Lembretes semanais: [weekdays] 1=segunda … 7=domingo.
  Future<void> scheduleReminders({required Set<int> weekdays, required int hour, required int minute}) async {
    if (!_ready) return;
    await cancelReminders();
    const details = NotificationDetails(android: _reminderChannel, windows: WindowsNotificationDetails());
    final mode = await _scheduleMode();
    for (final day in weekdays) {
      try {
        await _plugin.zonedSchedule(
          id: reminderBaseId + day,
          title: 'A forja está acesa',
          body: _reminderPhrases[day % _reminderPhrases.length],
          scheduledDate: _nextInstance(day, hour, minute),
          notificationDetails: details,
          androidScheduleMode: mode,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        );
      } catch (e) {
        debugPrint('schedule reminder failed: $e');
      }
    }
  }

  Future<void> cancelReminders() async {
    if (!_ready) return;
    for (var d = 1; d <= 7; d++) {
      try {
        await _plugin.cancel(id: reminderBaseId + d);
      } catch (_) {}
    }
  }

  static const _reminderPhrases = [
    'Pedra bruta não vira obsidiana sem calor. Bora treinar.',
    'O treino de hoje não vai se fazer sozinho.',
    'Pressão constante. Hoje é dia de forja.',
    'O vulcão não tira folga na terça. E você?',
    'Seu próximo PR está esperando.',
    'Calor, pressão, repetição. Vamos.',
    'Uma sessão a mais. Uma camada a mais de obsidiana.',
  ];

  tz.TZDateTime _nextInstance(int weekday, int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var date = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    while (date.weekday != weekday || !date.isAfter(now)) {
      date = date.add(const Duration(days: 1));
    }
    return date;
  }
}
