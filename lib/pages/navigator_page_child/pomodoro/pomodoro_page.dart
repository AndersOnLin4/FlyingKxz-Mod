// Copyright (c) 2026 AndersOnLin4-Design. Licensed under the MIT License.
// See LICENSE-MIT in the repository root for details.

//番茄专注
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flying_kxz/flying_ui_kit/Text/text.dart';
import 'package:flying_kxz/flying_ui_kit/Theme/theme.dart';
import 'package:flying_kxz/flying_ui_kit/config.dart';
import 'package:flying_kxz/flying_ui_kit/container.dart';
import 'package:flying_kxz/flying_ui_kit/fly_chip.dart';
import 'package:flying_kxz/flying_ui_kit/my_bottom_sheet.dart';
import 'package:flying_kxz/flying_ui_kit/export_util.dart';
import 'package:flying_kxz/flying_ui_kit/toast.dart';
import 'package:flying_kxz/Model/global.dart';
import 'package:flying_kxz/pages/navigator_page_child/pomodoro/pomodoro_data.dart';
import 'package:flying_kxz/pages/navigator_page_child/pomodoro/pomodoro_engine.dart';
import 'package:flying_kxz/pages/navigator_page_child/todo/todo_data.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:provider/provider.dart';

//跳转到番茄页
void toPomodoroPage(BuildContext context) {
  Navigator.of(context)
      .push(CupertinoPageRoute(builder: (context) => PomodoroPage()));
}

class PomodoroPage extends StatefulWidget {
  @override
  _PomodoroPageState createState() => _PomodoroPageState();
}

class _PomodoroPageState extends State<PomodoroPage> {
  ThemeProvider themeProvider;
  PomodoroEngine engine;

  @override
  void initState() {
    super.initState();
    engine = PomodoroEngine.instance;
    engine.ensureInit();
  }

  void chooseDuration(int minutes) {
    engine.chooseWork(minutes);
  }

  String _totalText() {
    int m = PomodoroData.totalMinutes;
    return '${m ~/ 60}小时${m % 60}分';
  }

