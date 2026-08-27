// Modified by AndersOnLin4-Design (andersonlin1107@gmail.com | https://github.com/AndersOnLin4)
// 基于矿小助开源版(FlyingKxz, Apache-2.0)二次开发，非官方版本

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/screenutil.dart';
import 'package:flying_kxz/flying_ui_kit/Text/text.dart';
import 'package:flying_kxz/flying_ui_kit/Theme/theme.dart';
import 'package:flying_kxz/flying_ui_kit/config.dart';
import 'package:flying_kxz/flying_ui_kit/container.dart';
import 'package:flying_kxz/flying_ui_kit/toast.dart';
import 'package:flying_kxz/pages/navigator_page_child/pomodoro/pomodoro_data.dart';
import 'package:flying_kxz/pages/navigator_page_child/pomodoro/pomodoro_engine.dart';
import 'package:flying_kxz/pages/navigator_page_child/al_messenger/al_messenger_page.dart';
import 'package:flying_kxz/pages/navigator_page_child/pomodoro/pomodoro_page.dart';
import 'package:flying_kxz/pages/navigator_page_child/al_messenger/al_messenger_page.dart';
import 'package:flying_kxz/pages/navigator_page.dart';
import 'package:flying_kxz/pages/navigator_page_child/diy_page_child/exam/exam_page.dart';
import 'package:flying_kxz/pages/navigator_page_child/diy_page_child/score/score_page.dart';
import 'package:flying_kxz/pages/navigator_page_child/empty_room/empty_room_page.dart';
import 'package:flying_kxz/pages/navigator_page_child/timeline/timeline_page.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:provider/provider.dart';

class DiyPage extends StatefulWidget {
  @override
  _DiyPageState createState() => _DiyPageState();
}

class _DiyPageState extends State<DiyPage> with AutomaticKeepAliveClientMixin {
  ThemeProvider themeProvider;
  PomodoroEngine engine;

  @override
  void initState() {
    super.initState();
    sendInfo('发现', '初始化发现页');
    engine = PomodoroEngine.instance;
    engine.ensureInit();
    //发现页内嵌番茄卡与引擎状态同步
    engine.addListener(_onEngineChanged);
  }

