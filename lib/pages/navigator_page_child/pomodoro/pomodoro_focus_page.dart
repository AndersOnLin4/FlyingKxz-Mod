// Copyright (c) 2026 AndersOnLin4-Design. Licensed under the MIT License.
// See LICENSE-MIT in the repository root for details.

//番茄全屏沉浸页：隐状态栏/导航栏+常亮
//竖屏: 上方番茄钟 + 下方 详细待办/今日课程/近期考试
//横屏: 左侧番茄钟 + 右侧 信息列
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flying_kxz/Model/global.dart';
import 'package:flying_kxz/Model/prefs.dart';
import 'package:flying_kxz/flying_ui_kit/Text/text.dart';
import 'package:flying_kxz/flying_ui_kit/Theme/theme.dart';
import 'package:flying_kxz/flying_ui_kit/config.dart';
import 'package:flying_kxz/flying_ui_kit/container.dart';
import 'package:flying_kxz/flying_ui_kit/hold_button.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:provider/provider.dart';
import 'package:flying_kxz/pages/navigator_page_child/pomodoro/pomodoro_engine.dart';
import 'package:flying_kxz/pages/navigator_page_child/pomodoro/pomodoro_float.dart';
import 'package:flying_kxz/pages/navigator_page_child/pomodoro/pomodoro_overlay.dart';
import 'package:flying_kxz/pages/navigator_page_child/course_table/utils/course_provider.dart';
import 'package:flying_kxz/pages/navigator_page_child/diy_page_child/exam/exam_data.dart';
import 'package:flying_kxz/pages/navigator_page_child/todo/todo_data.dart';
import 'package:flying_kxz/flying_ui_kit/toast.dart';
import 'package:flying_kxz/pages/navigator_page_child/empty_room/room_schedule_data.dart';

class PomodoroFocusPage extends StatefulWidget {
  //防重复进入(悬浮球点击时检查)
  static bool isOpen = false;

  @override
  _PomodoroFocusPageState createState() => _PomodoroFocusPageState();
}

class _PomodoroFocusPageState extends State<PomodoroFocusPage> {
  ThemeProvider themeProvider;
  PomodoroEngine engine;
  CourseProvider courseProvider;
  Timer _refresh;
  bool _landscape = false;

