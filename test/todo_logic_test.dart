//待办数据层边界测试(真实TodoData + SharedPreferences mock)
//覆盖: 周期收纳状态 / 计数 / 完成日志 / CSV导出 / 月末锚定 / 补生成 / 延期拦截
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flying_kxz/Model/global.dart';
import 'package:flying_kxz/Model/prefs.dart';
import 'package:flying_kxz/pages/navigator_page_child/todo/todo_data.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    Prefs.prefs = await SharedPreferences.getInstance();
    Global.todoList = [];
  });

  group('周期收纳状态', () {
    test('每日任务完成 → 今天已完成~', () {
      var t = TodoData(id: 1, title: '喝水', repeatType: 1);
      t.finish();
      expect(t.done, isTrue);
      expect(t.doneInCurrentPeriod, isTrue);
      expect(t.periodDoneText(), equals('今天已完成~'));
      //跨周期复位
      t.doneTime = DateTime.now().subtract(Duration(days: 1));
      t.resetIfPeriodOver();
      expect(t.done, isFalse);
      expect(t.doneTime, isNotNull); //保留时间供足迹追溯
    });

    test('周任务完成 → 本周已完成~，上周末完成则复位', () {
      var t = TodoData(id: 2, title: '周报', repeatType: 2);
      t.finish();
      expect(t.periodDoneText(), equals('本周已完成~'));
      //本周内(周一至今天)任意一天完成都算本周
      var now = DateTime.now();
      DateTime weekStart = now.subtract(Duration(days: now.weekday - 1));
      t.doneTime = DateTime(weekStart.year, weekStart.month, weekStart.day, 8, 0);
      expect(t.doneInCurrentPeriod, isTrue);
      //上一周完成 → 复位
      t.doneTime = weekStart.subtract(Duration(days: 1));
      t.resetIfPeriodOver();
      expect(t.done, isFalse);
    });

    test('月任务完成 → 本月已完成~，上月完成则复位', () {
      var t = TodoData(id: 3, title: '交房租', repeatType: 3);
      t.finish();
      expect(t.periodDoneText(), equals('本月已完成~'));
      var now = DateTime.now();
      t.doneTime = DateTime(now.year, now.month, 1, 9, 0);
      expect(t.doneInCurrentPeriod, isTrue);
      t.doneTime = DateTime(now.year, now.month - 1, 15, 9, 0);
      t.resetIfPeriodOver();
      expect(t.done, isFalse);
    });

    test('非周期任务不参与周期复位', () {
      var t = TodoData(id: 4, title: '普通任务');
      t.finish();
      expect(t.doneTime, isNotNull);
      t.resetIfPeriodOver();
      expect(t.done, isTrue);
    });
  });

  group('累计计数与日志', () {
    test('日/周/月完成各计数+1', () {
      TodoData.countCompletion(TodoData(id: 1, title: 'a', repeatType: 1));
      TodoData.countCompletion(TodoData(id: 2, title: 'b', repeatType: 1));
      TodoData.countCompletion(TodoData(id: 3, title: 'c', repeatType: 2));
      TodoData.countCompletion(TodoData(id: 4, title: 'd', repeatType: 3));
      expect(Prefs.todoDailyCnt, equals(2));
      expect(Prefs.todoWeeklyCnt, equals(1));
      expect(Prefs.todoMonthlyCnt, equals(1));
    });

    test('日志追加与类型记录', () {
      var t = TodoData(id: 5, title: '背单词', repeatType: 2, priority: 3);
      TodoData.logCompletion(t);
      TodoData.logCompletion(TodoData(id: 6, title: '交作业', priority: 1));
      var log = TodoData.logList();
      expect(log.length, equals(2));
      expect(log[0]['type'], equals(2));
      expect(log[0]['title'], equals('背单词'));
      expect(log[1]['type'], equals(0));
    });

    test('日志上限5000条自动裁剪', () {
      for (int i = 0; i < 5010; i++) {
        TodoData.logCompletion(TodoData(id: 1000 + i, title: 't$i'));
      }
      expect(TodoData.logList().length, equals(5000));
      expect(TodoData.logList().first['title'], equals('t10'));
    });

    test('日志带id与act，撤销移除最近一条', () {
      var t = TodoData(id: 77, title: '背单词', repeatType: 1);
      TodoData.logCompletion(t);
      TodoData.logCompletion(t);
      TodoData.logExtend(t);
      var log = TodoData.logList();
      expect(log.length, equals(3));
      expect(log.last['act'], equals(1)); //延期在最后
      TodoData.removeLastLog(t.id);
      log = TodoData.logList();
      expect(log.length, equals(2));
      expect(log.last['act'], equals(0));
      expect(log.last['id'], equals(77));
      //不同id的日志不受影响
      TodoData.logCompletion(TodoData(id: 78, title: '别的'));
      TodoData.removeLastLog(77);
      expect(TodoData.logList().length, equals(2));
    });

    test('计数可增减(撤销)', () {
      var t = TodoData(id: 1, title: 'a', repeatType: 1);
      TodoData.countCompletion(t);
      TodoData.countCompletion(t);
      expect(Prefs.todoDailyCnt, equals(2));
      TodoData.unCountCompletion(t);
      expect(Prefs.todoDailyCnt, equals(1));
      TodoData.unCountCompletion(t);
      expect(Prefs.todoDailyCnt, equals(0));
      TodoData.unCountCompletion(t);
      expect(Prefs.todoDailyCnt, equals(0)); //不为负
    });
  });

  test('CSV导出：周期/非周期明细+每日汇总+累计+模板区', () async {
    var t1 = TodoData(id: 1, title: '喝水', repeatType: 1, priority: 2);
    var t2 = TodoData(id: 2, title: '普通任务', priority: 1);
    t1.extraCount = 1;
    t2.extendCount = 2;
    Global.todoList.add(t1);
    Global.todoList.add(t2);
    TodoData.logCompletion(t1);
    TodoData.logCompletion(t2);
    TodoData.countCompletion(t1);
    Directory tmp = await Directory.systemTemp.createTemp('todo_test');
    try {
      String path = await TodoData.exportLog(tmp);
      //BOM：dart:io的readAsString会剥离BOM，用原始字节验证(EF BB BF)
      List<int> head = await File(path).readAsBytes();
      expect(head.length > 3 &&
              head[0] == 0xEF && head[1] == 0xBB && head[2] == 0xBF,
          isTrue);
      String content = await File(path).readAsString();
      expect(content, contains('=====周期任务明细====='));
      expect(content, contains('=====非周期任务明细====='));
      expect(content, contains('日期,时间,内容,类型,等级,行为'));
      expect(content, contains('完成日待办'));
      expect(content, contains('=====每日汇总====='));
      expect(content, contains('=====周期累计====='));
      expect(content, contains('日任务累计,1'));
      expect(content, contains('=====待办模板(可复制粘贴导入)====='));
      expect(content, contains('=====导入模板格式说明====='));
    } finally {
      tmp.deleteSync(recursive: true);
    }
  });

  test('模板保存含截止/提醒，导入解析CSV', () {
    var t = TodoData(id: 9, title: '喝水', priority: 3, repeatType: 1,
        deadline: DateTime(2026, 9, 1, 8, 0),
        remindTime: DateTime(2026, 9, 1, 7, 30));
    TodoData.saveTemplate(t);
    expect(TodoData.templates().length, equals(1));
    expect(TodoData.templates()[0]['deadline'], isNotNull);
    int n = TodoData.importTemplates(
        '名称,等级,重复性,截止时间,提醒时间\n晨跑,中,每周,2026-09-05 07:00,\n阅读,高,每月,,');
    expect(n, equals(2));
    var list = TodoData.templates();
    expect(list.length, equals(3));
    expect(list[1]['title'], equals('晨跑'));
    expect(list[1]['repeatType'], equals(2));
    expect(list[1]['deadline'], contains('2026-09-05'));
    expect(list[2]['repeatType'], equals(3));
    expect(list[2]['deadline'], isNull);
  });

  group('月末锚定(月周期不漂移)', () {
    test('未来某月最后一天 → 下月最后一天', () {
      var now = DateTime.now();
      DateTime curLast = DateTime(now.year, now.month + 3, 0);
      var t = TodoData(id: 4, title: '还信用卡', repeatType: 3,
          deadline: DateTime(curLast.year, curLast.month, curLast.day, 10, 0));
      DateTime next = t.futureAnchor(t.deadline);
      DateTime nextLast =
          DateTime(next.year, next.month + 1, 0);
      expect(next.day, equals(nextLast.day));
      expect(next.hour, equals(10));
    });

    test('月中锚点(15号) → 下月15号', () {
      var now = DateTime.now();
      DateTime anchor = DateTime(now.year, now.month + 2, 15, 8, 30);
      var t = TodoData(id: 5, title: '交房租', repeatType: 3, deadline: anchor);
      DateTime next = t.futureAnchor(t.deadline);
      expect(next.day, equals(15));
      expect(next.month, equals(anchor.month + 1));
    });
  });

  group('补生成 catchUpMissed', () {
    test('开关关：错过的每日任务顺延到未来', () {
      Prefs.catchUpRepeat = false;
      var t = TodoData(id: 7, title: '晨跑', repeatType: 1,
          deadline: DateTime.now().subtract(Duration(days: 3)));
      Global.todoList.add(t);
      TodoData.catchUpMissed();
      expect(t.deadline.isAfter(DateTime.now()), isTrue);
      expect(t.deadline.difference(DateTime.now()).inHours, lessThan(26));
    });

    test('开关开：保留过期实例供回顾', () {
      Prefs.catchUpRepeat = true;
      var t = TodoData(id: 8, title: '阅读', repeatType: 2,
          deadline: DateTime.now().subtract(Duration(days: 5)));
      Global.todoList.add(t);
      TodoData.catchUpMissed();
      expect(t.deadline.isBefore(DateTime.now()), isTrue);
      expect(t.reminded, isFalse);
    });

    test('已完成实例不参与补生成', () {
      Prefs.catchUpRepeat = false;
      var t = TodoData(id: 9, title: '健身', repeatType: 1,
          deadline: DateTime.now().subtract(Duration(days: 2)));
      t.done = true;
      Global.todoList.add(t);
      TodoData.catchUpMissed();
      expect(t.deadline.isBefore(DateTime.now()), isTrue);
    });
  });

  group('延期与拦截', () {
    test('无任何时间 → extendDays无变化', () {
      var t = TodoData(id: 10, title: '随便写写');
      t.extendDays(1);
      expect(t.deadline, isNull);
      expect(t.remindTime, isNull);
    });

    test('有截止 → 截止与提醒同步平移', () {
      var t = TodoData(id: 11, title: '交作业', deadline: DateTime(2026, 9, 1, 23, 59),
          remindTime: DateTime(2026, 9, 1, 12, 0));
      t.extendDays(3);
      expect(t.deadline.day, equals(4));
      expect(t.remindTime.day, equals(4));
    });
  });

  group('数据膨胀控制', () {
    test('pruneDone只裁剪已完成，保留最近200条', () {
      for (int i = 0; i < 250; i++) {
        Global.todoList.add(TodoData(id: 1000 + i, title: '完成项$i')
          ..done = true
          ..doneTime = DateTime.now().subtract(Duration(minutes: i)));
      }
      for (int i = 0; i < 5; i++) {
        Global.todoList.add(TodoData(id: 2000 + i, title: '进行项$i'));
      }
      TodoData.pruneDone();
      int done = Global.todoList.where((t) => t.done).length;
      int cur = Global.todoList.where((t) => !t.done).length;
      expect(done, equals(200));
      expect(cur, equals(5));
    });

    test('小数据量不裁剪', () {
      for (int i = 0; i < 10; i++) {
        Global.todoList.add(TodoData(id: 3000 + i, title: 't$i')..done = true);
      }
      TodoData.pruneDone();
      expect(Global.todoList.length, equals(10));
    });
  });

  group('序列化往返', () {
    test('全部字段无损(含extraCount/extendCount)', () {
      var t = TodoData(id: 42, title: '测试', priority: 3, repeatType: 3,
          deadline: DateTime.now().add(Duration(days: 30)),
          remindTime: DateTime.now().add(Duration(days: 30, hours: -2)),
          goalId: 7, extraCount: 3, extendCount: 5);
      Global.todoList.add(t);
      TodoData.saveAll(Global.todoList);
      var decoded = TodoData.todoJsonDecode(Prefs.todoData);
      expect(decoded.length, equals(1));
      var d = decoded.first;
      expect(d.id, equals(42));
      expect(d.title, equals('测试'));
      expect(d.priority, equals(3));
      expect(d.repeatType, equals(3));
      expect(d.goalId, equals(7));
      expect(d.extraCount, equals(3));
      expect(d.extendCount, equals(5));
    });

    test('旧数据兼容', () {
      Prefs.todoData =
          '[{"id":1,"title":"老数据","repeatType":1,"deadline":null,"remindTime":null,"goalId":null,"prevId":99}]';
      var decoded = TodoData.todoJsonDecode(Prefs.todoData);
      expect(decoded.first.title, equals('老数据'));
    });
  });

  group('极值边界', () {
    test('futureAnchor极端过去锚点不死循环', () {
      var t = TodoData(id: 1, title: '很久以前', repeatType: 1,
          deadline: DateTime(2000, 1, 1));
      DateTime next = t.futureAnchor(t.deadline);
      expect(next.isAfter(DateTime.now()), isTrue);
      expect(next.difference(DateTime.now()).inDays, lessThan(2));
    });

    test('未来锚点只推进一个周期', () {
      var now = DateTime.now();
      var t = TodoData(id: 2, title: '明天', repeatType: 1,
          deadline: now.add(Duration(hours: 2)));
      DateTime next = t.futureAnchor(t.deadline);
      expect(next.difference(t.deadline).inDays, equals(1));
    });
  });
}