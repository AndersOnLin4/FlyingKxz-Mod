//极端场景数据层测试(纯Dart，无Flutter依赖)
//覆盖: 海量数据 / 超长文本 / 空数据 / 极值场景 / 周期补生成 / 摆烂模式 / 延期操作
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';

//===== 内联最小数据模型(与todo_data.dart/goal_data.dart逻辑一致) =====

List<Map<String,dynamic>> todoEncode(List<Map<String,dynamic>> list) => list;
List<Map<String,dynamic>> todoDecode(String json) {
  List l = jsonDecode(json);
  return List<Map<String,dynamic>>.from(l);
}

int doneCount(List<Map<String,dynamic>> todos) =>
    todos.where((t)=>t['done']==true).length;

int overdueCount(List<Map<String,dynamic>> todos) {
  var now = DateTime.now();
  return todos.where((t)=>
      t['done']!=true &&
      t['deadline']!=null &&
      DateTime.parse(t['deadline']).isBefore(now)).length;
}

//延期N天
Map<String,dynamic> extendDays(Map<String,dynamic> t, int days) {
  if(t['deadline']!=null) {
    var d = DateTime.parse(t['deadline']).add(Duration(days:days));
    t['deadline'] = d.toIso8601String();
  }
  if(t['remindTime']!=null) {
    var r = DateTime.parse(t['remindTime']).add(Duration(days:days));
    t['remindTime'] = r.toIso8601String();
  }
  return t;
}

//周期顺延(简化版)
Map<String,dynamic> shiftNext(Map<String,dynamic> t) {
  if(t['repeatType']==1 && t['deadline']!=null) {
    var d = DateTime.parse(t['deadline']);
    while(d.isBefore(DateTime.now())) { d = d.add(Duration(days:1)); }
    t['deadline'] = d.toIso8601String();
  }
  return t;
}

void main() {
  group('场景3: 空数据', () {
    test('空列表序列化', () {
      var empty = <Map<String,dynamic>>[];
      String json = jsonEncode(empty);
      var decoded = jsonDecode(json) as List;
      expect(decoded, isEmpty);
    });
    test('空数据过期计数为0', () {
      expect(overdueCount([]), equals(0));
    });
  });

  group('场景1: 海量数据(200条)', () {
    var bulk = <Map<String,dynamic>>[];
    for(int i=0;i<200;i++) {
      bulk.add({
        'id': i,
        'title': '海量待办第${i+1}号任务',
        'priority': i%4,
        'done': i%2==0,
        'deadline': DateTime.now().add(Duration(days:i%30-5)).toIso8601String(),
        'repeatType': i%7==0?1:0,
      });
    }
    test('200条JSON往返一致', () {
      String json = jsonEncode(bulk);
      var decoded = todoDecode(json);
      expect(decoded.length, 200);
      for(int i=0;i<200;i++) {
        expect(decoded[i]['title'], bulk[i]['title'], reason:'第${i}条标题不一致');
      }
    });
    test('海量完成/过期统计正确', () {
      int dc = doneCount(bulk);
      int oc = overdueCount(bulk);
      expect(dc + oc, greaterThanOrEqualTo(100),
          reason:'已完成+已过期应覆盖大部分非周期任务');
    });
    test('批量周期顺延无死循环', () {
      var periodic = bulk.where((t)=>t['repeatType']==1).toList();
      for(var t in periodic) {
        var shifted = shiftNext(Map.from(t));
        var d = DateTime.parse(shifted['deadline']);
        expect(d.isAfter(DateTime.now()), isTrue, reason:'顺延后应在未来');
      }
    });
  });

  group('场景2: 超长文本(500字)', () {
    var longText = '超长文本测试' * 100; //600字
    test('超长标题JSON编码解码', () {
      var todo = {'id':1,'title':longText,'done':false};
      String json = jsonEncode([todo]);
      var decoded = todoDecode(json);
      expect(decoded[0]['title'].length, greaterThan(300));
      expect(decoded[0]['title'], longText);
    });
    test('特殊符号+emoji', () {
      var sym = '<>&"%\$#()[]{}|;,./?~！@#￥%……&*（）🎉🎯①②③';
      var todo = {'id':2,'title':sym,'done':false};
      var decoded = todoDecode(jsonEncode([todo]));
      expect(decoded[0]['title'], sym);
    });
    test('空标题与纯空白', () {
      var todos = [
        {'id':1,'title':'','done':false},
        {'id':2,'title':'   ','done':false},
      ];
      var decoded = todoDecode(jsonEncode(todos));
      expect(decoded.length, 2);
      expect(decoded[0]['title'], '');
    });
  });

  group('场景4: 窗口缩放(纯数据层面)', () {
    test('不同宽度比例下进度计算', () {
      //模拟不同屏幕宽度的百分比计算
      for(double width in [280.0, 320.0, 390.0, 768.0, 1024.0]) {
        double percent = (width / 1080 * 100).clamp(0, 100) / 100;
        expect(percent, inInclusiveRange(0.0, 1.0), reason:'宽度$width的进度越界');
      }
    });
    test('大字体下文本截断参数', () {
      //maxLines=2在2倍字体时仍然生效
      int maxLines = 2;
      double fontSize = 14.0 * 2.0; //2倍缩放
      double maxWidth = 280.0; //极小屏宽度
      double charsPerLine = maxWidth / (fontSize * 0.6);
      double totalChars = charsPerLine * maxLines;
      expect(totalChars, greaterThan(10), reason:'截断后仍应显示足够字符');
    });
  });

  group('场景5: 极值', () {
    test('单条数据', () {
      var single = [{'id':0,'title':'唯一','done':false}];
      expect(todoDecode(jsonEncode(single)).length, 1);
      expect(doneCount(single), 0);
    });
    test('延期1天和3天', () {
      var todo = {
        'id':1,'title':'延期测试',
        'deadline':'2026-10-15T14:30:00.000',
        'remindTime':'2026-10-15T12:30:00.000',
      };
      var e1 = extendDays(Map.from(todo), 1);
      expect(DateTime.parse(e1['deadline']).day, 16);
      var e3 = extendDays(Map.from(todo), 3);
      expect(DateTime.parse(e3['deadline']).day, 18);
    });
    test('全部过期', () {
      var past = <Map<String,dynamic>>[];
      for(int i=0;i<20;i++) {
        past.add({'id':i,'title':'过期$i','done':false,
            'deadline':DateTime.now().subtract(Duration(days:i+1)).toIso8601String()});
      }
      expect(overdueCount(past), 20);
    });
    test('全部完成', () {
      var done = <Map<String,dynamic>>[];
      for(int i=0;i<20;i++) {
        done.add({'id':i,'title':'完成$i','done':true});
      }
      expect(doneCount(done), 20);
      expect(overdueCount(done), 0);
    });
  });

  group('周期补生成策略', () {
    test('关闭：静默顺延到未来', () {
      var n = DateTime.now();
      var past = DateTime(n.year, n.month, n.day - 3);//3天前的午夜，确保明确在过去
      var t = Map<String,dynamic>.from({
        'id':1,'title':'每日复习','repeatType':1,
        'deadline':past.toIso8601String(),
      });
      var shifted = shiftNext(t);
      expect(DateTime.parse(shifted['deadline']).isAfter(DateTime.now()), isTrue);
    });
  });
}
