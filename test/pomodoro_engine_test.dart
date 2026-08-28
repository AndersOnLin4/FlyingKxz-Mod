//番茄引擎边界测试(真实引擎 + SharedPreferences mock + fake async)
//覆盖: 暂停中断计入 / 暂停换时长拦截 / 墙钟校正 / 错过阶段恢复 / 完整轮次 / 标签持久化
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flying_kxz/Model/prefs.dart';
import 'package:flying_kxz/pages/navigator_page_child/achievement/achievement_service.dart';
import 'package:flying_kxz/pages/navigator_page_child/pomodoro/pomodoro_data.dart';
import 'package:flying_kxz/pages/navigator_page_child/pomodoro/pomodoro_engine.dart';

void resetEngine() {
  PomodoroEngine.toastEnabled = false; //测试环境关闭toast(BotToast未初始化)
  Prefs.achievementsEnabled = false; //关闭成就弹窗提示
  var e = PomodoroEngine.instance;
  //先取消引擎定时器(避免测试结束时pending timer触发断言)
  if (e.remainSeconds != null) {
    e.abandon();
  }
  e.remainSeconds = null;
  e.running = false;
  e.inRest = false;
  e.doneRounds = 0;
  e.currentTag = '';
  e.currentTask = '';
  Prefs.pomodoroPhaseEnd = 0;
  Prefs.pomodoroPhaseRest = false;
  Prefs.pomodoroRoundsDone = 0;
  Prefs.pomodoroTag = '';
  Prefs.pomodoroTask = '';
  Prefs.pomodoroFocusMin = 1; //测试用1分钟
  Prefs.pomodoroRestMin = 1;
  Prefs.pomodoroRounds = 4;
  Prefs.pomodoroTotalCnt = 0;
  Prefs.pomodoroTotalMin = 0;
  Prefs.pomodoroDaily = '';
  Prefs.pomodoroSessions = '';
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    Prefs.prefs = await SharedPreferences.getInstance();
    resetEngine();
  });

  testWidgets('暂停后放弃 → 已专注时长计入(逻辑泄露修复)', (tester) async {
    var e = PomodoroEngine.instance;
    Prefs.pomodoroFocusMin = 25; //25分钟专注，保证不自动轮转
    e.ensureInit();
    e.startOrPause();
    await tester.pump(Duration(seconds: 130)); //专注2分10秒
    expect(e.running, isTrue);
    e.startOrPause(); //暂停(已计时)
    expect(e.running, isFalse);
    e.abandon();
    expect(PomodoroData.totalCount, equals(1));
    var s = PomodoroData.sessions().last;
    expect(s['itr'], isTrue);
    expect(s['m'] as int, greaterThanOrEqualTo(2));
    expect(e.isIdle, isTrue);
  });

  testWidgets('未开始计时就放弃 → 不计入', (tester) async {
    var e = PomodoroEngine.instance;
    e.ensureInit();
    e.abandon();
    expect(PomodoroData.totalCount, equals(0));
  });

  testWidgets('暂停中途不可换时长(避免吞掉已专注时间)', (tester) async {
    var e = PomodoroEngine.instance;
    e.ensureInit();
    e.startOrPause();
    await tester.pump(Duration(seconds: 60));
    e.startOrPause(); //暂停, remain=59
    int remain = e.remainSeconds;
    e.chooseWork(50);
    expect(e.remainSeconds, equals(remain)); //未被重置为50分钟
    expect(e.totalSeconds, lessThan(50 * 60));
  });

  testWidgets('空闲时换时长生效', (tester) async {
    var e = PomodoroEngine.instance;
    e.ensureInit();
    e.chooseWork(50);
    expect(e.totalSeconds, equals(50 * 60));
  });

  testWidgets('完整一轮：专注结束自动进入休息', (tester) async {
    var e = PomodoroEngine.instance;
    e.ensureInit();
    e.startOrPause();
    await tester.pump(Duration(seconds: 61)); //1分钟专注走完
    expect(PomodoroData.totalCount, equals(1));
    expect(PomodoroData.sessions().last['m'], equals(1));
    expect(e.doneRounds, equals(1));
    expect(e.inRest, isTrue);
    expect(e.running, isTrue); //休息自动开始
    await tester.pump(Duration(seconds: 61)); //1分钟休息走完
    expect(e.inRest, isFalse);
    expect(e.running, isTrue); //下一轮专注自动开始
    expect(e.doneRounds, equals(1));
    e.cancelTimerForTest();
  });

  testWidgets('错过专注阶段 → 恢复时照常计入+回到待开始', (tester) async {
    int nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    Prefs.pomodoroPhaseEnd = nowSec - 10; //阶段已错过
    Prefs.pomodoroPhaseRest = false;
    Prefs.pomodoroRoundsDone = 0;
    Prefs.pomodoroTag = '学习';
    var e = PomodoroEngine.instance;
    e.ensureInit();
    expect(PomodoroData.totalCount, equals(1));
    expect(PomodoroData.sessions().last['tag'], equals('学习'));
    expect(e.isIdle, isTrue);
  });

  testWidgets('恢复未结束阶段 → 继续计时+标签保留', (tester) async {
    int nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    Prefs.pomodoroPhaseEnd = nowSec + 100;
    Prefs.pomodoroPhaseRest = false;
    Prefs.pomodoroRoundsDone = 0;
    Prefs.pomodoroTag = '背单词';
    Prefs.pomodoroTask = '单词50个';
    var e = PomodoroEngine.instance;
    e.ensureInit();
    expect(e.running, isTrue);
    expect(e.remainSeconds, equals(100));
    expect(e.currentTag, equals('背单词'));
    expect(e.currentTask, equals('单词50个'));
    e.cancelTimerForTest();
  });

  testWidgets('syncWithWallClock：倒计时漂移修正', (tester) async {
    var e = PomodoroEngine.instance;
    e.ensureInit();
    e.startOrPause();
    await tester.pump(Duration(seconds: 10));
    int nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    Prefs.pomodoroPhaseEnd = nowSec + 50; //模拟墙钟只剩50秒
    e.syncWithWallClock();
    expect(e.remainSeconds, equals(50));
    e.cancelTimerForTest();
  });

  testWidgets('syncWithWallClock：阶段已过则结算', (tester) async {
    var e = PomodoroEngine.instance;
    e.ensureInit();
    e.startOrPause();
    await tester.pump(Duration(seconds: 5));
    int nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    Prefs.pomodoroPhaseEnd = nowSec - 5; //墙钟已过
    e.syncWithWallClock();
    expect(PomodoroData.totalCount, equals(1)); //已结算
    expect(e.inRest, isTrue); //进入自动休息
    expect(e.running, isTrue);
    e.cancelTimerForTest();
  });

  testWidgets('标签持久化：暂停后杀进程恢复', (tester) async {
    var e = PomodoroEngine.instance;
    e.ensureInit();
    e.chooseTag('考研');
    e.startOrPause();
    await tester.pump(Duration(seconds: 5));
    e.startOrPause(); //暂停触发_persistPhase
    expect(Prefs.pomodoroTag, equals('考研'));
    //模拟重启：只清引擎内存，保留持久化
    var e2 = PomodoroEngine.instance;
    e2.remainSeconds = null;
    e2.running = false;
    e2.inRest = false;
    e2.doneRounds = 0;
    e2.currentTag = '';
    e2.currentTask = '';
    e2.ensureInit();
    expect(e2.currentTag, equals('考研'));
    e2.cancelTimerForTest();
  });

  testWidgets('跑满4轮 → 全部完成回到待开始', (tester) async {
    var e = PomodoroEngine.instance;
    e.ensureInit();
    e.startOrPause(); //自动轮：专注→休息→专注…连续跑
    //4轮专注+3轮休息，每阶段61秒走完
    for (int i = 0; i < 7; i++) {
      await tester.pump(Duration(seconds: 61));
    }
    expect(PomodoroData.totalCount, equals(4));
    expect(e.doneRounds, equals(0)); //完成全部轮次后复位
    expect(e.isIdle, isTrue);
    e.cancelTimerForTest();
  });
}