  @override
  Widget build(BuildContext context) {
    themeProvider = Provider.of<ThemeProvider>(context);
    //引擎变化时刷新(计时器每秒notifyListeners)
    return FlySubPageScaffold(
      title: FlyText.title45('番茄专注',
          color: themeProvider.colorNavText, fontWeight: FontWeight.w600),
      body: AnimatedBuilder(
        animation: engine,
        builder: (context, _) {
          double percent = engine.percent();
          String modeLabel = engine.inRest
              ? (engine.running ? '休息中' : '休息(已暂停)')
              : (engine.running
                  ? '专注中·第${engine.doneRounds + 1}/${engine.rounds}轮'
                  : (engine.allFinished
                      ? '已完成全部轮次！'
                      : (engine.isIdle ? '准备开始' : '已暂停')));
          Color ringColor = engine.inRest ? colorExamCard[3] : themeProvider.colorMain;
          return SingleChildScrollView(
            physics: BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(spaceCardMarginRL, spaceCardMarginTB,
                spaceCardMarginRL, spaceCardMarginBigTB * 3),
            child: Wrap(
              runSpacing: spaceCardMarginBigTB,
              children: [
                statCard(),
                ringCard(percent, modeLabel, ringColor),
                roundDots(),
                settingChips(),
                tagTaskCard(),
                statsBoard(),
                controlBar(modeLabel),
                Center(
                  child: FlyText.miniTip30('Tip：自动循环工作与休息，完成后累计统计'),
                )
              ],
            ),
          );
        },
      ),
    );
  }

Widget statCard() {
    return FrostCard(
      padding: EdgeInsets.all(spaceCardPaddingRL),
      child: Wrap(
        alignment: WrapAlignment.spaceAround,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          statColumn('今日专注', '${PomodoroData.todayMinutes()}分'),
          statColumn('今日番茄', '${PomodoroData.todayCount()}个'),
          statColumn('累计时长', _totalText()),
          statColumn('累计番茄', '${PomodoroData.totalCount}个'),
        ],
      ),
    );
  }

  Widget statColumn(String label, String value) {
    return Column(
      children: [
        FlyText.title45(value,
            color: themeProvider.colorNavText, fontWeight: FontWeight.bold),
        SizedBox(height: fontSizeTip33 / 3,),
        FlyText.mini30(label, color: themeProvider.colorNavText.withOpacity(0.5)),
      ],
    );
  }

  Widget ringCard(double percent, String modeLabel, Color ringColor) {
    return FrostCard(
      padding: EdgeInsets.fromLTRB(spaceCardPaddingRL, spaceCardPaddingTB * 2,
          spaceCardPaddingRL, spaceCardPaddingTB * 2),
      child: Column(
        children: [
          CircularPercentIndicator(
            radius: ScreenUtil().setWidth(deviceWidth / 2.8),
            lineWidth: fontSizeMini38 / 2 + 4,
            animation: false,
            percent: percent,
            center: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(engine.formatRemain(),
                    style: TextStyle(
                        fontSize: ScreenUtil().setSp(80),
                        fontWeight: FontWeight.bold,
                        color: themeProvider.colorNavText)),
                SizedBox(height: fontSizeTip33 / 2,),
                FlyText.main35(modeLabel,
                    color: themeProvider.colorNavText.withOpacity(0.5)),
              ],
            ),
            circularStrokeCap: CircularStrokeCap.round,
            progressColor: ringColor,
            backgroundColor: Theme.of(context).disabledColor,
          ),
        ],
      ),
    );
  }

  //轮次进度点
  Widget roundDots() {
    int rounds = engine.rounds;
    if (rounds > 12) rounds = 12;
    List<Widget> dots = [];
    for (int i = 0; i < rounds; i++) {
      bool done = i < engine.doneRounds;
      bool current = i == engine.doneRounds && (engine.running || engine.inRest);
      dots.add(Container(
        width: fontSizeTip33 * 0.8,
        height: fontSizeTip33 * 0.8,
        margin: EdgeInsets.symmetric(horizontal: fontSizeTip33 / 4),
        decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done
                ? themeProvider.colorMain
                : (current ? themeProvider.colorMain.withOpacity(0.4) : Colors.transparent),
            border: Border.all(
                color: themeProvider.colorMain.withOpacity(done||current?0:0.35),
                width: 2)),
      ));
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: dots,
    );
  }

  Widget settingChips() {
    bool locked = engine.running || engine.inRest;
    return FrostCard(
      padding: EdgeInsets.all(spaceCardPaddingTB),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          chipRow('专注', [15, 20, 25, 30, 40, 50, 60], engine.workMinutes,
              locked, (v) => engine.chooseWork(v)),
          SizedBox(height: spaceCardPaddingTB,),
          chipRow('休息', [3, 5, 10, 15, 20], engine.restMinutes,
              locked, (v) => engine.chooseRest(v)),
          SizedBox(height: spaceCardPaddingTB,),
          chipRow('轮次', [1, 2, 3, 4, 6, 8], engine.rounds,
              locked, (v) => engine.chooseRounds(v)),
        ],
      ),
    );
  }

  Widget chipRow(String label, List<int> options, int selected, bool locked,
      ValueChanged<int> onTap) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: EdgeInsets.symmetric(vertical: spaceCardPaddingTB / 2),
          width: ScreenUtil().setWidth(deviceWidth / 9),
          child: FlyText.main35(label,
              color: themeProvider.colorNavText.withOpacity(0.6)),
        ),
        Expanded(
          child: Wrap(
            spacing: spaceCardMarginRL / 2,
            runSpacing: spaceCardMarginRL / 2,
            children: [
              for (int opt in options)
                InkWell(
                  borderRadius: BorderRadius.circular(100),
                  onTap: () {
                    if (locked) {
                      showToast('计时中不能修改，请先放弃');
                      return;
                    }
                    onTap(opt);
                    setState(() {});
                  },
                  child: Container(
                    padding: EdgeInsets.fromLTRB(spaceCardPaddingRL * 0.6,
                        spaceCardPaddingTB / 3, spaceCardPaddingRL * 0.6, spaceCardPaddingTB / 3),
                    decoration: BoxDecoration(
                        color: selected == opt
                            ? themeProvider.colorMain
                            : Colors.black.withOpacity(locked ? 0.3 : 0.5),
                        borderRadius: BorderRadius.circular(100),
                        border: Border.all(
                            color: selected == opt
                                ? themeProvider.colorMain
                                : Colors.white.withOpacity(locked ? 0.08 : 0.15),
                            width: 1)),
                    child: FlyText.main35('$opt',
                        color: selected == opt
                            ? Colors.white
                            : Colors.white.withOpacity(locked ? 0.4 : 0.75)),
                  ),
                )
            ],
          ),
        )
      ],
    );
  }

  //标签 + 任务绑定
  Widget tagTaskCard() {
    List<String> presetTags = ['学习', '高数', '英语', '竞赛', '阅读', '其他'];
    return FrostCard(
      padding: EdgeInsets.all(spaceCardPaddingTB),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FlyText.main35('专注标签',
              color: themeProvider.colorNavText.withOpacity(0.6)),
          SizedBox(height: spaceCardPaddingTB / 2,),
          Wrap(
            spacing: spaceCardMarginRL / 2,
            runSpacing: spaceCardMarginRL / 2,
            children: [
              for (String tag in presetTags)
                FlyChip(
                    label: tag,
                    selected: engine.currentTag == tag,
                    onTap: () {
                      engine.chooseTag(tag);
                      setState(() {});
                    })
            ],
          ),
          Divider(height: spaceCardPaddingTB,),
          Row(
            children: [
              FlyText.main35('绑定任务  ',
                  color: themeProvider.colorNavText.withOpacity(0.6)),
              Expanded(
                child: InkWell(
                  onTap: () => showTaskPicker(),
                  borderRadius: BorderRadius.circular(borderRadiusValue),
                  child: Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: spaceCardPaddingRL * 0.5, vertical: spaceCardPaddingTB / 3),
                    decoration: BoxDecoration(
                        color: themeProvider.darkMode || !themeProvider.simpleMode
                            ? Colors.black.withOpacity(0.5)
                            : Colors.black.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(borderRadiusValue)),
                    child: Row(
                      children: [
                        Expanded(
                          child: FlyText.mini30(
                              engine.currentTask == ''
                                  ? '选择一个待办，本次专注为它打卡'
                                  : engine.currentTask,
                              maxLine: 1,
                              color: engine.currentTask == ''
                                  ? themeProvider.colorNavText.withOpacity(0.35)
                                  : themeProvider.colorNavText),
                        ),
                        engine.currentTask == ''
                            ? Icon(Icons.keyboard_arrow_right,
                                size: fontSizeMain40,
                                color: themeProvider.colorNavText.withOpacity(0.3))
                            : GestureDetector(
                                onTap: () => engine.clearTask(),
                                child: Padding(
                                  padding: EdgeInsets.all(fontSizeTip33/4),
                                  child: Icon(Icons.close,
                                      size: fontSizeMain40*0.8,
                                      color: themeProvider.colorNavText.withOpacity(0.4)),
                                ),
                              )
                      ],
                    ),
                  ),
                ),
              )
            ],
          )
        ],
      ),
    );
  }

  //任务选择器：从未完成待办中挑一个绑定
  void showTaskPicker() {
    List<TodoData> undone = [];
    for (var t in Global.todoList) {
      if (!t.done) undone.add(t);
    }
    showFlyModalBottomSheet(
      context: context,
      isScrollControlled: false,
      backgroundColor: Theme.of(context).cardColor.withOpacity(1),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadiusValue)),
      builder: (BuildContext sheetContext) {
        return Container(
          constraints:
              BoxConstraints(maxHeight: ScreenUtil().setHeight(deviceHeight * 0.55)),
          padding: EdgeInsets.all(spaceCardPaddingRL),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(child: FlyText.title45('选择待办', fontWeight: FontWeight.bold,color: themeProvider.colorNavText)),
              SizedBox(height: spaceCardPaddingTB / 2,),
              undone.isEmpty
                  ? Padding(
                      padding: EdgeInsets.all(spaceCardMarginBigTB),
                      child: FlyText.mainTip35('没有未完成的待办'),
                    )
                  : Flexible(
                      child: SingleChildScrollView(
                        physics: BouncingScrollPhysics(),
                        child: Column(
                          children: [
                            for (var t in undone)
                              ListTile(
                                dense: true,
                                title: FlyText.main35(t.title, maxLine: 1,color: themeProvider.colorNavText),
                                onTap: () {
                                  engine.chooseTask(t.title);
                                  Navigator.pop(sheetContext);
                                },
                              )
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

  //专注统计看板(近14天/近8周柱状图)
  Widget statsBoard() {
    var sessions = PomodoroData.sessions();
    bool byDay = boardByDay;
    int bucketCount = byDay ? 14 : 8;
    List<String> labels = [];
    List<int> values = [];
    DateTime now = DateTime.now();
    if (byDay) {
      String two(int x) => x < 10 ? '0' + x.toString() : x.toString();
      for (int i = bucketCount - 1; i >= 0; i--) {
        var d = now.subtract(Duration(days: i));
        labels.add(two(d.month) + '/' + two(d.day));
        values.add(0);
      }
      for (var s in sessions) {
        int idx = labels.indexOf((s['d'] ?? '').toString());
        if (idx >= 0) values[idx] += (s['m'] ?? 0) as int;
      }
    } else {
      for (int i = bucketCount - 1; i >= 0; i--) {
        var d = now.subtract(Duration(days: i * 7));
        labels.add('${d.month}/${d.day}');
        values.add(0);
      }
      for (var s in sessions) {
        var day = DateTime.tryParse((s['d'] ?? '').toString());
        if (day == null) continue;
        int diff = now.difference(day).inDays;
        int idx = (bucketCount - 1 - diff ~/ 7);
        if (idx >= 0 && idx < bucketCount) values[idx] += (s['m'] ?? 0) as int;
      }
    }
    int maxVal = 0;
    for (var v in values) {
      if (v > maxVal) maxVal = v;
    }
    return FrostCard(
      padding: EdgeInsets.all(spaceCardPaddingTB),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              FlyText.main35('专注看板',
                  color: themeProvider.colorNavText.withOpacity(0.6)),
              Row(
                children: [
                  boardPill('天', byDay),
                  SizedBox(width: spaceCardPaddingTB / 2,),
                  boardPill('周', !byDay),
                  SizedBox(width: spaceCardPaddingTB,),
                  InkWell(
                    onTap: () => ExportUtil.shareTextFile(
                        ExportUtil.pomodoroCsv(sessions),
                        'kxz_pomodoro.csv',
                        '矿小助改版·专注记录CSV'),
                    child: Icon(Icons.ios_share,
                        size: fontSizeMain40,
                        color: themeProvider.colorNavText.withOpacity(0.45)),
                  )
                ],
              )
            ],
          ),
          SizedBox(height: spaceCardPaddingTB,),
          Container(
            height: ScreenUtil().setHeight(deviceWidth * 0.28),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (int i = 0; i < bucketCount; i++)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: fontSizeTip33 / 5),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Container(
                            height: maxVal == 0
                                ? 2.0
                                : 2.0 +
                                    (values[i] / maxVal) *
                                        (ScreenUtil().setHeight(deviceWidth * 0.28) - fontSizeTipMini25 * 3),
                            decoration: BoxDecoration(
                                color: values[i] > 0
                                    ? themeProvider.colorMain.withOpacity(0.75)
                                    : Theme.of(context).disabledColor,
                                borderRadius: BorderRadius.circular(4)),
                          ),
                          SizedBox(height: fontSizeTip33 / 4,),
                          Text(labels[i],
                              overflow: TextOverflow.clip,
                              style: TextStyle(
                                  fontSize: fontSizeTipMini25 * 0.85,
                                  color: themeProvider.colorNavText.withOpacity(0.4))),
                        ],
                      ),
                    ),
                  )
              ],
            ),
          ),
        ],
      ),
    );
  }

  bool boardByDay = true;

  Widget boardPill(String text, bool selected) {
    return FlyChip(label: text, selected: selected, onTap: () {
      setState(() => boardByDay = text == '天');
    });
  }

  Widget controlBar(String modeLabel) {
    String mainText;
    VoidCallback mainAction;
    if (engine.inRest && engine.running) {
      mainText = '跳过休息';
      mainAction = () => engine.skipPhase();
    } else if (engine.running) {
      mainText = '暂停';
      mainAction = () => engine.startOrPause();
    } else if (engine.isIdle && !engine.allFinished) {
      mainText = '开始专注';
      mainAction = () => engine.startOrPause();
    } else {
      mainText = engine.allFinished ? '再来一轮' : '继续';
      mainAction = () => engine.startOrPause();
    }
    bool showAbandon = engine.running || engine.inRest || !engine.isIdle;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        InkWell(
          onTap: mainAction,
          child: Container(
            width: ScreenUtil().setWidth(deviceWidth / 3),
            padding: EdgeInsets.symmetric(vertical: spaceCardPaddingTB),
            alignment: Alignment.center,
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(100),
                color: themeProvider.colorMain,
                boxShadow: [boxShadowMain]),
            child: FlyText.title45(mainText,
                color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
        SizedBox(width: spaceCardMarginBigTB,),
        showAbandon
            ? InkWell(
                onTap: () => engine.abandon(),
                child: Container(
                  padding: EdgeInsets.symmetric(
                      vertical: spaceCardPaddingTB,
                      horizontal: spaceCardPaddingRL * 1.5),
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(100),
                      color: Theme.of(context).disabledColor.withOpacity(0.6)),
                  child: FlyText.title45('放弃',
                      color: themeProvider.colorNavText.withOpacity(0.6)),
                ),
              )
            : Container()
      ],
    );
  }
}
