// Copyright (c) 2026 AndersOnLin4-Design. Licensed under the MIT License.
// See LICENSE-MIT in the repository root for details.

//矿信助使用时长统计(前台秒级累计，按天持久化)
import 'dart:convert';

import 'package:flying_kxz/Model/prefs.dart';

class UsageTracker {
  static DateTime _sessionStart;

  //首次启动时间(用于"全部"统计基准)
  static DateTime get firstLaunch {
    String s = Prefs.firstLaunch;
    if (s == null || s.isEmpty) {
      String now = DateTime.now().toIso8601String();
      Prefs.firstLaunch = now;
      return DateTime.now();
    }
    DateTime d = DateTime.tryParse(s);
    return d ?? DateTime.now();
  }

  //App回到前台：开始计时
  static void onResume() {
    _sessionStart = DateTime.now();
  }

  //App进入后台/退出：累计本次时长
  static void onPause() {
    _accumulate();
    _sessionStart = null;
  }

  static void _accumulate() {
    if (_sessionStart == null) return;
    int sec = DateTime.now().difference(_sessionStart).inSeconds;
    _sessionStart = null;
    if (sec <= 0) return;
    Map<String, dynamic> m = _daily();
    String key = _todayKey();
    m[key] = ((m[key] ?? 0) as int) + sec;
    //只保留最近90天，防膨胀
    DateTime now = DateTime.now();
    List<String> stale = [];
    m.forEach((k, v) {
      DateTime d = DateTime.tryParse(k);
      if (d != null && now.difference(d).inDays > 90) stale.add(k);
    });
    for (var k in stale) {
      m.remove(k);
    }
    Prefs.usageDaily = jsonEncode(m);
    Prefs.usageTotal = (Prefs.usageTotal ?? 0) + sec;
  }

  static Map<String, dynamic> _daily() {
    String s = Prefs.usageDaily;
    if (s == null || s.isEmpty) return {};
    try {
      return jsonDecode(s);
    } catch (e) {
      return {};
    }
  }

  static String _todayKey() {
    var n = DateTime.now();
    String two(int x) => x < 10 ? '0' + x.toString() : x.toString();
    return '${n.year}-${two(n.month)}-${two(n.day)}';
  }

  //当前会话已累计秒数(未落盘的前台时长)
  static int _liveSeconds() {
    if (_sessionStart == null) return 0;
    int sec = DateTime.now().difference(_sessionStart).inSeconds;
    return sec > 0 ? sec : 0;
  }

  //某时间段的累计使用秒数(含当前实时会话)
  static int secondsInRange(DateTime start, DateTime end) {
    int total = 0;
    _daily().forEach((k, v) {
      DateTime d = DateTime.tryParse(k);
      if (d != null && !d.isBefore(start) && !d.isAfter(end)) {
        total += ((v as num) ?? 0).toInt();
      }
    });
    String today = _todayKey();
    DateTime todayD = DateTime.tryParse(today);
    if (todayD != null && !todayD.isBefore(start) && !todayD.isAfter(end)) {
      total += _liveSeconds();
    }
    return total;
  }

  static int get totalSeconds => Prefs.usageTotal ?? 0;

  //秒 → "X小时Y分"
  static String formatSeconds(int sec) {
    if (sec < 60) return '$sec秒';
    if (sec < 3600) return '${sec ~/ 60}分${sec % 60}秒';
    int h = sec ~/ 3600;
    int m = (sec % 3600) ~/ 60;
    return '$h小时$m分';
  }
}