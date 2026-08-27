// Copyright (c) 2026 AndersOnLin4-Design. Licensed under the MIT License.
// See LICENSE-MIT in the repository root for details.

//待办页(首页)
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flying_kxz/flying_ui_kit/Text/text.dart';
import 'package:flying_kxz/flying_ui_kit/Theme/theme.dart';
import 'package:flying_kxz/flying_ui_kit/config.dart';
import 'package:flying_kxz/flying_ui_kit/container.dart';
import 'package:flying_kxz/flying_ui_kit/my_bottom_sheet.dart';
import 'package:flying_kxz/flying_ui_kit/toast.dart';
import 'package:flying_kxz/Model/global.dart';
import 'package:flying_kxz/Model/prefs.dart';
import 'package:flying_kxz/pages/navigator_page_child/course_table/utils/course_data.dart';
import 'package:flying_kxz/pages/navigator_page_child/course_table/utils/course_provider.dart';
import 'package:flying_kxz/pages/navigator_page_child/diy_page_child/exam/exam_data.dart';
import 'package:flying_kxz/pages/navigator_page_child/todo/todo_add_page.dart';
import 'package:flying_kxz/pages/navigator_page_child/todo/todo_data.dart';
import 'package:flying_kxz/pages/navigator_page_child/todo/todo_notify.dart';
import 'package:flying_kxz/pages/navigator_page_child/achievement/achievement_service.dart';
import 'package:flying_kxz/flying_ui_kit/float_ball.dart';
import 'package:provider/provider.dart';

import '../../navigator_page.dart';

//小节课时间(与课表页一致)
final List<List<String>> lessonStartEndTimes = [
  ["08:00", "08:50"],
  ["08:55", "09:45"],
  ["10:15", "11:05"],
  ["11:10", "12:00"],
  ["14:00", "14:50"],
  ["14:55", "15:45"],
  ["16:15", "17:05"],
  ["17:10", "18:00"],
  ["19:00", "19:50"],
  ["19:55", "20:45"],
];
final List<String> weekNames = [
  '周一', '周二', '周三', '周四', '周五', '周六', '周日',
];

class TodoPage extends StatefulWidget {
  @override
  _TodoPageState createState() => _TodoPageState();
}

