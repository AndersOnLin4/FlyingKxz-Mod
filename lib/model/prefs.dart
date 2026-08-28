// Modified by AndersOnLin4-Design (andersonlin1107@gmail.com | https://github.com/AndersOnLin4)
// 基于矿小助开源版(FlyingKxz, Apache-2.0)二次开发，非官方版本


import 'dart:core';
import 'dart:ffi';

import 'package:shared_preferences/shared_preferences.dart';

//获取本地信息
//Prefs.init()
//Prefs.getSchoolYear()
//Prefs.setSchoolYear()

class Prefs{

  static SharedPreferences prefs;
  static String _backImg = 'backImg';//背景图
  static String _bgDx = 'bgDx';//背景图显示偏移X
  static String _bgDy = 'bgDy';//背景图显示偏移Y
  static String _bgOx = 'bgOx';//背景图缩放原点X
  static String _bgOy = 'bgOy';//背景图缩放原点Y
  static String _bgZoom = 'bgZoom';//背景图显示缩放
  static String _username = 'username';//用户名
  static String _password = 'password2';//密码
  static String _phone = 'phone';//电话号码
  static String _name = 'name';//姓名
  static String _token = 'NewToken1.2.0';//token信息
  static String _college = 'college';//学院
  static String _className = 'className';//班级
  static String _power = 'powerNew';//宿舍电量
  static String _powerMax = 'powerMaxNew';//宿舍最大电量

  static String _powerBuilding = "powerBuilding";// 研梅
  static String _powerRoomid = "powerRoomid";// M2B421
  static String _balance = 'balance';//校园卡余额
  static String _cardNum = 'cardNum';//卡号
  static String _rank = 'rank';//用户内测排名
  static String _courseData = 'courseData';//课表
  static String _examData = 'examData';//考试
  static String _examDataDiy = 'examDataDiy';//自定义考试
  static String _schoolYear = 'schoolYear';//当前学年
  static String _schoolTerm = 'schoolTerm';//当前学期
  static String _cumtLoginUsername = "cumtLoginUsername";//校园网账号
  static String _cumtLoginPassword = "cumtLoginPassword";//校园网账号
  static String _cumtLoginMethod = "cumtLoginMethod";//登录方式
  static String _admissionDate = "admissionDate1";//开学日期
  static String _themeData = "themeData";
  static String _visitor = "visitor";//游客模式
  static String _timesMap = "timesMap";
  static String _scoreMap = "scoreMap";//针对特殊成绩的处理
  static String _courseIcsUrl = "courseIcsUrl";//订阅日历url
  static String _courseIcsDate = "courseIcsDate";//订阅日历url
  static String _todoData = "todoData";//待办
  static String _goalData = "goalData";//目标
  static String _importWebUrl = "importWebUrl";//课表导入教务地址
  static String _importExamUrl = "importExamUrl";//考试导入教务地址
  static String _importScoreUrl = "importScoreUrl";//成绩导入教务地址
  static String _pomodoroTotalMin = "pomodoroTotalMin";//番茄累计分钟
  static String _pomodoroTotalCnt = "pomodoroTotalCnt";//番茄累计个数
  static String _pomodoroDaily = "pomodoroDaily";//番茄每日统计(json)
  static String _pomodoroFocusMin = "pomodoroFocusMin";//单次专注时长
  static String _pomodoroRestMin = "pomodoroRestMin";//单次休息时长
  static String _pomodoroRounds = "pomodoroRounds";//自动轮数
  static String _pomodoroSessions = "pomodoroSessions";//番茄会话记录(json)
  static String _dndEnabled = "dndEnabled";//勿扰时段开关
  static String _dndStart = "dndStart";//勿扰开始小时
  static String _dndEnd = "dndEnd";//勿扰结束小时
  static String _catchUpRepeat = "catchUpRepeat";//补生成错过的周期任务
  static String _todoTemplates = "todoTemplates";//待办模板(json)
  static String _todoDailyCnt = "todoDailyCnt";//日周期任务累计完成
  static String _todoWeeklyCnt = "todoWeeklyCnt";//周周期任务累计完成
  static String _todoMonthlyCnt = "todoMonthlyCnt";//月周期任务累计完成
  static String _todoLog = "todoLog";//待办完成日志(json)
  static String _usageDaily = "usageDaily";//每日使用时长(json)
  static String _usageTotal = "usageTotal";//累计使用秒数
  static String _firstLaunch = "firstLaunch";//首次启动时间
  static String _pomodoroTag = "pomodoroTag";//番茄当前标签(持久化)
  static String _pomodoroTask = "pomodoroTask";//番茄绑定任务标题(持久化)
  static String _pomodoroMode = "pomodoroMode";//番茄模式: 0普通 1全屏 2悬浮球
  static String _pomodoroTags = "pomodoroTags";//自定义标签(json)
  static String _pomodoroRingerPath = "pomodoroRingerPath";//自定义铃声文件
  static String _discoverOrder = "discoverOrder";//发现页卡片顺序(逗号分隔)
  static String _followSystemDark = "followSystemDark";//跟随系统深色
  static String _slackDate = "slackDate";//摆烂模式生效日期
  static String _semesterConfigs = "semesterConfigs";//学期多套配置(json)
  static String _achievements = "achievements";//已解锁成就(json)
  static String _achievementsEnabled = "achievementsEnabled";//成就提醒开关
  static String _floatBallEnabled = "floatBallEnabled";//悬浮快捷球开关
  static String _oledMode = "oledMode";//OLED纯黑模式
  static String _pomoPhaseEnd = "pomoPhaseEnd";//番茄阶段结束时间戳
  static String _pomoPhaseRest = "pomoPhaseRest";//番茄当前是否休息
  static String _pomodoroRoundsDone = "pomodoroRoundsDone";//已完成轮数
  static String _roomData = "roomData";//空教室课表缓存(json)


