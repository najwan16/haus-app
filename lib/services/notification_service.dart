import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../core/app_constants.dart';
import '../models/haus_models.dart';

class HausNotifications {
  HausNotifications._();
  static final instance = HausNotifications._();
  final plugin = FlutterLocalNotificationsPlugin();
  final taps = StreamController<String>.broadcast();
  bool ready = false;
  int _generation = 0;
  Future<void> cancelAll() async {
    _generation++;
    if (kIsWeb) return;
    await plugin.cancelAll();
  }

  Future<void> init() async {
    if (ready) return;
    if (kIsWeb) {
      ready = true;
      return;
    }
    tz.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      throw Exception(
        'Zona waktu perangkat tidak tersedia. Buka ulang aplikasi untuk mencoba lagi.',
      );
    }
    await plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) {
        if (response.payload != null) taps.add(response.payload!);
      },
    );
    ready = true;
  }

  Future<bool> requestPermission() async {
    if (kIsWeb) return false;
    await init();
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return await plugin
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >()
              ?.requestPermissions(alert: true, badge: true, sound: true) ??
          false;
    }
    return await plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission() ??
        false;
  }

  int notificationId(String id) =>
      id.codeUnits.fold(7, (int n, int c) => ((n * 31 + c) & 0x7fffffff));
  Future<void> scheduleAll(List<WaterSlot> slots) async {
    if (kIsWeb) return;
    final generation = ++_generation;
    await init();
    final info = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(info.identifier));
    if (generation != _generation) return;
    await plugin.cancelAll();
    final now = tz.TZDateTime.now(tz.local);
    // Dated one-shot notifications prevent yesterday's reminder opening today's task.
    // Refresh the next 30 days whenever the app resumes (at most 360 pending alarms).
    for (var offset = 0; offset < HausLimits.notificationDays; offset++) {
      for (final slot in slots) {
        if (generation != _generation) return;
        if (slot.id == null) continue;
        final parts = slot.time.split(':');
        final when = tz.TZDateTime(
          tz.local,
          now.year,
          now.month,
          now.day + offset,
          int.parse(parts[0]),
          int.parse(parts[1]),
        );
        if (!when.isAfter(now)) continue;
        final payload = '${todayKey(when)}|${slot.id}';
        await plugin.zonedSchedule(
          notificationId(payload),
          'HAUS — Saatnya Minum Air',
          'Target ${slot.ml} ml — buka HAUS untuk mengirim bukti.',
          when,
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'haus_reminders',
              'Pengingat minum HAUS',
              channelDescription: 'Jadwal minum air',
              importance: Importance.high,
              priority: Priority.high,
            ),
            iOS: DarwinNotificationDetails(
              presentAlert: true,
              presentBadge: true,
              presentSound: true,
              presentBanner: true,
              presentList: true,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: payload,
        );
      }
    }
  }

  Future<String?> launchPayload() async {
    final details = await plugin.getNotificationAppLaunchDetails();
    return details?.notificationResponse?.payload;
  }
}
