// Modified by AndersOnLin4-Design (andersonlin1107@gmail.com | https://github.com/AndersOnLin4)
// 基于矿小助开源版(FlyingKxz, Apache-2.0)二次开发，非官方版本
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_boxicons/flutter_boxicons.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flying_kxz/cumt_spider/cumt.dart';
import 'package:flying_kxz/cumt_spider/cumt_format.dart';
import 'package:flying_kxz/flying_ui_kit/Text/text.dart';
import 'package:flying_kxz/flying_ui_kit/Theme/theme.dart';
import 'package:flying_kxz/flying_ui_kit/appbar.dart';
import 'package:flying_kxz/flying_ui_kit/config.dart';
import 'package:flying_kxz/flying_ui_kit/dialog.dart';
import 'package:flying_kxz/flying_ui_kit/toast.dart';
import 'package:flying_kxz/Model/prefs.dart';
import 'package:flying_kxz/pages/tip_page.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

//教务默认入口(可导入页地址栏中自行修改)
const String kDefaultCourseImportUrl =
    "https://jwxt.cumt.edu.cn/jwglxt/kbcx/xskbcx_cxXskbcxIndex.html?gnmkdm=N253508&layout=default";

class ImportPage extends StatefulWidget {
  @override
  _ImportPageState createState() => _ImportPageState();
}

