// Copyright (c) 2026 AndersOnLin4-Design. Licensed under the MIT License.
// See LICENSE-MIT in the repository root for details.

//目标页
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flying_kxz/flying_ui_kit/Text/text.dart';
import 'package:flying_kxz/flying_ui_kit/Theme/theme.dart';
import 'package:flying_kxz/flying_ui_kit/config.dart';
import 'package:flying_kxz/flying_ui_kit/container.dart';
import 'package:flying_kxz/flying_ui_kit/fly_chip.dart';
import 'package:flying_kxz/flying_ui_kit/export_util.dart';
import 'package:flying_kxz/flying_ui_kit/my_bottom_sheet.dart';
import 'package:flying_kxz/flying_ui_kit/toast.dart';
import 'package:flying_kxz/Model/global.dart';
import 'package:flying_kxz/Model/prefs.dart';
import 'package:flying_kxz/pages/navigator_page.dart';
import 'package:flying_kxz/pages/navigator_page_child/goal/goal_add_page.dart';
import 'package:flying_kxz/pages/navigator_page_child/goal/goal_data.dart';
import 'package:flying_kxz/pages/navigator_page_child/todo/todo_data.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:percent_indicator/linear_percent_indicator.dart';
import 'package:provider/provider.dart';

class GoalPage extends StatefulWidget {
  @override
  _GoalPageState createState() => _GoalPageState();
}

