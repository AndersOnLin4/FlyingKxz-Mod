//番茄全屏页渲染冒烟测试：找出白屏异常
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flying_kxz/Model/prefs.dart';
import 'package:flying_kxz/Model/global.dart';
import 'package:flying_kxz/flying_ui_kit/Theme/theme.dart';
import 'package:flying_kxz/flying_ui_kit/Text/text.dart';
import 'package:flying_kxz/flying_ui_kit/config.dart';
import 'package:flying_kxz/pages/navigator_page_child/pomodoro/pomodoro_focus_page.dart';
import 'package:flying_kxz/pages/navigator_page_child/pomodoro/pomodoro_engine.dart';
import 'package:flying_kxz/pages/navigator_page_child/todo/todo_data.dart';
import 'package:provider/provider.dart';

Widget wrap(Widget page) {
  return ChangeNotifierProvider.value(
    value: ThemeProvider(),
    child: MaterialApp(
      home: Builder(builder: (ctx) {
        ScreenUtil.init(ctx, height: 1920, width: 1080);
        initSize();
        return page;
      }),
    ),
  );
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    Prefs.prefs = await SharedPreferences.getInstance();
    PomodoroEngine.toastEnabled = false;
    Prefs.achievementsEnabled = false;
    Global.todoList = [];
    Global.examList = [];
    initConfigInfo();
    ThemeProvider.init(); //初始化主题静态参数(blurBack等)
  });

  testWidgets('全屏页正常渲染(空闲态)', (tester) async {
    PomodoroEngine.instance.ensureInit();
    await tester.pumpWidget(wrap(PomodoroFocusPage()));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    expect(find.text('详细待办'), findsOneWidget);
    expect(find.text('近期考试'), findsOneWidget);
  });

  testWidgets('全屏页渲染(运行中)', (tester) async {
    var e = PomodoroEngine.instance;
    e.ensureInit();
    e.startOrPause();
    await tester.pumpWidget(wrap(PomodoroFocusPage()));
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
    e.cancelTimerForTest();
  });

  testWidgets('全屏页渲染(有课程+待办数据)', (tester) async {
    Prefs.courseData =
        '[{"title":"高数","location":"博1-A101","teacher":"张","credit":"3","weekList":[1,2,3],"weekNum":1,"lessonNum":1,"durationNum":2,"remark":""}]';
    Prefs.admissionDate = '2026-09-07';
    Global.todoList.add(TodoData(id: 1, title: '背单词'));
    PomodoroEngine.instance.ensureInit();
    await tester.pumpWidget(wrap(PomodoroFocusPage()));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    expect(find.text('背单词'), findsOneWidget);
  });
}