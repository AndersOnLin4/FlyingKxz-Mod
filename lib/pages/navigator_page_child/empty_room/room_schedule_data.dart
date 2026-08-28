// Copyright (c) 2026 AndersOnLin4-Design. Licensed under the MIT License.
// See LICENSE-MIT in the repository root for details.

import 'dart:convert';

import 'package:flying_kxz/Model/prefs.dart';

///空教室课表缓存
///结构: {教室名: [课程占用记录]} 记录结构与课表CourseData一致
class RoomScheduleData {
  static Map<String, List<dynamic>> _cache;

  //清掉内存缓存(seed后必须调用，否则旧空表残留)
  static void reload() {
    _cache = null;
  }

  static Map<String, List<dynamic>> all() {
    if (_cache != null) return _cache;
    Map<String, List<dynamic>> m = {};
    String s = Prefs.roomData;
    if (s != null && s.isNotEmpty) {
      try {
        Map<String, dynamic> raw = jsonDecode(s);
        raw.forEach((k, v) {
          if (v is List) m[k] = v;
        });
      } catch (e) {}
    }
    _cache = m;
    return m;
  }

  static void _save() {
    Prefs.roomData = jsonEncode(all());
  }

  ///收录一间教室的占用记录，返回收录条数
  static int add(String room, List<dynamic> records) {
    if (room == null || room.trim().isEmpty) return 0;
    if (records == null || records.isEmpty) return 0;
    all()[room.trim()] = records;
    _save();
    return records.length;
  }

  static void remove(String room) {
    all().remove(room);
    _save();
  }

  //当前教学周(与课表页口径一致)
  static int currentWeek() {
    String adm = Prefs.admissionDate;
    if (adm == null) return 1;
    try {
      DateTime d = DateTime.parse(adm);
      int w = DateTime.now().difference(d).inDays ~/ 7 + 1;
      if (w < 1 || w > 25) w = 1;
      return w;
    } catch (e) {
      return 1;
    }
  }

  ///教室在 星期weekday 第start~end节 第week周 是否空闲
  static bool isFree(List<dynamic> records, int weekday, int start, int end,
      int week) {
    for (var rec in records) {
      if (rec['weekNum'] != weekday) continue;
      var ls = rec['lessonNum'];
      if (ls == null) continue;
      int du = rec['durationNum'] ?? 2;
      if (ls + du - 1 < start || ls > end) continue;
      List wl = rec['weekList'] ?? [];
      if (wl.contains(week)) return false;
    }
    return true;
  }

  ///返回占用该时段的课程标题(用于展示冲突原因)
  static String busyTitle(
      List<dynamic> records, int weekday, int start, int end, int week) {
    for (var rec in records) {
      if (rec['weekNum'] != weekday) continue;
      var ls = rec['lessonNum'];
      if (ls == null) continue;
      int du = rec['durationNum'] ?? 2;
      if (ls + du - 1 < start || ls > end) continue;
      List wl = rec['weekList'] ?? [];
      if (wl.contains(week)) return (rec['title'] ?? '').toString();
    }
    return '';
  }
}
