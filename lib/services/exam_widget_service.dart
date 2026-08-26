// Copyright (c) 2026 AndersOnLin4-Design. Licensed under the MIT License.
// See LICENSE-MIT in the repository root for details.

//考试桌面小组件数据同步
//原生端读取SharedPreferences渲染AppWidget
import 'package:flutter/services.dart';
import 'package:flying_kxz/Model/global.dart';

class ExamWidgetService {
  static const MethodChannel _channel = MethodChannel('kxz_exam_widget');

  //把最近3场未结束考试推送到桌面小组件(静默失败)
  static Future<void> update() async {
    try {
      List<Map<String, dynamic>> items = [];
      var now = DateTime.now();
      var list = [...Global.examList];
      list.removeWhere((e) => e.out);
      list.sort((a, b) => DateTime(a.year, a.month, a.day)
          .compareTo(DateTime(b.year, b.month, b.day)));
      for (var e in list.take(3)) {
        int days = DateTime(e.year, e.month, e.day)
                .difference(DateTime(now.year, now.month, now.day))
                .inDays +
            1;
        if (days < 0) days = 0;
        items.add({'name': e.courseName, 'days': days});
      }
      await _channel.invokeMethod('update', items);
    } catch (e) {
      //桌面无小组件或平台不支持时静默
    }
  }
}
