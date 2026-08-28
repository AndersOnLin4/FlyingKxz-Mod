// Copyright (c) 2026 AndersOnLin4-Design. Licensed under the MIT License.
// See LICENSE-MIT in the repository root for details.

//番茄结束铃声通知(系统通知声音兜底；倒计时改为应用外悬浮窗)
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class PomodoroNotify {
  static FlutterLocalNotificationsPlugin _plugin;
  static bool _inited = false;

  static Future<void> init() async {
    try {
      _plugin = FlutterLocalNotificationsPlugin();
      var initSettings = InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: IOSInitializationSettings());
      await _plugin.initialize(initSettings);
      tzdata.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('Asia/Shanghai'));
      _inited = true;
    } catch (e) {}
  }

  //专注结束铃声提示(系统通知声音)
  static Future<void> ringAtEnd(DateTime when) async {
    if (!_inited || _plugin == null) return;
    try {
      await _plugin.zonedSchedule(
        10,
        '番茄钟',
        '本轮专注结束啦，休息一下吧~',
        tz.TZDateTime.from(when, tz.local),
        NotificationDetails(
            android: AndroidNotificationDetails('pomodoro_channel', '番茄钟',
                channelDescription: '番茄专注倒计时',
                importance: Importance.max,
                priority: Priority.high,
                playSound: true),
            iOS: IOSNotificationDetails()),
        androidAllowWhileIdle: true,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {}
  }

  static void cancelRingAtEnd() {
    try {
      _plugin.cancel(10);
    } catch (e) {}
  }
}