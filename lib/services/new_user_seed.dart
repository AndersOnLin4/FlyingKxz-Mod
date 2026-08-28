// Copyright (c) 2026 AndersOnLin4-Design. Licensed under the MIT License.
// See LICENSE-MIT in the repository root for details.

//新用户功能前探：首启时预置示例数据(幂等，仅空数据时写入)
import 'dart:convert';
import 'dart:math';

import 'package:flying_kxz/Model/global.dart';
import 'package:flying_kxz/Model/prefs.dart';
import 'package:flying_kxz/pages/navigator_page_child/todo/todo_data.dart';

void seedForNewUser() {
  //===== 待办：三种周期 + 两个普通 + 一个今日已完成周期 =====
  if (Prefs.todoData == null || Prefs.todoData.isEmpty) {
    var now = DateTime.now();
    var list = <TodoData>[];
    String two(int x) => x < 10 ? '0' + x.toString() : x.toString();
    list.add(TodoData(
        title: '每日背单词30个',
        repeatType: 1,
        priority: 2,
        deadline: DateTime(now.year, now.month, now.day, 22, 0)));
    list.add(TodoData(
        title: '每周健身3次',
        repeatType: 2,
        priority: 1,
        deadline: now
            .add(Duration(days: 6 - now.weekday))
            .add(Duration(hours: 20 - now.hour, minutes: -now.minute))));
    list.add(TodoData(
        title: '每月读书1本',
        repeatType: 3,
        priority: 1,
        deadline: DateTime(now.year, now.month + 1, 0, 23, 59)));
    //示例：今日已完成的周期任务(展示"今天已完成~")
    var done = TodoData(title: '今日晨跑', repeatType: 1, priority: 0,
        deadline: DateTime(now.year, now.month, now.day, 23, 59));
    done.done = true;
    done.doneTime = now;
    list.add(done);
    list.add(TodoData(title: '整理桌面', priority: 0));
    list.add(TodoData(
        title: '预习高数第三章',
        priority: 1,
        deadline: now.add(Duration(days: 3, hours: 20 - now.hour))));
    Global.todoList = list;
    Prefs.todoData = TodoData.todoJsonEncode(list);
  }

  //===== 课程：随机4周示例课表 =====
  if (Prefs.courseData == null || Prefs.courseData.isEmpty) {
    var rnd = Random();
    List<Map<String, dynamic>> courses = [];
    //星期[1..5]内随机一天，节次随机选，周次在1~4中随机子集
    List<String> courseNames = [
      '高等数学', '大学英语', '大学物理', '程序设计基础', '线性代数', '形势与政策'
    ];
    List<String> locations = [
      '博1-A101', '博1-B201', '博2-A302', '博3-C105', '博4-B208', '博5-A401'
    ];
    List<String> teachers = [
      '张伟', '李娜', '王强', '刘洋', '陈静', '杨帆'
    ];
    for (int i = 0; i < 6; i++) {
      //1~4周随机子集(至少2周)
      List<int> weeks = [];
      for (int w = 1; w <= 4; w++) {
        if (rnd.nextInt(100) < 70) weeks.add(w);
      }
      if (weeks.length < 2) weeks = [1, 2];
      courses.add({
        'title': courseNames[i],
        'location': locations[i],
        'teacher': teachers[i],
        'credit': '3.0',
        'weekList': weeks,
        'weekNum': rnd.nextInt(5) + 1,
        'lessonNum': rnd.nextInt(5) * 2 + 1,
        'durationNum': 2,
        'remark': '',
      });
    }
    Prefs.courseData = jsonEncode(courses);
  }

  //===== 考试：两门近期考试 =====
  if (Prefs.examData == null || Prefs.examData.isEmpty) {
    var now = DateTime.now();
    String two(int x) => x < 10 ? '0' + x.toString() : x.toString();
    List<Map<String, dynamic>> exams = [];
    for (int i = 0; i < 2; i++) {
      DateTime d = now.add(Duration(days: i == 0 ? 14 : 30));
      exams.add({
        'courseName': i == 0 ? '高等数学' : '大学英语',
        'location': i == 0 ? '博1-C104' : '博4-C308',
        'dateTime': '${d.year}-${two(d.month)}-${two(d.day)}(10:00-12:00)',
        'year': d.year,
        'month': d.month,
        'day': d.day,
        'out': false,
        'diy': true,
      });
    }
    Prefs.examData = jsonEncode(exams);
  }
}