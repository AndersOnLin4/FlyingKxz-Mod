import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flying_kxz/Model/prefs.dart';
import 'package:flying_kxz/Model/global.dart';
import 'package:flying_kxz/flying_ui_kit/Theme/theme.dart';
import 'package:flying_kxz/flying_ui_kit/Text/text.dart';
import 'package:flying_kxz/flying_ui_kit/config.dart';
import 'package:flying_kxz/pages/navigator_page_child/pomodoro/pomodoro_page.dart';
import 'package:flying_kxz/pages/navigator_page_child/pomodoro/pomodoro_engine.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('番茄看板探针', (tester) async {
    SharedPreferences.setMockInitialValues({});
    Prefs.prefs = await SharedPreferences.getInstance();
    PomodoroEngine.toastEnabled = false;
    Prefs.achievementsEnabled = false;
    Global.todoList = [];
    Global.examList = [];
    var list = <Map<String, dynamic>>[];
    for (int i = 0; i < 500; i++) {
      list.add({
        'd': DateTime.now().subtract(Duration(days: i % 30)).toIso8601String().substring(0, 10),
        'm': 25,
        'tag': i % 10 == 0 ? '超长标签' : '学习',
        'todo': '',
        'itr': false,
      });
    }
    Prefs.pomodoroSessions = jsonEncode(list);
    initConfigInfo();
    ThemeProvider.init();
    final errors = <FlutterErrorDetails>[];
    final old = FlutterError.onError;
    FlutterError.onError = (d) => errors.add(d);
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: ThemeProvider(),
      child: MaterialApp(
        home: Builder(builder: (ctx) {
          ScreenUtil.init(ctx, height: 1920, width: 1080);
          initSize();
          return PomodoroPage();
        }),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    FlutterError.onError = old;
    for (var e in errors) {
      debugPrint('=====ERROR=====\n' + e.toString());
    }
    await tester.pumpWidget(const SizedBox());
  });
}