  static String get examDataDiy => prefs.getString(_examDataDiy);
  static String get backImg => prefs.getString(_backImg);
  static double get bgDx => prefs.getDouble(_bgDx) ?? 0.0;
  static double get bgDy => prefs.getDouble(_bgDy) ?? 0.0;
  static double get bgOx => prefs.getDouble(_bgOx) ?? 0.0;
  static double get bgOy => prefs.getDouble(_bgOy) ?? 0.0;
  static double get bgZoom => prefs.getDouble(_bgZoom) ?? 1.0;
  static String get username => prefs.getString(_username);
  static String get password => prefs.getString(_password);
  static String get phone => prefs.getString(_phone);
  static String get name => prefs.getString(_name);
  static String get token => prefs.getString(_token);
  static String get college => prefs.getString(_college);
  static String get className => prefs.getString(_className);
  static double get power => prefs.getDouble(_power);
  static double get powerMax => prefs.getDouble(_powerMax);
  static String get powerBuilding => prefs.getString(_powerBuilding);
  static String get powerRoomid => prefs.getString(_powerRoomid);
  static String get balance => prefs.getString(_balance);
  static String get cardNum => prefs.getString(_cardNum);
  static String get rank => prefs.getString(_rank);
  static String get courseData => prefs.getString(_courseData);
  static String get examData => prefs.getString(_examData);
  static String get schoolYear => prefs.getString(_schoolYear);
  static String get schoolTerm => prefs.getString(_schoolTerm);
  static String get cumtLoginUsername => prefs.getString(_cumtLoginUsername);
  static String get cumtLoginPassword => prefs.getString(_cumtLoginPassword);
  static int get cumtLoginMethod => prefs.getInt(_cumtLoginMethod);
  static String get admissionDate=> prefs.getString(_admissionDate);
  static String get themeData => prefs.getString(_themeData);
  static bool get visitor => prefs.getBool(_visitor);
  static String get timesMap => prefs.getString(_timesMap);
  static String get scoreMap => prefs.getString(_scoreMap);
  static String get courseIcsUrl => prefs.getString(_courseIcsUrl);
  static String get courseIcsDate => prefs.getString(_courseIcsDate);
  static String get todoData => prefs.getString(_todoData);
  static String get goalData => prefs.getString(_goalData);
  static String get importWebUrl => prefs.getString(_importWebUrl);
  static String get importExamUrl => prefs.getString(_importExamUrl);
  static String get importScoreUrl => prefs.getString(_importScoreUrl);
  static int get pomodoroTotalMin => prefs.getInt(_pomodoroTotalMin);
  static int get pomodoroTotalCnt => prefs.getInt(_pomodoroTotalCnt);
  static String get pomodoroDaily => prefs.getString(_pomodoroDaily);
  static int get pomodoroFocusMin => prefs.getInt(_pomodoroFocusMin);
  static int get pomodoroRestMin => prefs.getInt(_pomodoroRestMin);
  static int get pomodoroRounds => prefs.getInt(_pomodoroRounds);
  static String get pomodoroSessions => prefs.getString(_pomodoroSessions);
  static bool get dndEnabled => prefs.getBool(_dndEnabled);
  static int get dndStart => prefs.getInt(_dndStart) ?? 23;
  static int get dndEnd => prefs.getInt(_dndEnd) ?? 7;
  static bool get catchUpRepeat => prefs.getBool(_catchUpRepeat);
  static String get todoTemplates => prefs.getString(_todoTemplates);
  static int get todoDailyCnt => prefs.getInt(_todoDailyCnt) ?? 0;
  static int get todoWeeklyCnt => prefs.getInt(_todoWeeklyCnt) ?? 0;
  static int get todoMonthlyCnt => prefs.getInt(_todoMonthlyCnt) ?? 0;
  static String get todoLog => prefs.getString(_todoLog);
  static String get usageDaily => prefs.getString(_usageDaily);
  static int get usageTotal => prefs.getInt(_usageTotal) ?? 0;
  static String get firstLaunch => prefs.getString(_firstLaunch);
  static bool get followSystemDark => prefs.getBool(_followSystemDark);
  static String get slackDate => prefs.getString(_slackDate);
  static String get semesterConfigs => prefs.getString(_semesterConfigs);
  static String get achievements => prefs.getString(_achievements);
  static bool get achievementsEnabled => prefs.getBool(_achievementsEnabled);
  static bool get floatBallEnabled => prefs.getBool(_floatBallEnabled);
  static bool get oledMode => prefs.getBool(_oledMode);
  static int get pomodoroPhaseEnd => prefs.getInt(_pomoPhaseEnd);
  static String get pomodoroTag => prefs.getString(_pomodoroTag);
  static String get pomodoroTask => prefs.getString(_pomodoroTask);
  static int get pomodoroMode => prefs.getInt(_pomodoroMode) ?? 2;
  static String get pomodoroTags => prefs.getString(_pomodoroTags);
  static String get pomodoroRingerPath => prefs.getString(_pomodoroRingerPath);
  static String get discoverOrder => prefs.getString(_discoverOrder);
  static bool get pomodoroPhaseRest => prefs.getBool(_pomoPhaseRest);
  static int get pomodoroRoundsDone => prefs.getInt(_pomodoroRoundsDone);
  static String get roomData => prefs.getString(_roomData);

static set examDataDiy(String value) =>prefs.setString(_examDataDiy, value);
  static set backImg(String value) =>prefs.setString(_backImg, value);
  static set bgDx(double value) =>prefs.setDouble(_bgDx, value);
  //备份直通(通用键读写)
  static String getStringDirect(String key) => prefs.getString(key);
  static void setStringDirect(String key, String value) => prefs.setString(key, value);
  static set bgDy(double value) =>prefs.setDouble(_bgDy, value);
  static set bgOx(double value) =>prefs.setDouble(_bgOx, value);
  static set bgOy(double value) =>prefs.setDouble(_bgOy, value);
  static set bgZoom(double value) =>prefs.setDouble(_bgZoom, value);
  static set username(String value) =>prefs.setString(_username, value);
  static set password(String value) =>prefs.setString(_password, value);
  static set phone(String value) =>prefs.setString(_phone, value);
  static set name(String value) =>prefs.setString(_name, value);
  static set token(String value) =>prefs.setString(_token, value);
  static set college(String value) =>prefs.setString(_college, value);
  static set className(String value) =>prefs.setString(_className, value);
  static set power(double value) =>prefs.setDouble(_power, value);
  static set powerMax(double value) =>prefs.setDouble(_powerMax, value);
  static set powerRoomid(String value) =>prefs.setString(_powerRoomid, value);
  static set powerBuilding(String value) =>prefs.setString(_powerBuilding, value);
  static set balance(String value) =>prefs.setString(_balance, value);
  static set cardNum(String value) =>prefs.setString(_cardNum, value);
  static set rank(String value) =>prefs.setString(_rank, value);
  static set courseData(String value) =>prefs.setString(_courseData, value);
  static set examData(String value) =>prefs.setString(_examData, value);
  static set schoolYear(String value) =>prefs.setString(_schoolYear, value);
  static set schoolTerm(String value) =>prefs.setString(_schoolTerm, value);
  static set cumtLoginUsername(String value) =>prefs.setString(_cumtLoginUsername, value);
  static set cumtLoginPassword(String value) =>prefs.setString(_cumtLoginPassword, value);
  static set cumtLoginMethod(int value) =>prefs.setInt(_cumtLoginMethod, value);
  static set admissionDate(String value) =>prefs.setString(_admissionDate, value);
  static set themeData(String value) =>prefs.setString(_themeData, value);
  static set visitor(bool value) =>prefs.setBool(_visitor, value);
  static set timesMap(String value) =>prefs.setString(_timesMap, value);
  static set scoreMap(String value) =>prefs.setString(_scoreMap, value);
  static set courseIcsUrl(String value) =>prefs.setString(_courseIcsUrl, value);
  static set courseIcsDate(String value) =>prefs.setString(_courseIcsDate, value);
  static set todoData(String value) =>prefs.setString(_todoData, value);
  static set goalData(String value) =>prefs.setString(_goalData, value);
  static set importWebUrl(String value) =>prefs.setString(_importWebUrl, value);
  static set importExamUrl(String value) =>prefs.setString(_importExamUrl, value);
  static set importScoreUrl(String value) =>prefs.setString(_importScoreUrl, value);
  static set pomodoroTotalMin(int value) =>prefs.setInt(_pomodoroTotalMin, value);
  static set pomodoroTotalCnt(int value) =>prefs.setInt(_pomodoroTotalCnt, value);
  static set pomodoroDaily(String value) =>prefs.setString(_pomodoroDaily, value);
  static set pomodoroFocusMin(int value) =>prefs.setInt(_pomodoroFocusMin, value);
  static set pomodoroRestMin(int value) =>prefs.setInt(_pomodoroRestMin, value);
  static set pomodoroRounds(int value) =>prefs.setInt(_pomodoroRounds, value);
  static set pomodoroSessions(String value) =>prefs.setString(_pomodoroSessions, value);
  static set dndEnabled(bool value) =>prefs.setBool(_dndEnabled, value);
  static set dndStart(int value) =>prefs.setInt(_dndStart, value);
  static set dndEnd(int value) =>prefs.setInt(_dndEnd, value);
  static set catchUpRepeat(bool value) =>prefs.setBool(_catchUpRepeat, value);
  static set todoTemplates(String value) =>prefs.setString(_todoTemplates, value);
  static set todoDailyCnt(int value) =>prefs.setInt(_todoDailyCnt, value);
  static set todoWeeklyCnt(int value) =>prefs.setInt(_todoWeeklyCnt, value);
  static set todoMonthlyCnt(int value) =>prefs.setInt(_todoMonthlyCnt, value);
  static set todoLog(String value) =>prefs.setString(_todoLog, value);
  static set usageDaily(String value) =>prefs.setString(_usageDaily, value);
  static set usageTotal(int value) =>prefs.setInt(_usageTotal, value);
  static set firstLaunch(String value) =>prefs.setString(_firstLaunch, value);
  static set followSystemDark(bool value) =>prefs.setBool(_followSystemDark, value);
  static set slackDate(String value) =>prefs.setString(_slackDate, value);
  static set semesterConfigs(String value) =>prefs.setString(_semesterConfigs, value);
  static set achievements(String value) =>prefs.setString(_achievements, value);
  static set achievementsEnabled(bool value) =>prefs.setBool(_achievementsEnabled, value);
  static set floatBallEnabled(bool value) =>prefs.setBool(_floatBallEnabled, value);
  static set oledMode(bool value) =>prefs.setBool(_oledMode, value);
  static set pomodoroPhaseEnd(int value) =>prefs.setInt(_pomoPhaseEnd, value);
  static set pomodoroTag(String value) =>prefs.setString(_pomodoroTag, value);
  static set pomodoroTask(String value) =>prefs.setString(_pomodoroTask, value);
  static set pomodoroMode(int value) =>prefs.setInt(_pomodoroMode, value);
  static set pomodoroTags(String value) =>prefs.setString(_pomodoroTags, value);
  static set pomodoroRingerPath(String value) =>prefs.setString(_pomodoroRingerPath, value);
  static set discoverOrder(String value) =>prefs.setString(_discoverOrder, value);
  static set pomodoroPhaseRest(bool value) =>prefs.setBool(_pomoPhaseRest, value);
  static set pomodoroRoundsDone(int value) =>prefs.setInt(_pomodoroRoundsDone, value);
  static set roomData(String value) =>prefs.setString(_roomData, value);

  static Future<void> init()async{
    prefs = await SharedPreferences.getInstance();
    _initSchoolYearTerm();
    _initAdmissionDate();
  }
  //获取当前学年学期
  static void  _initSchoolYearTerm()async{
    DateTime nowDate = DateTime.now();
    int year,term;
    if(nowDate.isBefore(DateTime(nowDate.year,2,1))){
      year = nowDate.year-1;
      term = 1;
    }else if(nowDate.isAfter(DateTime(nowDate.year,8,1))){
      year = nowDate.year;
      term = 1;
    }else{
      year = nowDate.year-1;
      term = 2;
    }
    Prefs.schoolYear = year.toString();
    Prefs.schoolTerm = term.toString();
  }
  //获取开学日期
static void _initAdmissionDate(){
    if(Prefs.admissionDate==null){
      if(schoolTerm == '2'){
        Prefs.admissionDate = (int.parse(schoolYear)+1).toString()+'-03-01';
      }else{
        Prefs.admissionDate = schoolYear+'-09-01';
      }
    }
}


}