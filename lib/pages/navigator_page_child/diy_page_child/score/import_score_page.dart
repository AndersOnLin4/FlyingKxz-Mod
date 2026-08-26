// Modified by AndersOnLin4-Design (andersonlin1107@gmail.com | https://github.com/AndersOnLin4)
// 基于矿小助开源版(FlyingKxz, Apache-2.0)二次开发，非官方版本
import 'package:badges/badges.dart';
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
import 'package:flying_kxz/flying_ui_kit/container.dart';
import 'package:flying_kxz/flying_ui_kit/my_bottom_sheet.dart';
import 'package:flying_kxz/flying_ui_kit/toast.dart';
import 'package:flying_kxz/Model/prefs.dart';
import 'package:flying_kxz/pages/navigator_page_child/diy_page_child/score/score_temp_list_view.dart';
import 'package:provider/provider.dart';

import '../../../tip_page.dart';
import 'import_help_page.dart';

//教务成绩查询默认入口(可在地址栏中自行修改)
const String kDefaultScoreImportUrl =
    "https://jwxt.cumt.edu.cn/jwglxt/cjcx/cjcx_cxDgXscj.html?gnmkdm=N305005&layout=default";

class ImportScorePage extends StatefulWidget {
  @override
  _ImportScorePageState createState() => _ImportScorePageState();
}

class _ImportScorePageState extends State<ImportScorePage> {
  InAppWebViewController _controller;
  ThemeProvider themeProvider;
  double progress = 0.0;
  bool loadingWeb = true;
  bool loading = false;

  List<Map<String,dynamic>> result = [];

  TextEditingController _urlController;
  FocusNode _urlFocus = new FocusNode();

  @override
  void initState() {
    super.initState();
    _urlController =
        new TextEditingController(text: Prefs.importScoreUrl ?? kDefaultScoreImportUrl);
    init();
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
  init()async{
    if(!await Cumt.checkConnect()){
      toTipPage();
    }
  }

  _showDetail()async{
    if(result==null||result.isEmpty){
      showToast('列表为空');
      return;
    }
    var temp = await showFlyModalBottomSheet(
      context: context,
      isScrollControlled: false,
      backgroundColor: Theme.of(context).cardColor.withOpacity(1),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10)),
      builder: (BuildContext context) {
        return ScoreTempListView(list:result);
      },
    );
    if(temp==null) return;
    result = temp;
    setState(() {

    });
  }
  _add()async{
    var html = await _controller.getHtml();
    var res = CumtFormat.parseScoreAll(html);
    if(res==null) return;
    result.addAll(res);
    setState(() {

    });
  }
  _ok(){
    if(result==null||result.isEmpty){
      showToast('列表为空');
      return;
    }
    result.sort((a, b) => a['courseName'].compareTo(b['courseName']));
    Navigator.of(context).pop(result);
  }
  @override
  Widget build(BuildContext context) {
    themeProvider = Provider.of<ThemeProvider>(context);
    return Scaffold(
      appBar: FlyAppBar(context,loadingWeb?"从教务获取成绩(加载中……)":"矿大教务",
          actions: [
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
                  initialUrlRequest: URLRequest(url: Uri.parse(Prefs.importScoreUrl ?? kDefaultScoreImportUrl)),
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
                      Prefs.importScoreUrl = url.toString();
                      if(!_urlFocus.hasFocus) _urlController.text = url.toString();
                    }
                  },
                  onProgressChanged: (controller,process){
                    setState(() {
                      progress = process/100.0;
                    });
                  },
                ),
                _bottomBar(),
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
                        child: FlyText.main40('矿小姬Tip：登录后，逐一提取每页成绩，最后点对勾即可',color: Colors.white,maxLine: 10,),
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
  Widget _bottomBar(){
    Color textColor = Theme.of(context).brightness==Brightness.light?themeProvider.colorMain:Colors.white;
    return Positioned(
      width: MediaQuery.of(context).size.width,
      bottom: 0,
      child: FlyContainer(
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(borderRadiusValue),
            color: Theme.of(context)
                .cardColor
                .withOpacity(0.9),
            boxShadow: [
              boxShadowMain
            ]),
        margin: EdgeInsets.fromLTRB(10, 10, 10, MediaQuery.of(context).padding.bottom),
        padding: EdgeInsets.fromLTRB(10,10, 10, 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            InkWell(
              onTap: ()=>_showDetail(),
              child: Badge(
                padding: EdgeInsets.all(3),
                elevation: 1,
                badgeContent: Text(result.length.toString(),style: TextStyle(color: Colors.white),),
                child: Icon(Icons.list,size: 35,color: textColor,),
              ),
            ),
            Center(
              child: InkWell(
                onTap: ()=>_add(),
                child: Container(
                  padding: EdgeInsets.fromLTRB(30, 10, 30, 10),
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(100),
                      color: textColor.withOpacity(0.1),
                      boxShadow: [
                        boxShadowMain
                      ]
                  ),
                  child: FlyText.title45('提取本页成绩',fontWeight: FontWeight.bold,color: textColor,),
                ),
              ),
            ),
            InkWell(
              onTap: ()=>_ok(),
              child: Icon(Icons.check,size: 30,color: textColor,),
            ),
          ],
        ),
      ),
    );
  }
}



