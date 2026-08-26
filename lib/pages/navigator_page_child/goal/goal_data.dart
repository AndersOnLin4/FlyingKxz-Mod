// Copyright (c) 2026 AndersOnLin4-Design. Licensed under the MIT License.
// See LICENSE-MIT in the repository root for details.

import 'dart:convert';

import 'package:flying_kxz/Model/global.dart';
import 'package:flying_kxz/Model/prefs.dart';

/// 目标数据模型
/// type : 0日目标 1周目标 2月目标 3学期目标
/// category : 分类(学习/生活/工作/其他...)
/// deadline : 学期目标的截止日期，其余类型自动推算
class GoalData {
  int id;//唯一标识(创建时间戳)
  String title;//目标内容
  int type;//目标类型
  String category;//分类
  DateTime deadline;//截止日期
  bool done;//是否完成
  DateTime doneTime;//完成时间
  bool archived;//是否归档
  static List<String> get typeNames => ['日', '周', '月', '学期'];
  static List<String> get typeFullNames => ['今日目标', '本周目标', '本月目标', '学期目标'];
  static List<String> get categoryNames => ['学习', '生活', '工作', '竞赛', '考证', '其他'];

  GoalData({
    this.id,
    this.title,
    this.type = 0,
    this.category = '学习',
    this.deadline,
    this.done = false,
    this.doneTime,
    this.archived = false,
  }) {
    id = id ?? DateTime.now().millisecondsSinceEpoch;
    title = title ?? '';
    category = category ?? '学习';
    deadline = deadline ?? _autoDeadline(type);
    if (done && doneTime == null) doneTime = DateTime.now();
  }

  //按类型自动计算默认截止日期
  static DateTime _autoDeadline(int goalType) {
    DateTime nowDate = DateTime.now();
    switch (goalType) {
      case 0:
        return DateTime(nowDate.year, nowDate.month, nowDate.day, 23, 59);
      case 1:
        return DateTime(nowDate.year, nowDate.month, nowDate.day, 23, 59)
            .add(Duration(days: 7 - nowDate.weekday));
      case 2:
        return DateTime(nowDate.year, nowDate.month + 1, 1)
            .subtract(Duration(minutes: 1));
      default:
        return DateTime(nowDate.year + 1, 1, 1).subtract(Duration(minutes: 1));
    }
  }

  //是否已过期(未完成且超过截止日期)
  bool get overdue =>
      !done && deadline != null && deadline.isBefore(DateTime.now());

  //总时长(分钟)
  int get totalMinutes {
    if (deadline == null) return 1;
    DateTime start;
    DateTime nowDate = DateTime.now();
    switch (type) {
      case 0:
        start = DateTime(nowDate.year, nowDate.month, nowDate.day);
        break;
      case 1:
        start = DateTime(nowDate.year, nowDate.month, nowDate.day)
            .subtract(Duration(days: nowDate.weekday - 1));
        break;
      case 2:
        start = DateTime(nowDate.year, nowDate.month, 1);
        break;
      default:
        start = doneTime ?? nowDate.subtract(Duration(days: 7));
        break;
    }
    int minutes = deadline.difference(start).inMinutes;
    return minutes <= 0 ? 1 : minutes;
  }

  //已过去的时间占比0~1(用于进度条倒计时)
  double get elapsedPercent {
    if (done) return 1.0;
    if (overdue) return 1.0;
    DateTime nowDate = DateTime.now();
    int left = deadline.difference(nowDate).inMinutes;
    double percent = 1 - (left < 0 ? 0 : left) / totalMinutes;
    if (percent < 0) percent = 0;
    if (percent > 1) percent = 1;
    return percent;
  }

  //剩余天数文本
  String get timeLeftText {
    if (done) return '已完成';
    DateTime nowDate = DateTime.now();
    int daysLeft = DateTime(deadline.year, deadline.month, deadline.day)
            .difference(DateTime(nowDate.year, nowDate.month, nowDate.day))
            .inDays;
    bool isToday = deadline.year == nowDate.year &&
        deadline.month == nowDate.month &&
        deadline.day == nowDate.day;
    if (isToday) {
      return '今天 ${_two(deadline.hour)}:${_two(deadline.minute)} 截止';
    }
    if (overdue) return '已过期';
    return '剩余 $daysLeft 天';
  }

  String _two(int num) => num < 10 ? '0' + num.toString() : num.toString();

  static String goalJsonEncode(List<GoalData> list) {
    var l = [];
    for (var item in list) {
      l.add(item.toJson());
    }
    return jsonEncode(l);
  }

  static List<GoalData> goalJsonDecode(String prefs) {
    List<dynamic> list = jsonDecode(prefs);
    List<GoalData> result = [];
    for (var item in list) {
      result.add(new GoalData(
          id: item['id'],
          title: item['title'],
          type: item['type'] ?? 0,
          category: item['category'] ?? '学习',
          deadline:
              item['deadline'] == null ? null : DateTime.parse(item['deadline']),
          done: item['done'] ?? false,
          doneTime:
              item['doneTime'] == null ? null : DateTime.parse(item['doneTime']),
          archived: item['archived'] ?? false));
    }
    return result;
  }

  Map<String, dynamic> toJson() {
    var map = <String, dynamic>{};
    map['id'] = id;
    map['title'] = title;
    map['type'] = type;
    map['category'] = category;
    map['deadline'] = deadline?.toIso8601String();
    map['done'] = done;
    map['doneTime'] = doneTime?.toIso8601String();
    map['archived'] = archived;
    return map;
  }

  //保存到本地
  static void saveAll(List<GoalData> list) {
    Global.goalList = list;
    Prefs.goalData = GoalData.goalJsonEncode(list);
  }
}
