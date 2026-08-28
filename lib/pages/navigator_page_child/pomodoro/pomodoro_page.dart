// Copyright (c) 2026 AndersOnLin4-Design. Licensed under the MIT License.
// See LICENSE-MIT in the repository root for details.

//番茄专注
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flying_kxz/flying_ui_kit/Text/text.dart';
import 'package:flying_kxz/flying_ui_kit/Theme/theme.dart';
import 'package:flying_kxz/flying_ui_kit/config.dart';
import 'package:flying_kxz/flying_ui_kit/container.dart';
import 'package:flying_kxz/flying_ui_kit/fly_chip.dart';
import 'package:flying_kxz/flying_ui_kit/hold_button.dart';
import 'package:flying_kxz/flying_ui_kit/my_bottom_sheet.dart';
import 'package:flying_kxz/flying_ui_kit/export_util.dart';
import 'package:flying_kxz/flying_ui_kit/toast.dart';
import 'package:flying_kxz/Model/global.dart';
import 'package:flying_kxz/Model/prefs.dart';
import 'package:flying_kxz/pages/navigator_page_child/pomodoro/pomodoro_data.dart';
import 'package:flying_kxz/pages/navigator_page_child/pomodoro/pomodoro_engine.dart';
import 'package:flying_kxz/pages/navigator_page_child/pomodoro/pomodoro_focus_page.dart';
import 'package:flying_kxz/pages/navigator_page_child/pomodoro/pomodoro_float.dart';
import 'package:flying_kxz/pages/navigator_page_child/pomodoro/pomodoro_overlay.dart';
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

  //会话缓存(预渲染优化：每秒不重复jsonDecode)
  String _lastSessionsRaw = '';
  List _cachedSessions = [];

  @override
  void initState() {
    super.initState();
    engine = PomodoroEngine.instance;
    engine.ensureInit();
  }

  List _loadSessionsCached() {
    String raw = Prefs.pomodoroSessions ?? '';
    if (raw != _lastSessionsRaw) {
      _lastSessionsRaw = raw;
      _cachedSessions = PomodoroData.sessions();
    }
    return _cachedSessions;
  }

  void chooseDuration(int minutes) {
    engine.chooseWork(minutes);
  }

  //开始/继续专注：新开一轮时选择 全屏常亮/悬浮球/普通
  void _startPomodoro() {
    bool newRound = engine.isIdle && !engine.allFinished;
    if (newRound) {
      int cur = Prefs.pomodoroMode ?? 2;
      showFlyModalBottomSheet(
        context: context,
        isScrollControlled: false,
        backgroundColor: Theme.of(context).cardColor.withOpacity(1),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(borderRadiusValue)),
        builder: (BuildContext sheetContext) {
          return Container(
            padding: EdgeInsets.all(spaceCardPaddingRL),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                    child: FlyText.title45('专注模式',
                        fontWeight: FontWeight.bold, color: themeProvider.colorNavText)),
                SizedBox(height: spaceCardPaddingTB,),
                for (int m = 1; m <= 3; m++)
                  InkWell(
                    onTap: () async {
                      Prefs.pomodoroMode = m == 3 ? 0 : m;
                      Navigator.pop(sheetContext);
                      //悬浮球模式：先确认悬浮窗权限
                      if (m == 2) {
                        bool ok = await PomodoroOverlay.canShow();
                        if (!ok) {
                          PomodoroOverlay.requestPermission();
                          showToast('请授予悬浮窗权限，专注开始后可在应用外显示倒计时');
                        }
                      }
                      _doStart();
                    },
                    borderRadius: BorderRadius.circular(borderRadiusValue),
                    child: Container(
                      width: double.infinity,
                      margin: EdgeInsets.only(bottom: spaceCardPaddingTB / 2),
                      padding: EdgeInsets.all(spaceCardPaddingTB),
                      decoration: BoxDecoration(
                          color: cur == (m == 3 ? 0 : m)
                              ? themeProvider.colorMain.withOpacity(0.12)
                              : Theme.of(context).disabledColor.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(borderRadiusValue)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FlyText.main40(['全屏常亮', '悬浮球', '普通模式'][m - 1],
                              fontWeight: FontWeight.w600,
                              color: themeProvider.colorNavText),
                          SizedBox(height: fontSizeTip33 / 3,),
                          FlyText.miniTip30(
                              ['全屏沉浸+屏幕常亮+待办课程考试一览', '缩小为悬浮球显示剩余时间，点开回全屏', '保持普通页面' ][m - 1]),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      );
    } else {
      _doStart();
    }
  }

  void _doStart() {
    engine.startOrPause();
    int mode = Prefs.pomodoroMode ?? 2;
    //只要开启番茄钟就必有悬浮窗(除全屏)，任何模式一致
    PomodoroOverlay.start();
    PomodoroFloat.show();
    if (mode == 1) {
      if (PomodoroFocusPage.isOpen) return;
      Navigator.of(context).push(
          CupertinoPageRoute(builder: (_) => PomodoroFocusPage()));
    }
  }

  String _totalText() {
    int m = PomodoroData.totalMinutes;
    return '${m ~/ 60}小时${m % 60}分';
  }

  //预烘焙缓存：静态卡片(统计/设置/标签/看板)只在数据变化时重建
  int _staticSig = -1;
  Widget _staticPane;

  Widget _buildStaticPane() {
    int sig = (_lastSessionsRaw.length * 31 +
        boardMode * 7 +
        (engine.currentTag ?? '').length +
        engine.workMinutes * 3 +
        engine.restMinutes +
        engine.rounds +
        _customTags().length);
    if (_staticSig != sig) {
      _staticSig = sig;
      _staticPane = Column(
        children: [
          statCard(),
          settingChips(),
          tagTaskCard(),
          statsBoard(),
        ],
      );
    }
    return _staticPane;
  }

  @override
  Widget build(BuildContext context) {
    themeProvider = Provider.of<ThemeProvider>(context);
    //引擎变化时刷新(计时器每秒notifyListeners)
    return FlySubPageScaffold(
      title: FlyText.title45('番茄专注',
          color: themeProvider.colorNavText, fontWeight: FontWeight.w600),
      body: SingleChildScrollView(
        physics: BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(spaceCardMarginRL, spaceCardMarginTB,
            spaceCardMarginRL, spaceCardMarginBigTB * 3),
        child: Column(
          children: [
            //静态部分：预烘焙缓存，不随每秒tick重建
            _buildStaticPane(),
            SizedBox(height: spaceCardMarginBigTB,),
            //动态部分：仅计时相关每秒重建
            AnimatedBuilder(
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
                return Wrap(
                  runSpacing: spaceCardMarginBigTB,
                  children: [
                    ringCard(percent, modeLabel, ringColor),
                    roundDots(),
                    controlBar(modeLabel),
                    Center(
                      child: FlyText.miniTip30('Tip：自动循环工作与休息，完成后累计统计'),
                    )
                  ],
                );
              },
            ),
          ],
        ),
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
          SizedBox(height: spaceCardPaddingTB,),
          //铃声设置
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: EdgeInsets.symmetric(vertical: spaceCardPaddingTB / 2),
                width: ScreenUtil().setWidth(deviceWidth / 9),
                child: FlyText.main35('铃声',
                    color: themeProvider.colorNavText.withOpacity(0.6)),
              ),
              Expanded(
                child: Wrap(
                  spacing: spaceCardMarginRL / 2,
                  runSpacing: spaceCardMarginRL / 2,
                  children: [
                    InkWell(
                      onTap: () => setState(() {
                        Prefs.pomodoroRingerPath = null;
                      }),
                      borderRadius: BorderRadius.circular(100),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: fontSizeTip33, vertical: fontSizeTip33 / 4),
                        decoration: BoxDecoration(
                            color: (Prefs.pomodoroRingerPath ?? '').isEmpty
                                ? themeProvider.colorMain.withOpacity(0.15)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(100)),
                        child: FlyText.mini25('默认提示音',
                            color: (Prefs.pomodoroRingerPath ?? '').isEmpty
                                ? themeProvider.colorMain
                                : themeProvider.colorNavText.withOpacity(0.4)),
                      ),
                    ),
                    if ((Prefs.pomodoroRingerPath ?? '').isNotEmpty)
                      InkWell(
                        onTap: () => setState(() {
                          Prefs.pomodoroRingerPath = null;
                        }),
                        borderRadius: BorderRadius.circular(100),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: fontSizeTip33, vertical: fontSizeTip33 / 4),
                          decoration: BoxDecoration(
                              color: themeProvider.colorMain.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(100)),
                          child: FlyText.mini25('自定义音源',
                              color: themeProvider.colorMain),
                        ),
                      ),
                    InkWell(
                      onTap: _pickRinger,
                      borderRadius: BorderRadius.circular(100),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: fontSizeTip33, vertical: fontSizeTip33 / 4),
                        decoration: BoxDecoration(
                            color: themeProvider.colorMain.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(100)),
                        child: FlyText.mini25('上传音源片段',
                            color: themeProvider.colorMain),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if ((Prefs.pomodoroRingerPath ?? '').isNotEmpty)
            Padding(
              padding: EdgeInsets.only(top: fontSizeTip33 / 3),
              child: FlyText.miniTip25('专注开始/结束将播放该音源'),
            ),
          SizedBox(height: spaceCardPaddingTB / 2,),
          //悬浮窗权限
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: EdgeInsets.symmetric(vertical: spaceCardPaddingTB / 2),
                width: ScreenUtil().setWidth(deviceWidth / 9),
                child: FlyText.main35('悬浮窗',
                    color: themeProvider.colorNavText.withOpacity(0.6)),
              ),
              Expanded(
                child: Wrap(
                  spacing: spaceCardMarginRL / 2,
                  runSpacing: spaceCardMarginRL / 2,
                  children: [
                    InkWell(
                      onTap: () async {
                        bool ok = await PomodoroOverlay.canShow();
                        showToast(ok ? '已授予悬浮窗权限' : '未授予悬浮窗权限');
                        if (!ok) {
                          PomodoroOverlay.requestPermission();
                        }
                      },
                      borderRadius: BorderRadius.circular(100),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: fontSizeTip33, vertical: fontSizeTip33 / 4),
                        decoration: BoxDecoration(
                            color: themeProvider.colorMain.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(100)),
                        child: FlyText.mini25('检查/授权悬浮窗',
                            color: themeProvider.colorMain),
                      ),
                    ),
                    FlyText.miniTip25('悬浮球模式可在应用外显示倒计时'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  //上传自定义铃声(mp3/wav/m4a等)
  void _pickRinger() async {
    try {
      FilePickerResult result = await FilePicker.platform.pickFiles(
          type: FileType.audio, allowMultiple: false);
      if (result == null || result.files.isEmpty) return;
      String src = result.files.single.path;
      if (src == null) return;
      var dir = await getApplicationDocumentsDirectory();
      var rDir = Directory('${dir.path}/ringtones');
      if (!rDir.existsSync()) rDir.createSync();
      String name = 'ringer_${DateTime.now().millisecondsSinceEpoch}.${src.split('.').last}';
      File dst = await File(src).copy('${rDir.path}/$name');
      Prefs.pomodoroRingerPath = dst.path;
      showToast('已设置自定义铃声');
      setState(() {});
    } catch (e) {
      showToast('选择失败：' + e.toString());
    }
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

  //自定义标签读取/新增/删除
  List<String> _customTags() {
    String s = Prefs.pomodoroTags;
    if (s == null || s.isEmpty) return [];
    try {
      return (jsonDecode(s) as List).cast<String>();
    } catch (e) {
      return [];
    }
  }

  void _saveTags(List<String> tags) {
    Prefs.pomodoroTags = jsonEncode(tags);
    setState(() {});
  }

  void _addTag() {
    TextEditingController c = TextEditingController();
    showFrostedDialog(
      context: context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FlyText.main40('新建标签', fontWeight: FontWeight.bold, color: themeProvider.colorNavText),
          SizedBox(height: fontSizeMini38,),
          Container(
            padding: EdgeInsets.symmetric(horizontal: spaceCardPaddingRL / 2),
            decoration: BoxDecoration(
                color: Theme.of(context).disabledColor.withOpacity(0.5),
                borderRadius: BorderRadius.circular(borderRadiusValue)),
            child: TextField(
              controller: c,
              autofocus: true,
              style: TextStyle(fontSize: fontSizeMain40, color: themeProvider.colorNavText),
              decoration: InputDecoration(
                  isDense: true, border: InputBorder.none,
                  hintText: '如：考研 / 写论文',
                  hintStyle: TextStyle(fontSize: fontSizeMain40, color: themeProvider.colorNavText.withOpacity(0.3))),
            ),
          ),
          SizedBox(height: fontSizeMini38,),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            FlatButton(onPressed: () => Navigator.pop(ctx), child: FlyText.mainTip40('取消')),
            FlatButton(
                onPressed: () {
                  String t = c.text.trim();
                  if (t.isEmpty) {
                    showToast('请输入标签名');
                    return;
                  }
                  var tags = _customTags();
                  if (tags.contains(t)) {
                    showToast('标签已存在');
                    return;
                  }
                  if (tags.length >= 20) {
                    showToast('最多20个自定义标签');
                    return;
                  }
                  tags.add(t);
                  _saveTags(tags);
                  engine.chooseTag(t);
                  Navigator.pop(ctx);
                },
                child: FlyText.main40('保存', color: themeProvider.colorMain)),
          ]),
        ],
      ),
    );
  }

  void _deleteTag(String tag) {
    var tags = _customTags();
    tags.remove(tag);
    if (engine.currentTag == tag) engine.chooseTag('');
    _saveTags(tags);
    showToast('已删除标签');
  }

  //标签 + 任务绑定
  Widget tagTaskCard() {
    List<String> presetTags = ['学习', '高数', '英语', '竞赛', '阅读', '其他'];
    List<String> customTags = _customTags();
    bool locked = engine.running || engine.inRest;
    return FrostCard(
      padding: EdgeInsets.all(spaceCardPaddingTB),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FlyText.main35('专注标签' + (locked ? '(计时中锁定)' : ''),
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
                      if (locked) {
                        showToast('计时中不能修改标签');
                        return;
                      }
                      engine.chooseTag(tag);
                      setState(() {});
                    }),
              for (String tag in customTags)
                GestureDetector(
                  onLongPress: () {
                    if (locked) return;
                    _deleteTag(tag);
                  },
                  child: FlyChip(
                      label: tag,
                      selected: engine.currentTag == tag,
                      onTap: () {
                        if (locked) {
                          showToast('计时中不能修改标签');
                          return;
                        }
                        engine.chooseTag(tag);
                        setState(() {});
                      }),
                ),
              InkWell(
                onTap: () {
                  if (locked) {
                    showToast('计时中不能修改标签');
                    return;
                  }
                  _addTag();
                },
                borderRadius: BorderRadius.circular(100),
                child: Container(
                  padding: EdgeInsets.symmetric(
                      horizontal: fontSizeTip33 / 2,
                      vertical: fontSizeTip33 / 4),
                  decoration: BoxDecoration(
                      color: themeProvider.colorMain.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(100)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.add, size: fontSizeTip33 * 1.1, color: themeProvider.colorMain),
                    SizedBox(width: fontSizeTip33 / 4,),
                    FlyText.mini25('新建', color: themeProvider.colorMain),
                  ]),
                ),
              ),
            ],
          ),
          if (customTags.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(top: fontSizeTip33 / 3),
              child: FlyText.miniTip25('长按自定义标签可删除'),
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
  //专注统计看板(日/周/月/年分桶 + 标签颜色层叠)
  Widget statsBoard() {
    var sessions = _loadSessionsCached();
    int mode = boardMode; //0日 1周 2月 3年
    int bucketCount = mode == 0 ? 14 : (mode == 1 ? 8 : (mode == 2 ? 12 : 6));
    List<String> labels = [];
    List<int> values = [];
    List<Map<String, int>> bucketTags = []; //每桶: tag->分钟
    DateTime now = DateTime.now();
    String two(int x) => x < 10 ? '0' + x.toString() : x.toString();
    //建桶(日视图标签与日期key一致用'-'，修复无条问题)
    if (mode == 0) {
      for (int i = bucketCount - 1; i >= 0; i--) {
        var d = now.subtract(Duration(days: i));
        labels.add(two(d.month) + '-' + two(d.day));
        values.add(0);
        bucketTags.add({});
      }
    } else if (mode == 1) {
      for (int i = bucketCount - 1; i >= 0; i--) {
        var d = now.subtract(Duration(days: i * 7));
        labels.add('${d.month}/${d.day}');
        values.add(0);
        bucketTags.add({});
      }
    } else if (mode == 2) {
      for (int i = bucketCount - 1; i >= 0; i--) {
        var d = DateTime(now.year, now.month - i, 1);
        labels.add('${d.month}月');
        values.add(0);
        bucketTags.add({});
      }
    } else {
      for (int i = bucketCount - 1; i >= 0; i--) {
        labels.add((now.year - i).toString());
        values.add(0);
        bucketTags.add({});
      }
    }
    //填桶 + 标签统计
    Map<String, List<int>> tagStat = {}; //tag -> [次数,分钟]
    int totalCnt = 0, totalMin = 0;
    for (var s in sessions) {
      var day = DateTime.tryParse((s['d'] ?? '').toString());
      if (day == null) continue;
      int m = (s['m'] ?? 0) as int;
      String tag = (s['tag'] ?? '').toString();
      if (tag.isNotEmpty) {
        var st = tagStat[tag];
        if (st == null) {
          st = [0, 0];
          tagStat[tag] = st;
        }
        st[0]++;
        st[1] += m;
      }
      totalCnt++;
      totalMin += m;
      int idx = -1;
      if (mode == 0) {
        String dk = (s['d'] ?? '').toString();
        idx = dk.length >= 10 ? labels.indexOf(dk.substring(5)) : -1;
      } else if (mode == 1) {
        int diff = now.difference(day).inDays;
        idx = bucketCount - 1 - diff ~/ 7;
      } else if (mode == 2) {
        idx = bucketCount - 1 - ((now.year - day.year) * 12 + (now.month - day.month));
      } else {
        idx = bucketCount - 1 - (now.year - day.year);
      }
      if (idx >= 0 && idx < bucketCount) {
        values[idx] += m;
        if (tag.isNotEmpty) {
          bucketTags[idx][tag] = (bucketTags[idx][tag] ?? 0) + m;
        }
      }
    }
    int maxVal = 0;
    for (var v in values) {
      if (v > maxVal) maxVal = v;
    }
    //Top标签(带颜色图例)
    var tagSorted = tagStat.entries.toList()
      ..sort((a, b) => b.value[1].compareTo(a.value[1]));
    double chartH = ScreenUtil().setHeight(deviceWidth * 0.28);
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
                  boardPill('日', boardMode == 0),
                  SizedBox(width: spaceCardPaddingTB / 3,),
                  boardPill('周', boardMode == 1),
                  SizedBox(width: spaceCardPaddingTB / 3,),
                  boardPill('月', boardMode == 2),
                  SizedBox(width: spaceCardPaddingTB / 3,),
                  boardPill('年', boardMode == 3),
                  SizedBox(width: spaceCardPaddingTB,),
                  InkWell(
                    onTap: () => ExportUtil.shareTextFile(
                        PomodoroData.exportCsv(),
                        'kxz_pomodoro.csv',
                        '矿小助改版·专注记录CSV(分年月日)'),
                    child: Icon(Icons.ios_share,
                        size: fontSizeMain40,
                        color: themeProvider.colorNavText.withOpacity(0.45)),
                  )
                ],
              )
            ],
          ),
          SizedBox(height: spaceCardPaddingTB / 2,),
          Row(
            children: [
              FlyText.main35('累计 $totalCnt 次 / $totalMin 分钟',
                  color: themeProvider.colorMain),
              Expanded(child: Container()),
              //标签颜色图例
              Flexible(
                child: Wrap(
                  spacing: fontSizeTip33 / 2,
                  children: [
                    for (var e in tagSorted.take(4))
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        Container(
                          width: fontSizeTip33 * 0.6,
                          height: fontSizeTip33 * 0.6,
                          decoration: BoxDecoration(
                              color: _tagColor(e.key), shape: BoxShape.circle),
                        ),
                        SizedBox(width: fontSizeTip33 / 4,),
                        FlyText.mini25('${e.key}',
                            maxLine: 1,
                            color: themeProvider.colorNavText.withOpacity(0.5)),
                      ]),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: spaceCardPaddingTB,),
          Container(
            height: chartH,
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
                          //层叠柱：按标签分色
                          Container(
                            height: maxVal == 0 || values[i] == 0
                                ? 2.0
                                : 2.0 + (values[i] / maxVal) * (chartH - fontSizeTipMini25 * 3.6),
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                                color: values[i] == 0
                                    ? Theme.of(context).disabledColor
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(4)),
                            child: values[i] == 0 || bucketTags[i].isEmpty
                                ? null
                                : Column(
                                    children: [
                                      for (var e in bucketTags[i].entries)
                                        Expanded(
                                            flex: e.value,
                                            child: Container(
                                                color: _tagColor(e.key))),
                                    ],
                                  ),
                          ),
                          SizedBox(height: fontSizeTip33 / 4,),
                          Text(labels[i],
                              overflow: TextOverflow.clip,
                              style: TextStyle(
                                  fontSize: fontSizeTipMini25 * 0.75,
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

  //标签调色板：新建标签按顺序自动取色
  List<Color> _tagPalette = [
    Colors.green, Colors.blue, Colors.orange, Colors.purple, Colors.teal,
    Colors.pink, Colors.indigo, Colors.cyan, Colors.brown, Colors.lime
  ];

  Color _tagColor(String tag) {
    List<String> all = [
      '学习', '高数', '英语', '竞赛', '阅读', '其他', ..._customTags()
    ];
    int i = all.indexOf(tag);
    if (i < 0) i = 0;
    return _tagPalette[i % _tagPalette.length];
  }
  int boardMode = 0; //0日 1周 2月 3年

  Widget boardPill(String text, bool selected) {
    return FlyChip(label: text, selected: selected, onTap: () {
      setState(() => boardMode =
          text == '日' ? 0 : (text == '周' ? 1 : (text == '月' ? 2 : 3)));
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
      mainAction = () => _startPomodoro();
    } else {
      mainText = engine.allFinished ? '再来一轮' : '继续';
      mainAction = () => _startPomodoro();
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
            ? HoldButton(
                label: '放弃',
                color: Colors.redAccent,
                holdHint: '长按1秒才能放弃',
                onConfirm: () => engine.abandon())
            : Container()
      ],
    );
  }
}