class _ImportPageState extends State<ImportPage> {
  InAppWebViewController _controller;
  ThemeProvider themeProvider;
  double progress = 0.0;
  bool loadingWeb = true;
  bool loading = false;
  TextEditingController _urlController;
  FocusNode _urlFocus = new FocusNode();
  @override
  void initState() {
    super.initState();
    _urlController =
        new TextEditingController(text: Prefs.importWebUrl ?? kDefaultCourseImportUrl);
    init();
  }
  init()async{
    if(!await Cumt.checkConnect()){
      toTipPage();
    }
  }
  //跳转到地址栏中的网址
  _go() async {
    String url = _urlController.text.trim();
    if (url.isEmpty) return;
    if (!url.startsWith("http://") && !url.startsWith("https://")) {
      url = "https://" + url;
    }
    await _controller.loadUrl(urlRequest: URLRequest(url: Uri.parse(url)));
    FocusScope.of(context).requestFocus(FocusNode());
  }
  _import()async{
    showToast("请选择开学时间",duration: 5);
    String dateTime = await _showDataPicker();
    if(dateTime==''){
      showToast('日期选择失败');
      return;
    }
    Prefs.admissionDate = dateTime;
    setState(() {
      loading = true;
    });
    var html = await _controller.getHtml();
    //先按旧版教务结构解析，失败则用通用规则再试
    List<dynamic> list = CumtFormat.courseHtmlToList(html);
    if(list==null||list.isEmpty){
      list = CumtFormat.courseHtmlToListGeneric(html);
    }
    setState(() {
      loading = false;
    });
    if(list==null||list.isEmpty){
      _shareDebugHtml(html);
      return;
    }
    Navigator.of(context).pop(list);
  }
  //解析失败时导出诊断网页，可通过QQ/微信发送给开发者分析
  _shareDebugHtml(String html)async{
    try{
      var dir = await getApplicationDocumentsDirectory();
      File f = File('${dir.path}/kxz_import_debug.html');
      await f.writeAsString(html,flush: true);
      showToast('解析失败，已生成诊断文件，可选择方式发送',duration: 6);
      Share.shareFiles([f.path],text: '矿小助改版-课表导入诊断文件');
    }catch(e){
      showToast('解析失败，请确保当前页面显示的是课表',duration: 6);
    }
  }
  Future<String> _showDataPicker() async {
    try{
      Locale myLocale = Localizations.localeOf(context);
      DateTime date = await showDatePicker(
        helpText: "选择开学时间",
        context: context,
        initialDate: DateTime.now(),
        firstDate: DateTime(2010,1,1),
        lastDate: DateTime(2100),
        locale: myLocale,
      );
      if(date==null){
        return '';
      }
      String y = _fourDigits(date.year);
      String m = _twoDigits(date.month);
      String d = _twoDigits(date.day);
      return '$y-$m-$d';
    }catch(e){
      return '';
    }
  }
  String _twoDigits(int n) {
    if (n >= 10) return "${n}";
    return "0${n}";
  }
  String _fourDigits(int n) {
    int absN = n.abs();
    String sign = n < 0 ? "-" : "";
    if (absN >= 1000) return "$n";
    if (absN >= 100) return "${sign}0$absN";
    if (absN >= 10) return "${sign}00$absN";
    return "${sign}000$absN";
  }
  @override
  Widget build(BuildContext context) {
    themeProvider = Provider.of<ThemeProvider>(context);
    return Scaffold(
      appBar: FlyAppBar(context,loadingWeb?"从教务获取课表(加载中……)":"矿大教务",
          actions: [
            // IconButton(icon: Icon(Icons.add,color: themeProvider.colorNavText,), onPressed: ()async{
            //   var html = await _controller.getHtml();
            //   CumtFormat.courseHtmlToDate(html);
            // }),
            IconButton(icon: Icon(Boxicons.bx_help_circle,color: Theme.of(context).primaryColor,), onPressed: (){
              Navigator.of(context).push(CupertinoPageRoute(builder: (context)=>ImportHelpPage()));
            })
          ],
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(3.0),
            child: LinearProgressIndicator(
              backgroundColor: Colors.white70.withOpacity(0),
              value: progress>0.99?0:progress,
              valueColor: new AlwaysStoppedAnimation<Color>(colorMain),
            ),
          )),
      body: Column(
        children: [
          //可编辑地址栏
          Container(
            color: Theme.of(context).cardColor,
            padding: EdgeInsets.fromLTRB(spaceCardPaddingRL/2, spaceCardPaddingTB/4,
                spaceCardPaddingRL/4, spaceCardPaddingTB/4),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _urlController,
                    focusNode: _urlFocus,
                    style: TextStyle(fontSize: fontSizeTip33),
                    decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        hintText: '输入教务系统网址',
                        hintStyle: TextStyle(fontSize: fontSizeTip33)),
                    onSubmitted: (_) => _go(),
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.refresh, size: fontSizeMain40 * 1.2,),
                  onPressed: () => _go(),
                )
              ],
            ),
          ),
          Expanded(
            child: Stack(
              alignment: Alignment.center,
              children: [
                InAppWebView(
                  initialOptions: InAppWebViewGroupOptions(
                    android: AndroidInAppWebViewOptions(
                      useHybridComposition: true
                    )
                  ),
                  initialUrlRequest: URLRequest(url: Uri.parse(Prefs.importWebUrl ?? kDefaultCourseImportUrl)),
                  onWebViewCreated: (controller){
                    _controller = controller;
                  },
                  onLoadStart: (controller,url){

                    setState(() {
                      loadingWeb = true;
                    });
                  },
                  onLoadStop: (controller,url){
                    setState(() {
                      loadingWeb = false;
                    });
                    //记录并保存当前网址
                    if(url!=null){
                      Prefs.importWebUrl = url.toString();
                      if(!_urlFocus.hasFocus) _urlController.text = url.toString();
                    }
                  },
                  onProgressChanged: (controller,process){
                    setState(() {
                      progress = process/100.0;
                    });
                  },
                ),
          Positioned(
            bottom: 40,
            child: Row(
              children: [
                InkWell(
                  onTap: ()=>_import(),
                  child: Container(
                    padding: EdgeInsets.fromLTRB(30, 10, 30, 10),
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(borderRadiusValue),
                        color: themeProvider.colorMain.withOpacity(0.9),
                        boxShadow: [
                          boxShadowMain
                        ]
                    ),
                    child: FlyText.title50(loading?'提取中……':'提取课表到矿小助',color: Colors.white,fontWeight: FontWeight.bold,),
                  ),
                )
              ],
            ),
          ),
          Positioned(
            top: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: MediaQuery.of(context).size.width,
                  padding: EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.5),
                  ),
                  child: FlyText.main40('矿小姬Tip：登录教务后，查询想要提取的课表，然后点击下方按钮就可以啦～',color: Colors.white,maxLine: 10,),
                )
              ],
            ),
          )
        ],
        ),
      ),
    ],
    ),
    );
  }
}
class ImportHelpPage extends StatefulWidget {
  @override
  _ImportHelpPageState createState() => _ImportHelpPageState();
}