  void _onEngineChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    engine.removeListener(_onEngineChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    themeProvider = Provider.of<ThemeProvider>(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        systemOverlayStyle: themeProvider.simpleMode ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
        leading: Container(),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        title: FlyText.title45('发现',color:themeProvider.colorNavText,fontWeight: FontWeight.w600,),
      ),
      body: Column(
        children: [
          SizedBox(height: ScreenUtil().setHeight(ScreenUtil.statusBarHeight)/2,),
          Expanded(
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    physics: BouncingScrollPhysics(),
                    child: Wrap(
                      runSpacing: spaceCardMarginBigTB,
                      children: [
                        //番茄钟大卡片(可直接操作)
                        Padding(
                          padding: EdgeInsets.fromLTRB(spaceCardMarginRL, 0, spaceCardMarginRL, 0),
                          child: pomodoroCard(),
                        ),
                        Padding(
                          padding: EdgeInsets.fromLTRB(spaceCardMarginRL, 0, spaceCardMarginRL, 0),
                          child: AlMessengerCard(),
                        ),
                        //功能按钮区
                        Padding(
                          padding: EdgeInsets.fromLTRB(spaceCardMarginRL, 0, 0, 0),
                          child: Column(
                            children: [
                              Wrap(
                                children: [
                                  funcButton(imageResource: 'images/chengji.png',title: '成绩',color:colorFuncButton[5],subTitle: '自动计算、自由筛选',onTap: ()=>toScorePage(context)),
                                  funcButton(imageResource: 'images/xiaocheng.png',title: '考试',color:colorFuncButton[1],subTitle: '倒计时、云端导入',onTap: ()=>toExamListPage(context)),
                                  funcButton(imageResource: 'images/kongjiaoshi.png',title: '空教室',color:colorFuncButton[0],subTitle: '按节次找自习去处',onTap: ()=>toEmptyRoomPage(context)),
                                  funcButton(imageResource: 'images/help.png',title: '学习足迹',color:colorFuncButton[2],subTitle: '学期日记 · 本地长图',onTap: ()=>toTimelinePage(context)),
                                ],
                              )
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              ],
            ),
          )
        ],
      ),
    );
  }

  ///番茄钟内嵌大卡片：不进入详情页即可开始/暂停
  Widget pomodoroCard() {
    var e = engine;
    double percent = e.percent();
    String status;
    Color statusColor;
    if (e.allFinished) {
      status = '已完成' + e.rounds.toString() + '轮！';
      statusColor = Colors.green;
    } else if (e.inRest) {
      status = e.running ? '休息中' : '休息暂停';
      statusColor = colorExamCard[3];
    } else if (e.running) {
      status = '第' + (e.doneRounds + 1).toString() + '/' + e.rounds.toString() + '轮·专注中';
      statusColor = themeProvider.colorMain;
    } else if (!e.isIdle) {
      status = '已暂停';
      statusColor = colorExamCard[1];
    } else {
      status = '准备就绪';
      statusColor = themeProvider.colorNavText.withOpacity(0.4);
    }
    String mainText;
    if (e.inRest && e.running) {
      mainText = '跳过休息';
    } else if (e.running) {
      mainText = '暂停';
    } else if (e.isIdle && !e.allFinished) {
      mainText = '开始专注';
    } else {
      mainText = e.allFinished ? '再来一轮' : '继续';
    }
    return InkWell(
      onTap: () => toPomodoroPage(context),
      borderRadius: BorderRadius.circular(borderRadiusValue),
      child: FlyContainer(
        transValue: themeProvider.transCard,
        padding: EdgeInsets.all(spaceCardPaddingRL),
        child: Column(
          children: [
            Row(
              children: [
                FlyText.main35('番茄专注',
                    fontWeight: FontWeight.bold,
                    color: themeProvider.colorNavText.withOpacity(0.7)),
                Expanded(child: Container()),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: fontSizeTip33),
                  decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(100)),
                  child: FlyText.mini30(status, color: statusColor),
                )
              ],
            ),
            SizedBox(height: spaceCardPaddingTB,),
            Row(
              children: [
                CircularPercentIndicator(
                  radius: ScreenUtil().setWidth(deviceWidth / 5),
                  lineWidth: fontSizeMini38 / 3 + 2,
                  animation: false,
                  percent: percent,
                  center: Text(e.formatRemain(),
                      style: TextStyle(
                          fontSize: ScreenUtil().setSp(48),
                          fontWeight: FontWeight.bold,
                          color: themeProvider.colorNavText)),
                  circularStrokeCap: CircularStrokeCap.round,
                  progressColor: e.inRest ? colorExamCard[3] : themeProvider.colorMain,
                  backgroundColor: Theme.of(context).disabledColor,
                ),
                SizedBox(width: spaceCardPaddingRL,),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      statLine('今日', '${PomodoroData.todayMinutes()}分 · ${PomodoroData.todayCount()}个'),
                      SizedBox(height: fontSizeTip33 / 3,),
                      statLine('累计', _totalText() + ' · ${PomodoroData.totalCount}个'),
                      SizedBox(height: fontSizeTip33 / 2,),
                      FlyText.miniTip25('点卡片可调时长与轮次')
                    ],
                  ),
                )
              ],
            ),
            SizedBox(height: spaceCardPaddingTB,),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => e.startOrPause(),
                    borderRadius: BorderRadius.circular(100),
                    child: Container(
                      alignment: Alignment.center,
                      padding: EdgeInsets.symmetric(vertical: spaceCardPaddingTB / 1.5),
                      decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(100),
                          color: themeProvider.colorMain.withOpacity(0.9)),
                      child: FlyText.main35(mainText,
                          color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                (e.running || e.inRest)
                    ? SizedBox(width: spaceCardPaddingTB,)
                    : Container(),
                (e.running || e.inRest)
                    ? InkWell(
                        onTap: () => e.abandon(),
                        borderRadius: BorderRadius.circular(100),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                              vertical: spaceCardPaddingTB / 1.5,
                              horizontal: spaceCardPaddingRL),
                          decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(100),
                              color: Theme.of(context).disabledColor.withOpacity(0.6)),
                          child: FlyText.main35('放弃',
                              color: themeProvider.colorNavText.withOpacity(0.6)),
                        ),
                      )
                    : Container()
              ],
            )
          ],
        ),
      ),
    );
  }

  String _totalText() {
    int m = PomodoroData.totalMinutes;
    return '${m ~/ 60}时${m % 60}分';
  }

  Widget statLine(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        FlyText.mini30(label + '  ', color: themeProvider.colorNavText.withOpacity(0.45)),
        FlyText.main35(value, color: themeProvider.colorNavText.withOpacity(0.85)),
      ],
    );
  }

  Widget funcButton({@required String imageResource,@required String title,@required subTitle,GestureTapCallback onTap,Color color = Colors.grey}){
    return Container(
      width: ScreenUtil().setWidth(deviceWidth/2)-spaceCardMarginRL/2,
      padding: EdgeInsets.fromLTRB(0,0, spaceCardPaddingTB, spaceCardPaddingTB),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(borderRadiusValue),
        child: FlyContainer(
          padding: EdgeInsets.fromLTRB(spaceCardMarginRL, spaceCardPaddingTB*1.2,0, spaceCardPaddingTB*1.2),
          child: Row(
            children: [
              Container(
                width: fontSizeMini38*3,
                height: fontSizeMini38*3,
                padding: EdgeInsets.all(fontSizeMini38*0.6),
                decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(borderRadiusValue*0.8),
                    boxShadow: [
                      BoxShadow(
                          color: color.withOpacity(0.3),
                          blurRadius: 8,
                          offset: Offset(0,2)
                      )
                    ]
                ),
                child: Image.asset(
                  imageResource,
                  fit: BoxFit.fill,
                ),
              ),
              SizedBox(width: ScreenUtil().setWidth(deviceWidth/40),),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FlyText.main40(title,fontWeight: FontWeight.bold,color: themeProvider.colorNavText,),
                    SizedBox(height: fontSizeTip33/5,),
                    FlyText.mini30(subTitle,color: themeProvider.colorNavText.withOpacity(0.45),)
                  ],
                ),
              )
            ],
          ),
        ),
      ),
    );
  }


  @override
  bool get wantKeepAlive => true;
}