class _TodoPageState extends State<TodoPage>
    with AutomaticKeepAliveClientMixin, WidgetsBindingObserver {
  ThemeProvider themeProvider;
  CourseProvider courseProvider;
  Timer timer;
  List<TodoData> todoCurList = [];
  List<TodoData> todoDoneList = [];
  bool showDone = false;
  TextEditingController quickController = new TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    //本地数据兜底加载(main已预加载)
    if (Global.todoList.isEmpty && Prefs.todoData != null) {
      Global.todoList = TodoData.todoJsonDecode(Prefs.todoData);
    }
    TodoNotify.checkDueReminders();
    //启动补生成：错过的周期任务按开关策略处理
    TodoData.catchUpMissed();
    refreshLists();
    //仅做界面刷新(倒计时/过期状态)，不做提醒轮询
    timer = Timer.periodic(Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer?.cancel();
    super.dispose();
  }

  @override
  void deactivate() {
    //从组件树移除时同步停表+收起键盘
    timer?.cancel();
    FocusScope.of(context).unfocus();
    super.deactivate();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      TodoNotify.checkDueReminders();
      refreshLists();
      if (mounted) setState(() {});
    }
  }

  void refreshLists() {
    todoCurList = [];
    todoDoneList = [];
    for (var item in Global.todoList) {
      if (item.done) {
        todoDoneList.add(item);
      } else {
        todoCurList.add(item);
      }
    }
    //等级高的在前,有截止时间的且更早的在前
    todoCurList.sort((a, b) {
      int cmp = b.priority.compareTo(a.priority);
      if (cmp != 0) return cmp;
      DateTime da = a.deadline ?? DateTime(2100);
      DateTime db = b.deadline ?? DateTime(2100);
      return da.compareTo(db);
    });
    //最近完成的在前
    todoDoneList.sort((a, b) {
      DateTime ta = a.doneTime ?? DateTime.now();
      DateTime tb = b.doneTime ?? DateTime.now();
      return tb.compareTo(ta);
    });
  }

  //快速添加待办
  void quickAdd() {
    if (quickController.text.isEmpty) {
      showToast('先输入待办内容~');
      return;
    }
    var newTodo = TodoData(title: quickController.text.trim());
    Global.todoList.add(newTodo);
    TodoData.saveAll(Global.todoList);
    TodoNotify.rescheduleAll();
    sendInfo('待办', '快速添加了待办:' + newTodo.title);
    quickController.clear();
    FocusScope.of(context).unfocus();
    refreshLists();
    setState(() {});
    showToast('已添加');
  }

  //详细添加待办
  void add() async {
    await showFlyModalBottomSheet(
      context: context,
      isScrollControlled: false,
      backgroundColor: Theme.of(context).cardColor.withOpacity(1),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadiusValue)),
      builder: (BuildContext context) {
        return TodoAddView();
      },
    );
    refreshLists();
    setState(() {});
  }

  //编辑待办
  void edit(TodoData todo) async {
    await showFlyModalBottomSheet(
      context: context,
      isScrollControlled: false,
      backgroundColor: Theme.of(context).cardColor.withOpacity(1),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadiusValue)),
      builder: (BuildContext context) {
        return TodoAddView(todo: todo);
      },
    );
    refreshLists();
    setState(() {});
  }

  //快速完成/取消完成
  void toggleDone(TodoData todo) {
    if (!todo.done) {
      todo.finish();
      showToast(todo.repeating ? '已完成，已顺延到下一周期' : '已完成');
      sendInfo('待办', '完成了待办:' + todo.title);
    } else {
      todo.unfinish();
    }
    TodoData.saveAll(Global.todoList);
    TodoNotify.rescheduleAll();
    refreshLists();
    setState(() {});
    AchievementService.checkAll();
  }

  //长按删除
  void delete(TodoData todo) async {
    bool confirm = await showFrostedConfirm(
        context, '确定删除此待办？',
        okColor: themeProvider.colorMain);
    if (confirm != true) return;
    Global.todoList.remove(todo);
    TodoData.saveAll(Global.todoList);
    TodoNotify.rescheduleAll();
    sendInfo('待办', '删除了待办:' + todo.title);
    refreshLists();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    themeProvider = Provider.of<ThemeProvider>(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        systemOverlayStyle: themeProvider.simpleMode
            ? SystemUiOverlayStyle.dark
            : SystemUiOverlayStyle.light,
        leading: IconButton(
          icon: Icon(
            Icons.beach_access_rounded,
            color: TodoData.slackToday()
                ? themeProvider.colorMain
                : themeProvider.colorNavText.withOpacity(0.4),
            size: fontSizeMain40 * 1.2,
          ),
          tooltip: '摆烂模式',
          onPressed: () {
            bool newState = !TodoData.slackToday();
            TodoData.setSlackToday(newState);
            if (newState) AchievementService.markFlagAndCheck('slackUsed');
            showToast(newState ? '摆烂模式已开启' : '摆烂模式已关闭');
            refreshLists();
            setState(() {});
          },
        ),
        title: FlyText.title45('待办',
            color: themeProvider.colorNavText, fontWeight: FontWeight.w600),
        actions: [
          IconButton(
            icon: Icon(Icons.tune, color: themeProvider.colorNavText,),
            tooltip: '提醒设置',
            onPressed: () => showSettingsSheet(),
          )
        ],
      ),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(100),
          boxShadow: [
            //苹果风格的柔和弥散阴影
            BoxShadow(
              color: Colors.black
                  .withOpacity(themeProvider.darkMode ? 0.45 : 0.12),
              blurRadius: 24,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: FloatingActionButton(
          heroTag: 'todo_add_fab',
          elevation: 0,
          highlightElevation: 0,
          backgroundColor: Theme.of(context).cardColor,
          onPressed: () => add(),
          child: Icon(
            Icons.add,
            size: fontSizeMain40 * 1.6,
            color: themeProvider.colorMain,
          ),
        ),
      ),
      body: SingleChildScrollView(
        physics: BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(spaceCardMarginRL, 0, spaceCardMarginRL,
            spaceCardMarginBigTB * 6),
        child: Wrap(
          runSpacing: spaceCardMarginTB,
          children: [todayCard(), quickAddBar(), todoListView()],
        ),
      ),
    );
  }

  ///今日聚合卡片：今日课程+待办概览+临近考试
  Widget todayCard() {
    var nowDate = DateTime.now();
    return FlyContainer(
      transValue: themeProvider.transCard,
      width: double.infinity,
      padding: EdgeInsets.all(spaceCardPaddingRL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              FlyText.title45('${nowDate.month}月${nowDate.day}日',
                  fontWeight: FontWeight.bold,
                  color: themeProvider.colorNavText),
              SizedBox(width: spaceCardPaddingTB,),
              FlyText.main35(weekNames[nowDate.weekday - 1],
                  color: themeProvider.colorNavText.withOpacity(0.5)),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 1,
                  color: themeProvider.colorNavText.withOpacity(0.12),
                ),
              )
            ],
          ),
          todayCourseView(),
          SizedBox(height: spaceCardPaddingTB,),
          todoSummaryView(),
          SizedBox(height: spaceCardPaddingTB,),
          nearExamView(),
        ],
      ),
    );
  }

  //概览行
  Widget summaryRow(IconData iconData, String info, Color infoColor,
      {String subInfo = '', Color subColor}) {
    return Row(
      children: [
        Icon(iconData, size: fontSizeMini38 * 1.2, color: infoColor,),
        SizedBox(width: spaceCardPaddingTB / 2,),
        Expanded(child: FlyText.main35(info, color: infoColor)),
        subInfo == ''
            ? Container()
            : FlyText.main35(subInfo, color: subColor ?? Colors.redAccent)
      ],
    );
  }

  //今日课程概览
  Widget todayCourseView() {
    if (Prefs.courseData == null) {
      return summaryRow(Icons.school, '还没有导入课表，去课表页导入吧~',
          themeProvider.colorNavText.withOpacity(0.5));
    }
    courseProvider = courseProvider ?? new CourseProvider();
    var nowDate = DateTime.now();
    
    //开学前检查：当前日期早于开学日期时不显示课表
    if (courseProvider.admissionDate != null &&
        nowDate.isBefore(courseProvider.admissionDate)) {
      int daysLeft =
          courseProvider.admissionDate.difference(nowDate).inDays + 1;
      return summaryRow(Icons.school,
          '假期中 · 距开学还有 $daysLeft 天',
          themeProvider.colorNavText.withOpacity(0.4));
    }
    
    List<CourseData> curCourses = [];
    if (courseProvider.curWeek >= 1 && courseProvider.curWeek <= 22) {
      for (var course in courseProvider.info[courseProvider.curWeek]) {
        if (course.weekNum == nowDate.weekday) curCourses.add(course);
      }
    }
    curCourses.sort((a, b) => a.lessonNum.compareTo(b.lessonNum));
    if (curCourses.isEmpty) {
      return summaryRow(Icons.school, '今天没有课，好好享受吧~',
          themeProvider.colorNavText.withOpacity(0.5));
    }
    //找下一节还没结束的课
    CourseData nextCourse;
    for (var course in curCourses) {
      if (courseEndTime(course).isAfter(DateTime.now())) {
        nextCourse = course;
        break;
      }
    }
    String courseInfo;
    if (nextCourse != null) {
      String location =
          nextCourse.location == '' ? '' : ' @' + nextCourse.location;
      courseInfo = nextCourse.title + location;
    } else {
      courseInfo = '今日课程已结束(${curCourses.length}节)';
    }
    return summaryRow(
        Icons.school,
        '今日课程${curCourses.length}节 | $courseInfo',
        themeProvider.colorNavText.withOpacity(nextCourse != null ? 0.8 : 0.5));
  }

  DateTime courseEndTime(CourseData course) {
    int endIndex = (course.lessonNum + course.durationNum - 2).clamp(0, 9);
    var timeStr = lessonStartEndTimes[endIndex][1];
    var nowDate = DateTime.now();
    return DateTime(nowDate.year, nowDate.month, nowDate.day,
        int.parse(timeStr.substring(0, 2)), int.parse(timeStr.substring(3)));
  }

  //待办概览
  Widget todoSummaryView() {
    int undoneCount = 0;
    int overdueCount = 0;
    for (var item in todoCurList) {
      undoneCount++;
      if (item.overdue) overdueCount++;
    }
    String info = undoneCount == 0 ? '待办全部完成，棒棒的~' : '还有 $undoneCount 项待办未完成';
    Color infoColor =
        themeProvider.colorNavText.withOpacity(undoneCount == 0 ? 0.5 : 0.8);
    return summaryRow(Icons.check_circle_outline, info, infoColor,
        subInfo: overdueCount > 0 ? '$overdueCount 项已过期' : '',
        subColor: Colors.redAccent);
  }

  //临近考试
  Widget nearExamView() {
    if (Prefs.examData != null && Global.examList.isEmpty) {
      Global.examList = ExamData.examJsonDecode(Prefs.examData);
    }
    ExamData nearestExam;
    for (var exam in Global.examList) {
      if (exam.out) continue;
      if (nearestExam == null ||
          DateTime(exam.year, exam.month, exam.day)
              .isBefore(DateTime(nearestExam.year, nearestExam.month, nearestExam.day))) {
        nearestExam = exam;
      }
    }
    if (nearestExam == null) {
      return summaryRow(Icons.timer, '近期没有考试安排~',
          themeProvider.colorNavText.withOpacity(0.5));
    }
    int daysLeft = DateTime(nearestExam.year, nearestExam.month, nearestExam.day)
            .difference(DateTime.now())
            .inDays +
        1;
    Color infoColor;
    if (daysLeft <= 7) {
      infoColor = colorExamCard[0];
    } else if (daysLeft <= 15) {
      infoColor = colorExamCard[1];
    } else if (daysLeft <= 30) {
      infoColor = colorExamCard[2];
    } else {
      infoColor = colorExamCard[3];
    }
    return summaryRow(
        Icons.timer,
        daysLeft <= 1
            ? '「${nearestExam.courseName}」今天考试！'
            : '距「${nearestExam.courseName}」还有 $daysLeft 天',
        infoColor);
  }

  //快速添加输入条
  Widget quickAddBar() {
    FocusNode _quickFocus = FocusNode();
    return Container(
      padding:
          EdgeInsets.fromLTRB(spaceCardPaddingRL, 0, spaceCardPaddingTB / 2, 0),
      decoration: BoxDecoration(
          color: Theme.of(context).disabledColor.withOpacity(0.6),
          borderRadius: BorderRadius.circular(borderRadiusValue)),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: quickController,
              focusNode: _quickFocus,
              style: TextStyle(fontSize: fontSizeMain40,color: themeProvider.colorNavText),
              decoration: InputDecoration(
                  hintStyle: TextStyle(fontSize: fontSizeMain40),
                  border: InputBorder.none,
                  hintText: '快速添加待办，回车或点右侧 +'),
              onSubmitted: (_) {
                quickAdd();
                _quickFocus.unfocus();
              },
            ),
          ),
          InkWell(
            onTap: () => quickAdd(),
            child: Padding(
              padding: EdgeInsets.all(spaceCardPaddingTB / 2),
              child: Icon(
                Icons.add_circle_outline,
                size: fontSizeMain40 * 1.4,
                color: themeProvider.colorMain,
              ),
            ),
          )
        ],
      ),
    );
  }

  //待办列表
  Widget todoListView() {
    return FlyContainer(
      transValue: themeProvider.transCard * 0.6,
      width: double.infinity,
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(spaceCardPaddingRL, spaceCardPaddingTB,
                spaceCardPaddingRL, spaceCardPaddingTB),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                FlyText.main35('我的待办',
                    color: themeProvider.colorNavText.withOpacity(0.5)),
                InkWell(
                  onTap: () => showTemplateSheet(),
                  borderRadius: BorderRadius.circular(100),
                  child: Padding(
                    padding: EdgeInsets.all(spaceCardPaddingTB / 3),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.bookmarks_outlined,
                            size: fontSizeMain40,
                            color:
                                themeProvider.colorNavText.withOpacity(0.45)),
                        SizedBox(width: fontSizeTip33 / 4,),
                        FlyText.mini25('模板'),
                      ],
                    ),
                  ),
                )
              ],
            ),
          ),
          todoCurList.isEmpty
              ? Padding(
                  padding: EdgeInsets.all(spaceCardMarginBigTB),
                  child: Row(
                    children: [
                      Expanded(
                        child: FlyText.main35('暂无待办，快去添加吧~',
                            textAlign: TextAlign.center,
                            color: themeProvider.colorNavText.withOpacity(0.4)),
                      )
                    ],
                  ),
                )
              : Column(
                  children: todoCurList.map((item) => todoRow(item)).toList()),
          doneFilterButton(),
          doneView()
        ],
      ),
    );
  }

  //提醒设置面板：勿扰时段 + 周期补生成 + 摆烂模式 + 悬浮球
  void showSettingsSheet() {
    bool dnd = Prefs.dndEnabled ?? true;
    bool catchUp = Prefs.catchUpRepeat ?? false;
    bool slack = TodoData.slackToday();
    bool floatBall = Prefs.floatBallEnabled ?? false;
    showFlyModalBottomSheet(
      context: context,
      isScrollControlled: false,
      backgroundColor: Theme.of(context).cardColor.withOpacity(1),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadiusValue)),
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(builder: (context, setSheetState) {
          return Container(
            padding: EdgeInsets.all(spaceCardPaddingRL),
            child: Wrap(
              runSpacing: spaceCardPaddingTB,
              children: [
                Center(
                  child: FlyText.title45('提醒与模式', fontWeight: FontWeight.bold),
                ),
                switchRow('勿扰时段', '不弹待办提醒，系统通知自动顺延',
                    dnd, (v) {
                  setSheetState(() => dnd = v);
                  setState(() => Prefs.dndEnabled = v);
                }),
                //勿扰自定义时段选择
                if (dnd)
                  Padding(
                    padding: EdgeInsets.fromLTRB(0, 0, 0, spaceCardPaddingTB / 2),
                    child: Row(
                      children: [
                        SizedBox(width: spaceCardPaddingRL,),
                        FlyText.main35('时段  ',
                            color: themeProvider.colorNavText.withOpacity(0.5)),
                        Expanded(child: Container()),
                        InkWell(
                          onTap: () => _pickDndHour(true, (h) {
                            setState(() => Prefs.dndStart = h);
                            setSheetState(() {});
                          }),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: fontSizeTip33, vertical: fontSizeTip33 / 3),
                            decoration: BoxDecoration(
                                color: themeProvider.colorMain.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(100)),
                            child: FlyText.main35(
                                '${Prefs.dndStart}:00',
                                color: themeProvider.colorMain),
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: fontSizeTip33 / 2),
                          child: FlyText.main35('→',
                              color: themeProvider.colorNavText.withOpacity(0.4)),
                        ),
                        InkWell(
                          onTap: () => _pickDndHour(false, (h) {
                            setState(() => Prefs.dndEnd = h);
                            setSheetState(() {});
                          }),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: fontSizeTip33, vertical: fontSizeTip33 / 3),
                            decoration: BoxDecoration(
                                color: themeProvider.colorMain.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(100)),
                            child: FlyText.main35(
                                '${Prefs.dndEnd}:00',
                                color: themeProvider.colorMain),
                          ),
                        ),
                        SizedBox(width: spaceCardPaddingRL,),
                      ],
                    ),
                  ),
                switchRow('补生成错过的周期任务', '开启：关机/杀后台错过的周期保留为"已过期"供回顾\n关闭：自动顺延到最近一个未来周期(推荐)',
                    catchUp, (v) {
                  setSheetState(() => catchUp = v);
                  setState(() => Prefs.catchUpRepeat = v);
                }),
                switchRow('今日摆烂模式', '开启后过期不标红、不催促，次日自动解除并整体顺延一天\n偶尔摆烂没关系：)',
                    slack, (v) {
                  setSheetState(() => slack = v);
                  TodoData.setSlackToday(v);
                  if (v) AchievementService.markFlagAndCheck('slackUsed');
                  refreshLists();
                  setState(() {});
                }),
                switchRow('悬浮快捷球', '任意界面浮窗点击即可快速添加待办',
                    floatBall, (v) {
                  setSheetState(() => floatBall = v);
                  setState(() => Prefs.floatBallEnabled = v);
                  FloatBallService.setEnabled(v);
                  if (v) AchievementService.markFlagAndCheck('floatBallUsed');
                }),
                SizedBox(height: spaceCardMarginTB,),
                Center(
                  child: FlatButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    child: FlyText.main40('完成', color: themeProvider.colorMain),
                  ),
                )
              ],
            ),
          );
        });
      },
    );
  }

  Widget switchRow(String title, String sub, bool value, ValueChanged<bool> onChanged) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FlyText.main40(title, color: themeProvider.colorNavText),
              SizedBox(height: fontSizeTip33 / 4,),
              FlyText.miniTip30(sub),
            ],
          ),
        ),
        Switch(value: value, activeColor: themeProvider.colorMain, onChanged: onChanged)
      ],
    );
  }

  //选择勿扰小时数(磨砂弹窗)
  void _pickDndHour(bool isStart, ValueChanged<int> onPicked) {
    showFrostedDialog(
      context: context,
      builder: (ctx) => SizedBox(
        height: 300,
        child: GridView.count(
          crossAxisCount: 4,
          padding: EdgeInsets.all(spaceCardPaddingRL),
          children: [
            for (int h = 0; h < 24; h++)
              InkWell(
                onTap: () { onPicked(h); Navigator.pop(ctx); },
                borderRadius: BorderRadius.circular(borderRadiusValue),
                child: Center(
                  child: FlyText.main40('${h}:00',
                      color: h == (isStart ? Prefs.dndStart : Prefs.dndEnd)
                          ? themeProvider.colorMain
                          : themeProvider.colorNavText.withOpacity(0.6)),
                ),
              )
          ],
        ),
      ),
    );
  }

  //模板面板：点击快速新建，长按删除
  void showTemplateSheet() async {
    await showFlyModalBottomSheet(
      context: context,
      isScrollControlled: false,
      backgroundColor: Theme.of(context).cardColor.withOpacity(1),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadiusValue)),
      builder: (BuildContext sheetContext) {
        var templates = TodoData.templates();
        return Container(
          padding: EdgeInsets.all(spaceCardPaddingRL),
          constraints: BoxConstraints(maxHeight: ScreenUtil().setHeight(deviceHeight * 0.5)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: FlyText.title45('待办模板', fontWeight: FontWeight.bold)),
              SizedBox(height: spaceCardPaddingTB,),
              templates.isEmpty
                  ? Padding(
                      padding: EdgeInsets.symmetric(vertical: spaceCardMarginBigTB),
                      child: Center(
                        child: FlyText.mainTip35('还没有模板\n新建待办时勾选"保存为模板"即可收藏',
                            textAlign: TextAlign.center),
                      ),
                    )
                  : Flexible(
                      child: SingleChildScrollView(
                        physics: BouncingScrollPhysics(),
                        child: Column(
                          children: [
                            for (int i = 0; i < templates.length; i++)
                              templateRow(sheetContext, i, templates[i])
                          ],
                        ),
                      ),
                    )
            ],
          ),
        );
      },
    );
  }

  Widget templateRow(BuildContext sheetContext, int index, Map<String, dynamic> t) {
    String repeatName = '';
    int rt = t['repeatType'] ?? 0;
    if (rt > 0 && rt < TodoData.repeatNames.length) {
      repeatName = ' · ' + TodoData.repeatNames[rt];
    }
    return InkWell(
      onTap: () {
        Navigator.pop(sheetContext);
        addFromTemplate(t);
      },
      onLongPress: () {
        TodoData.deleteTemplate(index);
        Navigator.pop(sheetContext);
        showToast('已删除模板');
        showTemplateSheet();
      },
      child: Container(
        padding:
            EdgeInsets.fromLTRB(spaceCardPaddingRL / 2, spaceCardPaddingTB / 2,
                spaceCardPaddingRL / 2, spaceCardPaddingTB / 2),
        decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: themeProvider.colorNavText.withOpacity(0.08)))),
        child: Row(
          children: [
            Icon(Icons.bookmark_border,
                size: fontSizeMain40 * 0.9,
                color: themeProvider.colorNavText.withOpacity(0.35)),
            SizedBox(width: spaceCardPaddingTB / 2,),
            Expanded(
              child: FlyText.main35((t['title'] ?? '').toString() + repeatName,
                  maxLine: 1, color: themeProvider.colorNavText.withOpacity(0.85)),
            ),
            FlyText.miniTip25('点用/长按删'),
          ],
        ),
      ),
    );
  }

  //从模板快速新建
  void addFromTemplate(Map<String, dynamic> t) async {
    await showFlyModalBottomSheet(
      context: context,
      isScrollControlled: false,
      backgroundColor: Theme.of(context).cardColor.withOpacity(1),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadiusValue)),
      builder: (BuildContext context) {
        return TodoAddView(template: t);
      },
    );
    AchievementService.markFlagAndCheck('templateUsed');
    refreshLists();
    setState(() {});
  }

  //过期快捷延期
  void extendTodo(TodoData todo, int days) {
    todo.extendDays(days);
    TodoData.saveAll(Global.todoList);
    AchievementService.markFlagAndCheck('extendUsed');
    TodoNotify.rescheduleAll();
    showToast('已延期 $days 天');
    refreshLists();
    setState(() {});
  }

  Widget doneFilterButton() {
    if (todoDoneList.isEmpty) return Container();
    return InkWell(
      onTap: () {
        setState(() {
          showDone = !showDone;
        });
      },
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FlyText.main35('已完成（${todoDoneList.length}）',
              color: themeProvider.colorNavText.withOpacity(0.5)),
          Container(
            child: Icon(
              !showDone
                  ? Icons.keyboard_arrow_down
                  : Icons.keyboard_arrow_up,
              color: themeProvider.colorNavText.withOpacity(0.5),
            ),
          )
        ],
      ),
    );
  }

  Widget doneView() {
    if (!showDone || todoDoneList.isEmpty) return SizedBox(height: spaceCardPaddingTB,);
    return Column(
      children: [
        SizedBox(height: spaceCardPaddingTB,),
        Column(
            children: todoDoneList.map((item) => todoRow(item)).toList()),
        SizedBox(height: spaceCardPaddingTB,)
      ],
    );
  }

  //单个待办行(支持滑动：右滑完成/左滑延后一天)
  Widget todoRow(TodoData todo) {
    Color mainColor = themeProvider.colorNavText;
    double textTrans = todo.done ? 0.3 : 0.85;
    return Dismissible(
      key: ValueKey(todo.id.toString() + '_' + todo.done.toString()),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          toggleDone(todo);
        } else {
          extendTodo(todo, 1);
        }
        return false;
      },
      background: Container(
        alignment: Alignment.centerLeft,
        padding: EdgeInsets.only(left: spaceCardPaddingRL),
        decoration: BoxDecoration(
            color: Colors.green.withOpacity(0.15),
            borderRadius: BorderRadius.circular(borderRadiusValue)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.check_circle_outline, color: Colors.green,),
          SizedBox(width: fontSizeTip33 / 3,),
          FlyText.mini30('完成', color: Colors.green)
        ]),
      ),
      secondaryBackground: Container(
        alignment: Alignment.centerRight,
        padding: EdgeInsets.only(right: spaceCardPaddingRL),
        decoration: BoxDecoration(
            color: colorExamCard[1].withOpacity(0.15),
            borderRadius: BorderRadius.circular(borderRadiusValue)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          FlyText.mini30('延后1天', color: colorExamCard[1]),
          SizedBox(width: fontSizeTip33 / 3,),
          Icon(Icons.schedule_rounded, color: colorExamCard[1]),
        ]),
      ),
      child: InkWell(
        onTap: () => edit(todo),
        onLongPress: () => delete(todo),
        child: Container(
          margin: EdgeInsets.fromLTRB(spaceCardPaddingRL / 2, 0,
              spaceCardPaddingRL / 2, spaceCardPaddingTB),
          padding: EdgeInsets.symmetric(
              horizontal: spaceCardPaddingRL / 2,
              vertical: spaceCardPaddingTB / 2),
          decoration: BoxDecoration(
              color: Theme.of(context).cardColor.withOpacity(themeProvider.transCard),
              borderRadius: BorderRadius.circular(borderRadiusValue),
              border: Border.all(color: Colors.white.withOpacity(0.08), width: 0.5),
              boxShadow: [boxShadowMain]),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                InkWell(
                  onTap: () => toggleDone(todo),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(0, 0, spaceCardPaddingTB / 2, 0),
                    child: Icon(
                      todo.done ? Icons.check_circle : Icons.radio_button_unchecked,
                      size: fontSizeMain40 * 1.2,
                      color: todo.done
                          ? themeProvider.colorMain
                          : themeProvider.colorNavText.withOpacity(0.3),
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          priorityTag(todo),
                          SizedBox(width: spaceCardPaddingTB / 2,),
                          Expanded(
                            child: FlyText.main35(todo.title,
                                maxLine: 2,
                                fontWeight: FontWeight.w500,
                                color: mainColor.withOpacity(textTrans)),
                          ),
                        ],
                      ),
                      //仅有标签时才显示间距和标签行，防止空标签把标题推上去
                      if (todo.deadline != null || todo.remindTime != null || todo.repeating) ...[
                        SizedBox(height: spaceCardPaddingTB / 2,),
                        Wrap(
                          spacing: spaceCardPaddingTB,
                          runSpacing: spaceCardPaddingTB / 4,
                          children: [
                            deadlineTag(todo),
                            remindTag(todo),
                            repeatTag(todo)
                          ],
                        ),
                      ],
                      if (todo.overdue && !todo.repeating)
                        Padding(
                          padding: EdgeInsets.fromLTRB(0, spaceCardPaddingTB / 3, 0, 0),
                          child: Row(
                            children: [
                              extendButton(todo, 1),
                              SizedBox(width: spaceCardPaddingTB / 2,),
                              extendButton(todo, 3)
                            ],
                          ),
                        ),
                    ],
                  ),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
  //等级标签
  Widget priorityTag(TodoData todo) {
    //无灰 低绿 中蓝 高红(中/高色相拉开,一眼可辨)
    List<Color> colors = [
      Colors.grey,
      Colors.green,
      Colors.blue,
      Colors.redAccent
    ];
    bool show = !todo.done && todo.priority > 0;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: fontSizeTip33 / 2),
      decoration: BoxDecoration(
          color: colors[todo.priority].withOpacity(show ? 0.15 : 0.05),
          borderRadius: BorderRadius.circular(100)),
      child: FlyText.mini30(TodoData.priorityNames[todo.priority],
          color: colors[todo.priority].withOpacity(show ? 1 : 0.4)),
    );
  }

  //截止时间标签
  Widget deadlineTag(TodoData todo) {
    if (todo.deadline == null) return Container();
    DateTime nowDate = DateTime.now();
    String text;
    Color color;
    if (!todo.done && todo.deadline.isBefore(nowDate)) {
      if (TodoData.slackToday()) {
        //摆烂日：过期不标红
        text = '摆烂中';
        color = themeProvider.colorNavText.withOpacity(0.35);
      } else {
        text = '已过期';
        color = Colors.redAccent;
      }
    } else if (todo.deadline.year == nowDate.year &&
        todo.deadline.month == nowDate.month &&
        todo.deadline.day == nowDate.day) {
      text = '今天 ' + _two(todo.deadline.hour) + ':' + _two(todo.deadline.minute);
      color = Colors.deepOrangeAccent;
    } else {
      int daysLeft = todo.deadline.difference(nowDate).inDays;
      text = daysLeft < 1
          ? '明天截止'
          : '剩 $daysLeft 天';
      color = daysLeft <= 1
          ? Colors.deepOrangeAccent
          : themeProvider.colorNavText.withOpacity(0.45);
    }
    if (todo.done) {
      color = themeProvider.colorNavText.withOpacity(0.3);
    }
    return tagRow(Icons.event, text, color);
  }

  //提醒时间标签
  Widget remindTag(TodoData todo) {
    if (todo.remindTime == null) return Container();
    return tagRow(
        Icons.notifications_active_outlined,
        '提醒 ' +
            (todo.remindTime.month.toString() +
                '-' +
                _two(todo.remindTime.day) +
                ' ' +
                _two(todo.remindTime.hour) +
                ':' +
                _two(todo.remindTime.minute)),
        themeProvider.colorNavText.withOpacity(0.45));
  }

  //周期标签
  Widget repeatTag(TodoData todo) {
    if (!todo.repeating) return Container();
    return tagRow(Icons.loop, TodoData.repeatNames[todo.repeatType],
        themeProvider.colorMain.withOpacity(0.8));
  }

  //延期快捷按钮
  Widget extendButton(TodoData todo, int days) {
    return InkWell(
      borderRadius: BorderRadius.circular(100),
      onTap: () => extendTodo(todo, days),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: fontSizeTip33 * 1.2, vertical: fontSizeTip33 / 3),
        decoration: BoxDecoration(
            color: themeProvider.colorMain.withOpacity(0.12),
            borderRadius: BorderRadius.circular(100)),
        child: FlyText.mini30('一键延期 $days 天', color: themeProvider.colorMain),
      ),
    );
  }

  Widget tagRow(IconData iconData, String text, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(iconData, size: fontSizeTip33 * 1.1, color: color,),
        SizedBox(width: fontSizeTip33 / 3,),
        FlyText.mini30(text, color: color)
      ],
    );
  }

  String _two(int num) => num < 10 ? '0' + num.toString() : num.toString();

  @override
  bool get wantKeepAlive => true;
}
