import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../core/device.dart';
import '../domain/reminder_plan.dart';

/// Pengingat harian lewat notifikasi lokal, tanpa internet.
class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;

  /// Pengingat hanya dikirim dari HP.
  static bool get supported => !kIsWeb && !isLaptop;

  static const _channel = AndroidNotificationDetails(
    'pengingat_harian',
    'Pengingat harian',
    channelDescription: 'Jumlah kata yang waktunya diulas',
    importance: Importance.defaultImportance,
    priority: Priority.defaultPriority,
  );

  Future<bool> _init() async {
    if (_ready) return true;
    if (!supported) return false;
    try {
      tzdata.initializeTimeZones();
      try {
        final info = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(info.identifier));
      } catch (_) {
        tz.setLocalLocation(tz.UTC);
      }
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_notifikasi'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      _ready = true;
    } catch (_) {
      _ready = false;
    }
    return _ready;
  }

  /// Minta izin notifikasi. Kalau ditolak, aplikasi tetap berjalan normal.
  Future<bool> requestPermission() async {
    if (!await _init()) return false;
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android != null) {
        return await android.requestNotificationsPermission() ?? false;
      }
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      if (ios != null) {
        return await ios.requestPermissions(alert: true, badge: true) ?? false;
      }
    } catch (_) {}
    return false;
  }

  /// Ganti semua jadwal pengingat.
  Future<void> reschedule(List<ReminderSlot> slots) async {
    if (!await _init()) return;
    try {
      await _plugin.cancelAll();
      for (var i = 0; i < slots.length; i++) {
        final s = slots[i];
        await _plugin.zonedSchedule(
          id: 100 + i,
          scheduledDate: tz.TZDateTime.from(s.at, tz.local),
          notificationDetails: const NotificationDetails(
            android: _channel,
            iOS: DarwinNotificationDetails(),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: 'HAFALIN',
          body: s.body,
        );
      }
    } catch (_) {
      // Gagal menjadwalkan tidak boleh mengganggu pemakaian aplikasi.
    }
  }

  Future<void> cancelAll() async {
    if (!await _init()) return;
    try {
      await _plugin.cancelAll();
    } catch (_) {}
  }
}