class _GoalPageState extends State<GoalPage>
    with AutomaticKeepAliveClientMixin {
  ThemeProvider themeProvider;
  int curType = 0;//当前查看的目标类型
  bool showArchived = false;//归档区展开
  GlobalKey _statBoundaryKey = GlobalKey();
  GlobalKey _detailBoundaryKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    //本地数据兜底加载(main已预加载)
    if (Global.goalList.isEmpty && Prefs.goalData != null) {
      Global.goalList = GoalData.goalJsonDecode(Prefs.goalData);
    }
  }

  //添加目标
  void add() async {
    await showFlyModalBottomSheet(
      context: context,
      isScrollControlled: false,
      backgroundColor: Theme.of(context).cardColor.withOpacity(1),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadiusValue)),
      builder: (BuildContext context) {
        return GoalAddView();
      },
    );
    setState(() {});
  }

  //编辑目标
  void edit(GoalData goal) async {
    await showFlyModalBottomSheet(
      context: context,
      isScrollControlled: false,
      backgroundColor: Theme.of(context).cardColor.withOpacity(1),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadiusValue)),
      builder: (BuildContext context) {
        return GoalAddView(goal: goal);
      },
    );
    setState(() {});
  }

  //完成/取消完成目标
  void toggleDone(GoalData goal) {
    if (!goal.done) {
      goal.done = true;
      goal.doneTime = DateTime.now();
      showToast('目标达成！');
      sendInfo('目标', '完成了目标:' + goal.title);
    } else {
      goal.done = false;
      goal.doneTime = null;
    }
    GoalData.saveAll(Global.goalList);
    setState(() {});
  }

  //长按删除
  void delete(GoalData goal) async {
    bool confirm = await showFrostedConfirm(
        context, '确定删除此目标？',
        okColor: themeProvider.colorMain);
    if (confirm != true) return;
    Global.goalList.remove(goal);
    GoalData.saveAll(Global.goalList);
    sendInfo('目标', '删除了目标:' + goal.title);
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
        leading: Container(),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        title: FlyText.title45('目标',
            color: themeProvider.colorNavText, fontWeight: FontWeight.w600),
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
          heroTag: 'goal_add_fab',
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
        padding:
            EdgeInsets.fromLTRB(spaceCardMarginRL, 0, spaceCardMarginRL, spaceCardMarginBigTB * 5),
        child: Wrap(
          runSpacing: spaceCardMarginBigTB,
          children: [statCard(), typeTabBar(), goalListView()],
        ),
      ),
    );
  }

  ///完成率统计卡片：可点看明细、可截图分享、可导出CSV
  Widget statCard() {
    return FlyContainer(
      transValue: themeProvider.transCard,
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(spaceCardPaddingRL, spaceCardPaddingTB * 1.5,
          spaceCardPaddingRL, spaceCardPaddingTB * 1.5),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              FlyText.main35('统计看板',
                  color: themeProvider.colorNavText.withOpacity(0.5)),
              InkWell(
                onTap: exportTodosCsv,
                borderRadius: BorderRadius.circular(100),
                child: Padding(
                  padding: EdgeInsets.all(fontSizeTip33 / 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.ios_share,
                          size: fontSizeMain40 * 0.9,
                          color:
                              themeProvider.colorNavText.withOpacity(0.45)),
                      SizedBox(width: fontSizeTip33 / 3,),
                      FlyText.mini25('导出CSV',
                          color: themeProvider.colorNavText.withOpacity(0.45)),
                    ],
                  ),
                ),
              )
            ],
          ),
          RepaintBoundary(
            key: _statBoundaryKey,
            child: Container(
              padding: EdgeInsets.symmetric(vertical: spaceCardPaddingTB / 2),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      if (TodoData.slackToday())
                        Column(
                          children: [
                            Container(
                              height: fontSizeMain40 * 2.5,
                              width: fontSizeMain40 * 2.5,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color:
                                      themeProvider.colorNavText.withOpacity(0.06)),
                              child: FlyText.main35('摆烂',
                                  color:
                                      themeProvider.colorNavText.withOpacity(0.35)),
                            ),
                            SizedBox(height: spaceCardPaddingTB,),
                            FlyText.mini30('摆烂日 · 好好休息',
                                color: themeProvider.colorNavText.withOpacity(0.4)),
                          ],
                        )
                      else
                        ringTap(0, rateRing('今日待办', todayRate(), todayRateInfo())),
                      ringTap(1, rateRing('本周待办', weekRate(), weekRateInfo())),
                      ringTap(2, rateRing('目标达成', goalRate(), goalRateInfo())),
                    ],
                  ),
                  SizedBox(height: spaceCardPaddingTB,),
                  FlyText.miniTip30('完成待办与目标，点亮你的进度条吧~'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  //环形点击区域
  Widget ringTap(int kind, Widget child) {
    return InkWell(
      onTap: () => showRingDetail(kind),
      borderRadius: BorderRadius.circular(borderRadiusValue * 3),
      child: Padding(padding: EdgeInsets.all(fontSizeTip33 / 4), child: child),
    );
  }

  //导出全部待办CSV
  void exportTodosCsv() {
    Map<int, String> goalNames = {};
    for (var g in Global.goalList) {
      goalNames[g.id] = g.title;
    }
    ExportUtil.shareTextFile(ExportUtil.todosCsv(Global.todoList, goalNames),
        'kxz_todos.csv', '矿小助改版·待办数据CSV');
  }

  Widget rateRing(String title, double percent, String centerText) {
    if (percent > 1.0) percent = 1.0;
    Color ringColor;
    if (percent >= 0.8) {
      ringColor = Colors.green;
    } else if (percent >= 0.5) {
      ringColor = colorExamCard[2];
    } else {
      ringColor = colorExamCard[1];
    }
    return Column(
      children: [
        CircularPercentIndicator(
          radius: fontSizeMain40 * 2.5,
          lineWidth: 6.0,
          animation: true,
          animationDuration: 500,
          percent: percent,
          center: FlyText.title45(centerText,
              color: themeProvider.colorNavText, fontWeight: FontWeight.bold),
          circularStrokeCap: CircularStrokeCap.round,
          progressColor: ringColor,
          backgroundColor: Theme.of(context).disabledColor,
        ),
        SizedBox(height: spaceCardPaddingTB,),
        FlyText.main35(title, color: themeProvider.colorNavText.withOpacity(0.6))
      ],
    );
  }

  //今日待办完成率：今日完成的/今日全部(完成的按完成时间算，未完成的按截止或创建于今天)
  double todayRate() {
    int doneCount = 0, totalCount = 0;
    DateTime nowDate = DateTime.now();
    for (var item in Global.todoList) {
      bool belongsToday = false;
      if (item.done &&
          item.doneTime != null &&
          _sameDay(item.doneTime, nowDate)) {
        belongsToday = true;
      }
      if (!item.done && item.deadline != null && _sameDay(item.deadline, nowDate)) {
        belongsToday = true;
      }
      if (!item.done && item.deadline == null && !item.overdue) {
        //无截止时间的未完成待办计入今日
        belongsToday = true;
      }
      if (belongsToday) {
        totalCount++;
        if (item.done) doneCount++;
      }
    }
    if (totalCount == 0) return 0;
    return doneCount / totalCount;
  }

  String todayRateInfo() {
    return _rateText(todayRate());
  }

  //本周待办完成率
  double weekRate() {
    int doneCount = 0, totalCount = 0;
    DateTime nowDate = DateTime.now();
    DateTime monday = DateTime(nowDate.year, nowDate.month, nowDate.day)
        .subtract(Duration(days: nowDate.weekday - 1));
    for (var item in Global.todoList) {
      bool belongsWeek = false;
      if (item.done && item.doneTime != null && item.doneTime.isAfter(monday)) {
        belongsWeek = true;
      }
      if (!item.done && item.deadline != null && item.deadline.isAfter(monday)) {
        belongsWeek = true;
      }
      if (belongsWeek) {
        totalCount++;
        if (item.done) doneCount++;
      }
    }
    if (totalCount == 0) return 0;
    return doneCount / totalCount;
  }

  String weekRateInfo() {
    return _rateText(weekRate());
  }

  //今日归属判断(与todayRate口径一致)
  bool _belongsToday(dynamic t) {
    DateTime nowDate = DateTime.now();
    if (t.done && t.doneTime != null && _sameDay(t.doneTime, nowDate)) return true;
    if (!t.done && t.deadline != null && _sameDay(t.deadline, nowDate)) {
      return true;
    }
    if (!t.done && t.deadline == null) return true;
    return false;
  }

  //本周归属判断
  bool _belongsToWeek(dynamic t) {
    DateTime nowDate = DateTime.now();
    DateTime monday = DateTime(nowDate.year, nowDate.month, nowDate.day)
        .subtract(Duration(days: nowDate.weekday - 1));
    if (t.done && t.doneTime != null && t.doneTime.isAfter(monday)) return true;
    if (!t.done && t.deadline != null && t.deadline.isAfter(monday)) return true;
    if (!t.done && t.deadline == null) return true;
    return false;
  }

  //明细行
  Widget detailRow(dynamic t) {
    String status = t.done ? '已完成' : (t.overdue ? '已过期' : '未完成');
    Color c = t.done ? Colors.green : (t.overdue ? Colors.redAccent : themeProvider.colorNavText.withOpacity(0.5));
    return Padding(
      padding: EdgeInsets.fromLTRB(spaceCardPaddingRL / 2, spaceCardPaddingTB / 2,
          spaceCardPaddingRL / 2, spaceCardPaddingTB / 2),
      child: Row(
        children: [
          Expanded(
              child: FlyText.main35(t.title,
                  maxLine: 1,
                  color: themeProvider.colorNavText.withOpacity(t.done ? 0.35 : 0.9))),
          SizedBox(width: spaceCardPaddingTB,),
          FlyText.mini30(status, color: c)
        ],
      ),
    );
  }

  //环形明细弹窗 + 生成图片分享
  void showRingDetail(int kind) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor.withOpacity(1),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadiusValue)),
      builder: (BuildContext sheetContext) {
        List<Widget> rows = [];
        double percent = 0;
        String title = '';
        if (kind == 0) {
          title = '今日待办明细';
          percent = todayRate();
          for (var t in Global.todoList) {
            if (_belongsToday(t)) rows.add(detailRow(t));
          }
        } else if (kind == 1) {
          title = '本周待办明细';
          percent = weekRate();
          for (var t in Global.todoList) {
            if (_belongsToWeek(t)) rows.add(detailRow(t));
          }
        } else {
          title = '目标达成明细';
          percent = goalRate();
          for (var g in Global.goalList) {
            if (g.archived) continue;
            rows.add(Padding(
              padding: EdgeInsets.fromLTRB(spaceCardPaddingRL / 2,
                  spaceCardPaddingTB / 2, spaceCardPaddingRL / 2, spaceCardPaddingTB / 2),
              child: Row(
                children: [
                  Expanded(
                      child: FlyText.main35(g.title,
                          maxLine: 1,
                          color: themeProvider.colorNavText
                              .withOpacity(g.done ? 0.35 : 0.9))),
                  FlyText.mini30(g.done ? '已达成' : GoalData.typeFullNames[g.type],
                      color: g.done ? Colors.green : themeProvider.colorNavText.withOpacity(0.5)),
                ],
              ),
            ));
          }
        }
        if (rows.isEmpty) {
          rows.add(Padding(
            padding: EdgeInsets.all(spaceCardMarginBigTB),
            child: FlyText.mainTip35('暂无数据'),
          ));
        }
        return Container(
          constraints:
              BoxConstraints(maxHeight: ScreenUtil().setHeight(deviceHeight * 0.75)),
          padding: EdgeInsets.all(spaceCardPaddingRL),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  FlyText.title45(title,
                      fontWeight: FontWeight.bold,
                      color: themeProvider.colorNavText),
                  InkWell(
                    onTap: () =>
                        ExportUtil.shareWidgetPng(_detailBoundaryKey, 'kxz_stats.png'),
                    borderRadius: BorderRadius.circular(100),
                    child: Padding(
                      padding: EdgeInsets.all(fontSizeTip33 / 3),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.photo_camera_outlined,
                              size: fontSizeMain40,
                              color: themeProvider.colorNavText.withOpacity(0.6)),
                          SizedBox(width: fontSizeTip33 / 4,),
                          FlyText.mini25('生成图片')
                        ],
                      ),
                    ),
                  )
                ],
              ),
              SizedBox(height: spaceCardPaddingTB / 2,),
              FlyText.miniTip30('当前完成率 ${(percent * 100).round()}%'),
              Flexible(
                child: SingleChildScrollView(
                  physics: BouncingScrollPhysics(),
                  child: RepaintBoundary(
                    key: _detailBoundaryKey,
                    child: Container(
                      padding: EdgeInsets.all(spaceCardPaddingTB / 2),
                      color: Theme.of(sheetContext).cardColor,
                      child: Column(children: rows),
                    ),
                  ),
                ),
              )
            ],
          ),
        );
      },
    );
  }

  //目标总达成率：已完成目标/全部目标
  double goalRate() {
    if (Global.goalList.isEmpty) return 0;
    int doneCount = 0;
    for (var item in Global.goalList) {
      if (item.done) doneCount++;
    }
    return doneCount / Global.goalList.length;
  }

  String goalRateInfo() {
    return _rateText(goalRate());
  }

  String _rateText(double percent) {
    int percentInt = (percent * 100).round();
    return '$percentInt%';
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  ///类型切换栏：日/周/月/学期
  Widget typeTabBar() {
    List<String> names = GoalData.typeFullNames;
    return Container(
      padding: EdgeInsets.fromLTRB(spaceCardPaddingRL / 2, 0, spaceCardPaddingRL / 2, 0),
      child: Wrap(
        spacing: spaceCardPaddingTB / 2,
        runSpacing: spaceCardPaddingTB / 2,
        children: [
          for (int i = 0; i < names.length; i++)
            InkWell(
              borderRadius: BorderRadius.circular(borderRadiusValue),
              onTap: () => setState(() => curType = i),
              child: Container(
                padding: EdgeInsets.fromLTRB(
                    spaceCardPaddingRL * 0.7,
                    spaceCardPaddingTB / 2,
                    spaceCardPaddingRL * 0.7,
                    spaceCardPaddingTB / 2),
                decoration: BoxDecoration(
                    color: curType == i
                        ? themeProvider.colorMain.withOpacity(0.15)
                        : Theme.of(context).cardColor.withOpacity(themeProvider.transCard * 0.5),
                    borderRadius: BorderRadius.circular(borderRadiusValue),
                    border: Border.all(
                        color: curType == i
                            ? themeProvider.colorMain
                            : Colors.transparent,
                        width: 2)),
                child: FlyText.main35(names[i],
                    color: curType == i
                        ? themeProvider.colorMain
                        : themeProvider.colorNavText.withOpacity(0.6)),
              ),
            )
        ],
      ),
    );
  }

  //目标列表
  Widget goalListView() {
    List<GoalData> curGoals = [];
    List<GoalData> archivedGoals = [];
    for (var item in Global.goalList) {
      if (item.type != curType) continue;
      if (item.archived) {
        archivedGoals.add(item);
      } else {
        curGoals.add(item);
      }
    }
    //未完成在前,剩余时间少的在前
    curGoals.sort((a, b) {
      if (a.done != b.done) return a.done ? 1 : -1;
      return a.deadline.compareTo(b.deadline);
    });
    List<Widget> children = [];
    if (curGoals.isEmpty) {
      children.add(emptyGoalCard());
    } else {
      for (var g in curGoals) {
        children.add(goalCard(g));
      }
    }
    if (archivedGoals.isNotEmpty) {
      children.add(archivedSection(archivedGoals));
    }
    return Column(children: children);
  }

  Widget emptyGoalCard() {
    return FlyContainer(
      transValue: themeProvider.transCard * 0.6,
      width: double.infinity,
      padding: EdgeInsets.all(spaceCardMarginBigTB),
      child: Row(
        children: [
          Expanded(
            child: FlyText.main35('暂无${GoalData.typeFullNames[curType]}，点右下角添加~',
                textAlign: TextAlign.center,
                color: themeProvider.colorNavText.withOpacity(0.4)),
          )
        ],
      ),
    );
  }

  //归档区(折叠)
  Widget archivedSection(List<GoalData> archivedGoals) {
    return FlyContainer(
      transValue: themeProvider.transCard * 0.5,
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(spaceCardPaddingRL / 2, spaceCardPaddingTB / 2,
          spaceCardPaddingRL / 2, spaceCardPaddingTB / 2),
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => showArchived = !showArchived),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FlyText.mainTip35('已归档目标（${archivedGoals.length}）'),
                Icon(showArchived
                    ? Icons.keyboard_arrow_up
                    : Icons.keyboard_arrow_down,
                  size: fontSizeMain40,
                  color: themeProvider.colorNavText.withOpacity(0.4),)
              ],
            ),
          ),
          showArchived
              ? Column(
                  children: [
                    SizedBox(height: spaceCardPaddingTB / 2,),
                    for (var g in archivedGoals)
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: spaceCardPaddingTB / 4),
                        child: Row(
                          children: [
                            Expanded(
                              child: FlyText.main35(g.title,
                                  maxLine: 1,
                                  textDecoration: g.done?TextDecoration.lineThrough:TextDecoration.none,
                                  color:
                                      themeProvider.colorNavText.withOpacity(0.35)),
                            ),
                            InkWell(
                              onTap: () {
                                g.archived = false;
                                GoalData.saveAll(Global.goalList);
                                setState(() {});
                                showToast('已取消归档');
                              },
                              child: FlyText.mini30('恢复',
                                  color: themeProvider.colorMain),
                            )
                          ],
                        ),
                      )
                  ],
                )
              : Container()
        ],
      ),
    );
  }

  //单个目标卡片(风格同考试倒计时卡片)
  Widget goalCard(GoalData goal) {
    Color colorLine;
    double percent = goal.elapsedPercent;
    int daysLeft = goal.deadline.difference(DateTime.now()).inDays;
    if (!goal.done && daysLeft <= 1) {
      colorLine = colorExamCard[0];
    } else if (!goal.done && daysLeft <= 3) {
      colorLine = colorExamCard[1];
    } else if (!goal.done && daysLeft <= 7) {
      colorLine = colorExamCard[2];
    } else {
      colorLine = colorExamCard[3];
    }
    if (goal.done) colorLine = Colors.grey;
    Color colorCardText;
    if (!themeProvider.simpleMode && !themeProvider.darkMode) {
      colorCardText = themeProvider.colorNavText;
      colorLine = themeProvider.colorMain;
    } else {
      colorCardText = colorLine;
    }
    return InkWell(
      onTap: () => edit(goal),
      onLongPress: () => delete(goal),
      child: Container(
        margin: EdgeInsets.fromLTRB(0, 0, 0, spaceCardMarginTB),
        padding: EdgeInsets.fromLTRB(spaceCardPaddingRL, spaceCardPaddingTB,
            spaceCardPaddingRL * 0.8, spaceCardPaddingTB),
        decoration: BoxDecoration(
            color:
                Theme.of(context).cardColor.withOpacity(themeProvider.transCard),
            borderRadius: BorderRadius.circular(borderRadiusValue),
            border: Border.all(color: Colors.white.withOpacity(0.08), width: 0.5),
            boxShadow: [boxShadowMain]),
        child: Column(
          children: [
            //分类标签行
            Row(
              children: [
                categoryTag(goal),
                Expanded(child: Container()),
                InkWell(
                  onTap: () => toggleDone(goal),
                  child: Icon(
                    goal.done ? Icons.check_circle : Icons.radio_button_unchecked,
                    size: fontSizeMain40 * 1.2,
                    color: goal.done
                        ? themeProvider.colorMain
                        : themeProvider.colorNavText.withOpacity(0.3),
                  ),
                )
              ],
            ),
            SizedBox(height: spaceCardPaddingTB / 2,),
            //标题+剩余时间
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: FlyText.main35(goal.title,
                      maxLine: 2,
                      fontWeight: FontWeight.w500,
                      textDecoration:
                          goal.done ? TextDecoration.lineThrough : TextDecoration.none,
                      color: themeProvider.colorNavText
                          .withOpacity(goal.done ? 0.35 : 0.9)),
                ),
                SizedBox(width: 10,),
                FlyText.mini30(goal.timeLeftText, color: goal.done?Colors.grey:colorCardText)
              ],
            ),
            SizedBox(height: spaceCardPaddingTB / 2,),
            //时间进度条
            LinearPercentIndicator(
              animation: true,
              lineHeight: 8,
              animationDuration: 600,
              percent: goal.done ? 1.0 : percent,
              barRadius: Radius.circular(8),
              progressColor: goal.done ? Colors.grey : colorLine,
              backgroundColor:
                  Theme.of(context).unselectedWidgetColor.withOpacity(0.15),
            ),
            SizedBox(height: spaceCardPaddingTB / 2,),
            //关联待办进度(目标驱动)
            linkedProgress(goal),
            SizedBox(height: spaceCardPaddingTB / 4,),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                FlyText.mini30(
                    '${goal.deadline.year}-${goal.deadline.month}-${goal.deadline.day} 截止',
                    color: themeProvider.colorNavText.withOpacity(0.4)),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    (goal.done || goal.overdue)
                        ? InkWell(
                            onTap: () {
                              goal.archived = true;
                              GoalData.saveAll(Global.goalList);
                              showToast('已归档，可在列表底部查看');
                              setState(() {});
                            },
                            child: FlyText.mini25('归档',
                                color:
                                    themeProvider.colorNavText.withOpacity(0.45)),
                          )
                        : Container(),
                    SizedBox(width: spaceCardPaddingTB,),
                    FlyText.mini25(
                        goal.done ? '已达成' : '时间进度 ${(percent * 100).round()}%',
                        color: themeProvider.colorNavText.withOpacity(0.4))
                  ],
                )
              ],
            )
          ],
        ),
      ),
    );
  }

  //关联待办进度：待办完成自动驱动目标进度
  Widget linkedProgress(GoalData goal) {
    int total = 0;
    int done = 0;
    for (var t in Global.todoList) {
      if (t.goalId != goal.id) continue;
      total++;
      if (t.done) done++;
    }
    if (total == 0) return Container();
    double p = done / total;
    return Padding(
      padding: EdgeInsets.fromLTRB(0, 0, 0, spaceCardPaddingTB / 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.link,
                  size: fontSizeTip33 * 1.1,
                  color: themeProvider.colorNavText.withOpacity(0.45)),
              SizedBox(width: fontSizeTip33 / 3,),
              FlyText.mini30('关联待办 $done/$total',
                  color: themeProvider.colorNavText.withOpacity(0.5)),
            ],
          ),
          SizedBox(height: fontSizeTip33 / 3,),
          LinearPercentIndicator(
            padding: EdgeInsets.all(0),
            lineHeight: 4,
            percent: p,
            barRadius: Radius.circular(10),
            progressColor: themeProvider.colorMain.withOpacity(0.7),
            backgroundColor:
                Theme.of(context).unselectedWidgetColor.withOpacity(0.15),
          ),
        ],
      ),
    );
  }

  //分类标签
  Widget categoryTag(GoalData goal) {
    Map<String, Color> colors = {
      '学习': colorExamCard[2],
      '生活': Colors.green,
      '工作': colorExamCard[1],
      '竞赛': Colors.purpleAccent,
      '考证': Colors.pinkAccent,
      '其他': Colors.grey
    };
    Color color = colors[goal.category] ?? Colors.grey;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: fontSizeTip33),
      decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(100)),
      child: FlyText.mini30(goal.category, color: color),
    );
  }

  @override
  bool get wantKeepAlive => true;
}