  @override
  void initState() {
    super.initState();
    PomodoroFocusPage.isOpen = true;
    engine = PomodoroEngine.instance;
    engine.ensureInit();
    //全屏沉浸 + 常亮
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    //全屏期间：收起应用内悬浮球与系统悬浮
    PomodoroFloat.hide();
    PomodoroOverlay.hide();
    //信息面板定时刷新(到期状态/待办)
    _refresh = Timer.periodic(Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    PomodoroFocusPage.isOpen = false;
    _refresh?.cancel();
    //退出恢复系统UI与方向
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations([]);
    //任何模式：退出全屏后恢复悬浮(保证随时可回全屏)
    var e = PomodoroEngine.instance;
    if (!e.isIdle) {
      PomodoroOverlay.show();
      PomodoroFloat.show();
    }
    super.dispose();
  }

  //横竖屏切换
  void _toggleOrientation() {
    setState(() => _landscape = !_landscape);
    SystemChrome.setPreferredOrientations(_landscape
        ? [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]
        : [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);
  }

  //挂起为悬浮球：退出全屏，回到应用内悬浮球(后台时自动系统悬浮)
  void _toFloat() {
    PomodoroFloat.show();
    Navigator.pop(context);
  }

  //最近考试(未过期，取最近3门)
  List<String> _nearExams() {
    List<Map<String, dynamic>> list = [];
    if (Prefs.examData != null && Global.examList.isEmpty) {
      try {
        Global.examList = ExamData.examJsonDecode(Prefs.examData);
      } catch (e) {}
    }
    var now = DateTime.now();
    for (var e in Global.examList) {
      if (e.out) continue;
      DateTime d = DateTime(e.year, e.month, e.day);
      if (d.isBefore(now)) continue;
      list.add({'n': e.courseName, 'd': d});
    }
    list.sort((a, b) => (a['d'] as DateTime).compareTo(b['d'] as DateTime));
    return list.take(3).map((e) {
      int days = (e['d'] as DateTime).difference(now).inDays;
      return '「${e['n']}」${days <= 1 ? '明天' : '$days天后'}';
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    themeProvider = Provider.of<ThemeProvider>(context);
    //透明背景，与App其他页面一致(自定义背景透出)
    return FlyNavBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: AnimatedBuilder(
          animation: engine,
          builder: (context, _) {
            return OrientationBuilder(
              builder: (context, orientation) {
                Widget timer = _timerPanel();
                Widget info = _infoPanel(orientation);
                if (orientation == Orientation.landscape) {
                  return Row(children: [
                    SizedBox(width: 24),
                    Expanded(flex: 2, child: timer),
                    Expanded(flex: 3, child: info),
                    SizedBox(width: 16),
                  ]);
                }
                return Column(children: [
                  Expanded(flex: 3, child: timer),
                  SizedBox(height: 8),
                  Expanded(flex: 4, child: info),
                ]);
              },
            );
          },
        ),
      ),
    );
  }

  //番茄钟面板
  Widget _timerPanel() {
    double percent = engine.percent();
    Color ringColor =
        engine.inRest ? colorExamCard[3] : themeProvider.colorMain;
    Color textC = themeProvider.colorNavText;
    String modeLabel = engine.inRest
        ? (engine.running ? '休息中' : '休息暂停')
        : (engine.running ? '专注中·第${engine.doneRounds + 1}/${engine.rounds}轮'
            : '已暂停');
    double ringRadius = MediaQuery.of(context).size.shortestSide / 3.6;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularPercentIndicator(
            radius: ringRadius,
            lineWidth: 10,
            animation: false,
            percent: percent,
            center: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(engine.formatRemain(),
                    style: TextStyle(
                        fontSize: ringRadius / 2.6,
                        fontWeight: FontWeight.bold,
                        color: textC)),
                SizedBox(height: 6),
                FlyText.main35(modeLabel, color: textC.withOpacity(0.6)),
                if (engine.currentTag.isNotEmpty) ...[
                  SizedBox(height: 6),
                  FlyText.mini25('标签：${engine.currentTag}', color: themeProvider.colorMain),
                ],
              ],
            ),
            circularStrokeCap: CircularStrokeCap.round,
            progressColor: ringColor,
            backgroundColor: themeProvider.darkMode
                ? Colors.white12
                : Colors.black12,
          ),
          SizedBox(height: spaceCardPaddingTB * 2,),
          //控制(横屏防溢出)
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _ctrlBtn(engine.running ? '暂停' : '继续',
                    () => engine.startOrPause()),
                SizedBox(width: spaceCardPaddingTB,),
                HoldButton(
                    label: '放弃',
                    color: Colors.redAccent,
                    holdHint: '长按1秒才能放弃',
                    onConfirm: () {
                      engine.abandon();
                      Navigator.pop(context);
                    }),
                SizedBox(width: spaceCardPaddingTB,),
                _ctrlBtn(_landscape ? '竖屏' : '横屏', _toggleOrientation),
                SizedBox(width: spaceCardPaddingTB,),
                _ctrlBtn('挂起为悬浮球', _toFloat),
                SizedBox(width: spaceCardPaddingTB,),
                _ctrlBtn('退出', () => Navigator.pop(context)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _ctrlBtn(String label, VoidCallback onTap) {
    Color textC = themeProvider.colorNavText;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(100),
      child: Container(
        padding: EdgeInsets.symmetric(
            horizontal: fontSizeTip33 * 1.5, vertical: fontSizeTip33 / 2),
        decoration: BoxDecoration(
            color: textC.withOpacity(0.08),
            borderRadius: BorderRadius.circular(100),
            border: Border.all(color: textC.withOpacity(0.18), width: 1)),
        child: FlyText.main35(label, color: textC),
      ),
    );
  }

  //信息列：详细待办/今日课程/近期考试
  Widget _infoPanel(Orientation orientation) {
    Color textC = themeProvider.colorNavText;
    return Container(
      margin: EdgeInsets.all(8),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: Theme.of(context).cardColor.withOpacity(themeProvider.transCard * 0.8),
          borderRadius: BorderRadius.circular(16)),
      child: SingleChildScrollView(
        physics: BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FlyText.title45('详细待办',
                color: textC, fontWeight: FontWeight.bold),
            SizedBox(height: 8),
            ..._todoRows(),
            Divider(color: textC.withOpacity(0.1), height: 24),
            FlyText.title45('今日课程',
                color: textC, fontWeight: FontWeight.bold),
            SizedBox(height: 8),
            ..._todayCourseRows(),
            Divider(color: textC.withOpacity(0.1), height: 24),
            FlyText.title45('近期考试',
                color: textC, fontWeight: FontWeight.bold),
            SizedBox(height: 8),
            ..._examRows(),
          ],
        ),
      ),
    );
  }

  //全屏内完成/取消完成待办
  void _toggleTodo(TodoData t) {
    if (!t.done) {
      t.finish();
      TodoData.countCompletion(t);
      TodoData.logCompletion(t);
    } else {
      t.unfinish();
      if (t.repeating) TodoData.unCountCompletion(t);
      TodoData.removeLastLog(t.id);
    }
    TodoData.pruneDone();
    TodoData.saveAll(Global.todoList);
    if (mounted) setState(() {});
    showToast(t.done ? '已完成' : '已取消完成');
  }

  List<Widget> _todoRows() {
    List<Widget> list = [];
    var undone = Global.todoList.where((t) => !t.done).toList()
      ..sort((a, b) => b.priority.compareTo(a.priority));
    if (undone.isEmpty) {
      list.add(FlyText.main35('待办全部完成，专注吧~',
          color: themeProvider.colorNavText.withOpacity(0.4)));
    } else {
      for (var t in undone.take(8)) {
        bool bound = engine.currentTask == t.title;
        list.add(InkWell(
          onTap: () => _toggleTodo(t), //点击=完成待办
          child: Container(
            width: double.infinity,
            margin: EdgeInsets.only(bottom: 6),
            padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
                color: bound
                    ? themeProvider.colorMain.withOpacity(0.12)
                    : Theme.of(context).cardColor.withOpacity(themeProvider.transCard * 0.6),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                    color: bound ? themeProvider.colorMain : themeProvider.colorNavText.withOpacity(0.12),
                    width: 1)),
            child: Row(children: [
              Icon(Icons.check_circle_outline,
                  size: 18,
                  color: bound
                      ? themeProvider.colorMain
                      : themeProvider.colorNavText.withOpacity(0.4)),
              SizedBox(width: 8),
              Expanded(
                child: FlyText.main35(t.title,
                    maxLine: 1,
                    color: bound
                        ? themeProvider.colorMain
                        : themeProvider.colorNavText.withOpacity(0.7)),
              ),
              if (bound)
                FlyText.mini25('专注中', color: themeProvider.colorMain)
              else
                InkWell(
                  onTap: () {
                    engine.chooseTask(t.title);
                    setState(() {});
                  },
                  child: Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                        color: themeProvider.colorMain.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(100)),
                    child: FlyText.mini25('绑定',
                        color: themeProvider.colorMain),
                  ),
                ),
            ]),
          ),
        ));
      }
    }
    return list;
  }

  List<Widget> _todayCourseRows() {
    List<Widget> list = [];
    if (Prefs.courseData == null) {
      list.add(FlyText.main35('未导入课表', color: themeProvider.colorNavText.withOpacity(0.4)));
      return list;
    }
    //未开学边界：不显示课表
    try {
      String adm = Prefs.admissionDate;
      if (adm != null && adm.isNotEmpty) {
        DateTime d = DateTime.tryParse(adm);
        if (d != null && DateTime.now().isBefore(d)) {
          int days = d.difference(DateTime.now()).inDays + 1;
          list.add(FlyText.main35('假期中 · 距开学还有 $days 天',
              color: themeProvider.colorNavText.withOpacity(0.4)));
          return list;
        }
      }
    } catch (e) {}
    try {
      courseProvider = courseProvider ?? CourseProvider();
      var now = DateTime.now();
      int week = RoomScheduleData.currentWeek();
      if (week >= 1 && week <= 22) {
        var today = courseProvider.info[week]
            .where((c) => c.weekNum == now.weekday)
            .toList()
          ..sort((a, b) => a.lessonNum.compareTo(b.lessonNum));
        for (var c in today.take(6)) {
          list.add(Padding(
            padding: EdgeInsets.only(bottom: 6),
            child: FlyText.main35(
                '第${c.lessonNum}节 ${c.title}${c.location == '' ? '' : ' @${c.location}'}',
                maxLine: 1,
                color: themeProvider.colorNavText.withOpacity(0.7)),
          ));
        }
        if (today.isEmpty) {
          list.add(FlyText.main35('今天没有课', color: themeProvider.colorNavText.withOpacity(0.4)));
        }
      }
    } catch (e) {}
    if (list.isEmpty) {
      list.add(FlyText.main35('暂无课程', color: themeProvider.colorNavText.withOpacity(0.4)));
    }
    return list;
  }

  List<Widget> _examRows() {
    List<Widget> list = [];
    var exams = _nearExams();
    if (exams.isEmpty) {
      list.add(FlyText.main35('近期没有考试', color: themeProvider.colorNavText.withOpacity(0.4)));
    } else {
      for (var e in exams) {
        list.add(Padding(
          padding: EdgeInsets.only(bottom: 6),
          child: FlyText.main35(e, maxLine: 1, color: themeProvider.colorNavText.withOpacity(0.7)),
        ));
      }
    }
    return list;
  }
}