// Modified by AndersOnLin4-Design (andersonlin1107@gmail.com | https://github.com/AndersOnLin4)
// 基于矿小助开源版(FlyingKxz, Apache-2.0)二次开发，非官方版本
import 'dart:io';

import 'package:bot_toast/bot_toast.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/screenutil.dart';
import 'package:flying_kxz/Model/prefs.dart';
import 'package:flying_kxz/pages/login_page.dart';
import 'package:flying_kxz/pages/navigator_page.dart';
import 'package:flying_kxz/pages/navigator_page_child/goal/goal_data.dart';
import 'package:flying_kxz/pages/navigator_page_child/myself_page_child/balance/utils/provider.dart';
import 'package:flying_kxz/pages/navigator_page_child/myself_page_child/power/utils/provider.dart';
import 'package:flying_kxz/pages/navigator_page_child/todo/todo_data.dart';
import 'package:flying_kxz/pages/navigator_page_child/todo/todo_notify.dart';
import 'package:flying_kxz/flying_ui_kit/float_ball.dart';
import 'package:flying_kxz/pages/navigator_page_child/achievement/achievement_service.dart';
import 'package:flying_kxz/services/exam_widget_service.dart';
import 'package:flying_kxz/services/new_user_seed.dart';
import 'package:flying_kxz/services/usage_tracker.dart';
import 'package:flying_kxz/pages/navigator_page_child/pomodoro/pomodoro_engine.dart';
import 'package:flying_kxz/pages/navigator_page_child/pomodoro/pomodoro_float.dart';
import 'package:flying_kxz/pages/navigator_page_child/pomodoro/pomodoro_notify.dart';
import 'package:flying_kxz/pages/navigator_page_child/pomodoro/pomodoro_overlay.dart';
import 'package:flying_kxz/pages/null_page.dart';
import 'package:package_info/package_info.dart';
import 'package:provider/provider.dart';
import 'package:universal_platform/universal_platform.dart';

import 'Model/global.dart';
import 'chinese.dart';
import 'cumt_spider/cumt.dart';
import 'flying_ui_kit/Text/text.dart';
import 'flying_ui_kit/Theme/theme.dart';
import 'flying_ui_kit/config.dart';
import 'flying_ui_kit/toast.dart';
import 'pages/navigator_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  _ifAndroidSetStatusBarTransparent();
Future.wait([Prefs.init()]).whenComplete(() {
    //新用户功能前探(幂等：仅空数据时预置示例)
    seedForNewUser();
    //加载待办与目标数据
    if (Prefs.todoData != null) {
      Global.todoList = TodoData.todoJsonDecode(Prefs.todoData);
      //错过的周期任务按开关策略处理(防开机堆积过期)
      TodoData.catchUpMissed();
      //摆烂日次日解除并整体顺延
      TodoData.processSlackExpiry();
      //启动时检查本地成就彩蛋
      try { AchievementService.checkAll(); } catch (e) {}
      //同步考试桌面小组件
      try { ExamWidgetService.update(); } catch (e) {}
    }
    if (Prefs.goalData != null) {
      Global.goalList = GoalData.goalJsonDecode(Prefs.goalData);
    }
    ThemeProvider.init(); // 初始化主题
    //延迟非关键初始化，优化首帧加载速度
    Future.delayed(Duration(milliseconds: 500), () {
      Cumt.getInstance().init(); //初始化爬虫模块
      TodoNotify.init(); //初始化待办提醒并调度通知
      PomodoroNotify.init(); //番茄结束铃声通知
      PomodoroOverlay.init(); //番茄应用外悬浮(引擎tick驱动)
      try { ExamWidgetService.update(); } catch (e) {}
      try { AchievementService.checkAll(); } catch (e) {}
    });
    runApp(MyApp()); //启动App
  });
}

void _ifAndroidSetStatusBarTransparent(){
  if (UniversalPlatform.isAndroid) {
    SystemUiOverlayStyle systemUiOverlayStyle =
    SystemUiOverlayStyle(statusBarColor: Colors.transparent);
    SystemChrome.setSystemUIOverlayStyle(systemUiOverlayStyle);
  }
}


class MyApp extends StatefulWidget {
  @override
  _MyAppState createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  ThemeProvider themeProvider;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

//系统深浅色切换时，跟随系统模式即时生效
  @override
  void didChangePlatformBrightness() {
    if (themeProvider == null) return;
    themeProvider.applySystemBrightness(
        WidgetsBinding.instance.window.platformBrightness);
  }

  //矿信助使用时长统计 + 番茄墙钟校正
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      UsageTracker.onResume();
      //番茄钟按墙钟校正(修复Timer被系统挂起的倒计时漂移)
      try {
        PomodoroEngine.instance.syncWithWallClock();
      } catch (e) {}
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      UsageTracker.onPause();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: ThemeProvider()),
        ChangeNotifierProvider.value(value: PowerProvider()),
        ChangeNotifierProvider.value(value: BalanceProvider()),
      ],
      builder: (context, _) {
        themeProvider = Provider.of<ThemeProvider>(context);
        return MaterialApp(
          navigatorKey: FlyNavigatorPageState.navigatorKey,
          themeMode: themeProvider.themeMode,
          theme: FlyThemes.lightTheme,
          darkTheme: FlyThemes.darkTheme,
          builder: (context, child) {
            var bt = BotToastInit()(context, child);
            //全局悬浮快捷球(可选开启)
            return Stack(
              children: [
                bt ?? SizedBox(),
                FloatBallOverlay(),
                PomodoroFloatOverlay(),
              ],
            );
          },
          navigatorObservers: [BotToastNavigatorObserver()],
          //添加国际化
          localizationsDelegates: [
            ChineseCupertinoLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            DefaultCupertinoLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          supportedLocales: [
            const Locale('zh', 'CH'),
            const Locale('en', 'US'), // English
            const Locale('zh', 'Hans'), // China
            const Locale('zh', ''), // China
          ],
          locale: Locale("zh"),
          debugShowCheckedModeBanner: false,
          home: StartPage(),
        );
      },
    );
  }
}

//启动页
class StartPage extends StatefulWidget {
  @override
  _StartPageState createState() => _StartPageState();
}

class _StartPageState extends State<StartPage> {
  Future<void> initFunc(BuildContext context) async {
    // 获取当前App版本
    PackageInfo packageInfo = await PackageInfo.fromPlatform();
    Global.curVersion = packageInfo.version;
    //初始化配置（无需context）
    initConfigInfo();
    //宽屏设备时，修改屏幕信息
    if (MediaQuery.of(context).size.height / MediaQuery.of(context).size.width <
        1.5) {
      deviceHeight = 1080;
      deviceWidth = 1920;
    }
    //初始化参考屏幕信息
    ScreenUtil.init(context, height: deviceHeight, width: deviceWidth);
//初始化配置
    initSize();
    bgDx = Prefs.bgDx;
    bgDy = Prefs.bgDy;
    bgOx = Prefs.bgOx;
    bgOy = Prefs.bgOy;
    bgZoom = Prefs.bgZoom;
    if (Prefs.backImg != null) {
      if (await File(Prefs.backImg).exists()) {
        backImgFile = File(Prefs.backImg);
        await precacheImage(new FileImage(backImgFile), context);
      }
    } else {
      await precacheImage(new AssetImage("images/background.png"), context);
    }
    //免登录直接进入主页(待办页)
    toNavigatorPage(context);
  }


  @override
  Widget build(BuildContext context) {
    initFunc(context);
    return Scaffold(
      backgroundColor: Colors.white,
      body: Container(),
    );
  }
}