class _ImportHelpPageState extends State<ImportHelpPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: FlyAppBar(context, '《矿小姬的问答课堂-胎教版》'),
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.fromLTRB(spaceCardPaddingRL*2, 0, spaceCardPaddingRL*2, 0),
          child: Wrap(
            runSpacing: spaceCardMarginTB,
            children: [
              _buildText('你好呀～，我叫矿小姬，是矿小助用户的私人助理，你也可以叫我"小姬姬"(正经的那种。\nQQ：2893604242'),
              _buildImage('images/kxj.png'),
              Divider(),

              _buildTitle('Q1：我为什么一直在加载？'),
              _buildText('可能未连接"校内网"。您可以连接校内的Wifi，比如下面这两个:'),
              _buildImage('images/wifi.png'),
              _buildText('(连接之后记得进http://10.2.5.251网站登录，或者也可以用矿小助的"校园网登录"功能自动登录哦～）'),
              Divider(),

              _buildTitle('Q2：可是我不在学校怎么办呀？'),
              _buildText('那就用VPN吧！小姬姬已经给你准备好链接啦 ⬇️'),
              size(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildButton('苹果VPN',MdiIcons.apple ,'iOS VPN指引','http://nic.cumt.edu.cn/info/1201/2407.htm'),
                  _buildButton('安卓VPN',MdiIcons.android ,'安卓 VPN指引','http://nic.cumt.edu.cn/info/1201/2408.htm')

                ],
              ),
              SizedBox(height: 20,),
              Divider(),
              _buildTitle('Q3:怎么提取课表呀？'),
              _buildText('1、先在下面这个界面登录'),
              _buildImage('images/importHelp1.png'),
              _buildText('2、然后按照下图提取'),
              _buildImage('images/importHelp2.png'),
              Divider(),
              _buildTitle('Q4:课表是实时更新的吗？'),
              _buildText('不是实时更新的！如果有老师调课了，记得重新导入一遍呀！（其实上课好好听也就知道老师调课了'),
              Divider(),
              _buildTitle('Q5:我遇到了其他问题怎么办？'),
              _buildText('那就私聊小姬姬吧，写代码的小哥哥会一对一解答的～。\n当然，也可以加小姬姬的粉丝群哦，QQ群号：839372371'),
              Divider(),

              size(),
              size(),
              size(),
              size(),

            ],
          ),
        ),
      ),
    );
  }
  Widget size(){
    return Row(
      children: [
        SizedBox(height: spaceCardMarginTB,)
      ],
    );
  }
  Widget _buildButton(String title,IconData iconData,String urlTitle,String url){
    return InkWell(
      onTap: (){
        launch(url);
      },
      child: Container(
        padding: EdgeInsets.fromLTRB(20, 5, 20, 5),
        child: Column(
          children: [
            Icon(iconData,size: fontSizeMain40*1.5),
            SizedBox(height: 5,),
            FlyText.main40(title)
          ],
        ),
        decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(100),
            boxShadow: [
              BoxShadow(
                  blurRadius: 10,
                  spreadRadius: 0.05,
                  color: Colors.black12.withAlpha(5)
              )
            ]
        ),
      ),
    );
  }
  Widget _buildTitle(String title){
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FlyText.title50(title,fontWeight: FontWeight.bold,),
          ],
        ),
        SizedBox(height: spaceCardMarginTB,),
      ],
    );
  }
  Widget _buildText(String text){
    return FlyText.main40(text,maxLine: 100,);
  }
  Widget _buildImage(String resource){
    return Container(
      padding: EdgeInsets.all(30),
      decoration: BoxDecoration(
          boxShadow: [
            boxShadowMain
          ]
      ),

      child: Image.asset(resource),
    );
  }
}

