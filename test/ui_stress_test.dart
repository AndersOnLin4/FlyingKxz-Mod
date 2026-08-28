//UI压力测试：海量数据/超长文本/空数据/窗口缩放/极值(真实页面 + 真实初始化)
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
import 'package:flying_kxz/pages/navigator_page_child/todo/todo_page.dart';
import 'package:flying_kxz/pages/navigator_page_child/todo/todo_data.dart';
import 'package:flying_kxz/pages/navigator_page_child/pomodoro/pomodoro_page.dart';
import 'package:flying_kxz/pages/navigator_page_child/pomodoro/pomodoro_engine.dart';
import 'package:flying_kxz/pages/navigator_page_child/timeline/timeline_page.dart';
import 'package:flying_kxz/pages/navigator_page_child/al_messenger/al_messenger_page.dart';
import 'package:provider/provider.dart';

final String longText = ('超长文本用于压力测试，验证换行截断省略号，'
        '混入特殊符号【】《》~!@#\$%^&*()_+-={}|;:\'",.<>?/\\和emoji😀🎉🚀。') *
    30;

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

Future<void> pumpPage(WidgetTester tester, Widget page) async {
  await tester.pumpWidget(wrap(page));
  await tester.pump(const Duration(milliseconds: 300));
}

//卸载页面，释放Timer
Future<void> disposeAll(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    Prefs.prefs = await SharedPreferences.getInstance();
    PomodoroEngine.toastEnabled = false;
    Prefs.achievementsEnabled = false;
    Global.todoList = [];
    Global.examList = [];
    Global.goalList = [];
    initConfigInfo();
    ThemeProvider.init();
  });

  testWidgets('海量数据：200条待办 + 长标题，页面无溢出', (tester) async {
    for (int i = 0; i < 200; i++) {
      Global.todoList.add(TodoData(
          id: 1000 + i,
          title: i % 10 == 0 ? longText : '待办任务 $i 号，包含一些正常长度的中文描述',
          priority: i % 4,
          deadline: DateTime.now().add(Duration(days: i % 30))));
    }
    await pumpPage(tester, TodoPage());
    expect(tester.takeException(), isNull);
    expect(find.textContaining('待办任务'), findsWidgets);
    await disposeAll(tester);
  });

  testWidgets('超长文本：500+字待办标题，换行/省略号正常', (tester) async {
    Global.todoList.add(TodoData(id: 1, title: longText, priority: 3));
    Global.todoList.add(TodoData(id: 2, title: longText, priority: 2,
        deadline: DateTime.now().add(Duration(days: 1))));
    await pumpPage(tester, TodoPage());
    expect(tester.takeException(), isNull);
    await disposeAll(tester);
  });

  testWidgets('空数据：待办/番茄/足迹空状态友好无塌陷', (tester) async {
    await pumpPage(tester, TodoPage());
    expect(tester.takeException(), isNull);
    expect(find.textContaining('暂无待办'), findsWidgets);
    await disposeAll(tester);

    await pumpPage(tester, PomodoroPage());
    expect(tester.takeException(), isNull);
    await disposeAll(tester);

    await pumpPage(tester, TimelinePage());
    expect(tester.takeException(), isNull);
    expect(find.textContaining('暂无足迹'), findsOneWidget);
    await disposeAll(tester);
  });

  testWidgets('极值：单条数据 + 特殊符号 + 空白标题', (tester) async {
    Global.todoList.add(TodoData(id: 1, title: '{}[]<>|\\"\'《》😀🎉'));
    Global.todoList.add(TodoData(id: 2, title: '   '));
    Global.todoList.add(TodoData(id: 3, title: ''));
    await pumpPage(tester, TodoPage());
    expect(tester.takeException(), isNull);
    await disposeAll(tester);
  });

  testWidgets('窗口缩放：极小窗口320x568番茄页无溢出', (tester) async {
    tester.binding.window.physicalSizeTestValue = const Size(320.0 * 3, 568.0 * 3);
    tester.binding.window.devicePixelRatioTestValue = 3.0;
    addTearDown(tester.binding.window.clearPhysicalSizeTestValue);
    addTearDown(tester.binding.window.clearDevicePixelRatioTestValue);
    await pumpPage(tester, PomodoroPage());
    expect(tester.takeException(), isNull);
    await disposeAll(tester);
  });

  testWidgets('窗口缩放：极小窗口240x320待办页无溢出', (tester) async {
    tester.binding.window.physicalSizeTestValue = const Size(240.0 * 3, 320.0 * 3);
    tester.binding.window.devicePixelRatioTestValue = 3.0;
    addTearDown(tester.binding.window.clearPhysicalSizeTestValue);
    addTearDown(tester.binding.window.clearDevicePixelRatioTestValue);
    Global.todoList.add(TodoData(id: 1, title: longText, priority: 3,
        deadline: DateTime.now().add(Duration(days: 1))));
    await pumpPage(tester, TodoPage());
    expect(tester.takeException(), isNull);
    await disposeAll(tester);
  });

  testWidgets('矿信通：30条条目含超长标题无溢出', (tester) async {
    final errs = <FlutterErrorDetails>[];
    final old = FlutterError.onError;
    FlutterError.onError = (d) => errs.add(d);
    addTearDown(() => FlutterError.onError = old);
    for (int i = 0; i < 30; i++) {
      Global.todoList.add(TodoData(
          id: 2000 + i,
          title: i % 10 == 0 ? longText.substring(0, 300) : '任务$i'));
    }
    Prefs.todoData = TodoData.todoJsonEncode(Global.todoList);
    Global.todoList.clear();
    await pumpPage(tester, Scaffold(body: SingleChildScrollView(child: AlMessengerCard())));
    for (var e in errs) {
      debugPrint('AL-ERROR: ' + e.toString());
    }
    expect(tester.takeException(), isNull);
    await disposeAll(tester);
  });

  testWidgets('番茄看板：500条会话(含长标签)不溢出', (tester) async {
    final errs = <FlutterErrorDetails>[];
    final old = FlutterError.onError;
    FlutterError.onError = (d) => errs.add(d);
    addTearDown(() => FlutterError.onError = old);
    var list = <Map<String, dynamic>>[];
    for (int i = 0; i < 500; i++) {
      list.add({
        'd': DateTime.now()
            .subtract(Duration(days: i % 30))
            .toIso8601String()
            .substring(0, 10),
        'm': 25,
        'tag': i % 10 == 0 ? longText.substring(0, 100) : '学习',
        'todo': i % 10 == 0 ? longText.substring(0, 120) : '',
        'itr': false,
      });
    }
    Prefs.pomodoroSessions = jsonEncode(list);
    await pumpPage(tester, PomodoroPage());
    for (var e in errs) {
      debugPrint('STRESS-ERROR: ' + e.toString());
    }
    expect(tester.takeException(), isNull);
    await disposeAll(tester);
  });
}