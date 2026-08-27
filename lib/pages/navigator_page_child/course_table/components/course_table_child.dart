// Modified by AndersOnLin4-Design (andersonlin1107@gmail.com | https://github.com/AndersOnLin4)
// 基于矿小助开源版(FlyingKxz, Apache-2.0)二次开发，非官方版本
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/screenutil.dart';
import 'package:flying_kxz/flying_ui_kit/Text/text.dart';
import 'package:flying_kxz/flying_ui_kit/Theme/theme.dart';
import 'package:flying_kxz/flying_ui_kit/config.dart';
import 'package:flying_kxz/flying_ui_kit/toast.dart';
import 'package:flying_kxz/Model/global.dart';
import 'package:flying_kxz/pages/navigator_page.dart';
import 'package:flying_kxz/pages/navigator_page_child/course_table/utils/course_color.dart';
import 'package:flying_kxz/pages/navigator_page_child/course_table/utils/course_data.dart';
import 'package:flying_kxz/pages/navigator_page_child/course_table/utils/course_provider.dart';
import 'package:flying_kxz/pages/navigator_page_child/todo/todo_data.dart';
import 'package:flying_kxz/pages/navigator_page_child/todo/todo_notify.dart';
import 'package:provider/provider.dart';

class CourseTableChild extends StatefulWidget {
  final List<CourseData> courseList;//本周的课程数据
  final double height;
  final double width;
  CourseTableChild(this.courseList,this.width,this.height);
  @override
  _CourseTableChildState createState() => _CourseTableChildState();
}

class _CourseTableChildState extends State<CourseTableChild> {
  double unitHeight;
  double unitWidth;
  List<Widget> cards = [];
  @override
  Widget build(BuildContext context) {
    _init();
    return Stack(
      children: cards,
    );
  }
  void _init(){
    cards.clear();
    this.unitHeight = widget.height/10.0;
    this.unitWidth = widget.width/7.0;
    for(var course in widget.courseList){
      List<CourseData> cardsData = [];
      for(var temp in widget.courseList){
        if(temp.lessonNum==course.lessonNum&&temp.weekNum==course.weekNum){
          cardsData.add(temp);
        }
      }
      cards.add(CourseCard(course, unitHeight, unitWidth,cardsData));
    }
  }


}


class CourseCard extends StatefulWidget {
  final CourseData courseData;
  final double unitHeight;
  final double unitWidth;
  final List<CourseData> clickData;
  CourseCard(this.courseData,this.unitHeight,this.unitWidth, this.clickData);

  @override
  _CourseCardState createState() => _CourseCardState();
}

class _CourseCardState extends State<CourseCard> {
  CourseProvider courseProvider;
  ThemeProvider themeProvider;
  Color cardColor;
  bool isRepeat;
  @override
  Widget build(BuildContext context) {
    courseProvider = Provider.of<CourseProvider>(context);
    themeProvider = Provider.of<ThemeProvider>(context);
    cardColor = CourseColor.fromStr(widget.courseData.title.toString());
    isRepeat = false;
    if(widget.clickData.length!=1){
      isRepeat = true;
      cardColor = Colors.grey;
    }
    if(widget.courseData!=null){
      return _buildCard();
    }else{
      return Container();
    }
  }



  EdgeInsets cardMargin()=>EdgeInsets.all(widget.unitWidth/40);
  EdgeInsets cardPadding()=>EdgeInsets.all(widget.unitWidth/35);
  //长按课程 → 快捷生成课程相关待办(默认今晚21:00截止)
  void _generateTodo(CourseData course){
    TextEditingController titleController = new TextEditingController();
    titleController.text = course.title + ' ';
    DateTime deadline =
        DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day, 21, 0);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(borderRadiusValue))),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FlyText.main40('生成课程待办', fontWeight: FontWeight.w600),
            SizedBox(height: fontSizeMini38,),
            TextField(
              autofocus: true,
              controller: titleController,
              style: TextStyle(fontSize: fontSizeMain40),
              decoration: InputDecoration(
                  isDense: true,
                  hintText: '如：${course.title} 写报告',
                  hintStyle: TextStyle(fontSize: fontSizeMain40)),
            ),
            SizedBox(height: fontSizeMini38 / 2,),
            FlyText.miniTip30('默认今晚 21:00 截止，可在待办页修改'),
          ],
        ),
        actions: [
          FlatButton(
            onPressed: () => Navigator.pop(context),
            child: FlyText.mainTip40('取消'),
          ),
          FlatButton(
            onPressed: () {
              String title = titleController.text.trim();
              if (title.isEmpty) {
                showToast('先填写待办内容');
                return;
              }
              var newTodo = TodoData(title: title, deadline: deadline);
              Global.todoList.add(newTodo);
              TodoData.saveAll(Global.todoList);
              TodoNotify.rescheduleAll();
              sendInfo('课表', '生成了课程待办:' + title);
              Navigator.pop(context);
              showToast('已创建待办，今晚21:00截止');
            },
            child: FlyText.main40('创建', color: colorMain),
          ),
        ],
      ),
    );
  }

  void _handleClick(){
    List<Widget> children = [];
    for(var clickData in widget.clickData){
      children.add(_buildDialogCard(clickData));
    }
    showFlyDialog(context,
        child: SingleChildScrollView(
          child: Wrap(
            runSpacing: fontSizeMini38,
            children: children,
          ),
        ));
  }
  
  Widget _buildCard(){
    double top = (widget.courseData.lessonNum-1)*widget.unitHeight;
    double left = (widget.courseData.weekNum-1)*widget.unitWidth;
    double height = widget.unitHeight*widget.courseData.durationNum;
    return Positioned(
      top:top,
      left:left,
      child:  InkWell(
        onTap: ()=>_handleClick(),
        onLongPress: isRepeat?null:()=>_generateTodo(widget.courseData),
        child: Container(
          height: isRepeat?widget.unitHeight*2:height,
          width: widget.unitWidth,
          padding: cardMargin(),
          child: Container(
            padding: cardPadding(),
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: cardColor.withOpacity(0.55),
                border: Border.all(
                    color: cardColor.withOpacity(0.35), width: 1),
                boxShadow: [
                  BoxShadow(
                      color: cardColor.withOpacity(0.25),
                      blurRadius: 8,
                      offset: Offset(0, 0))
                ]
            ),
            child: _buildCardInfo(),
          ),
        ),
      ),
    );
  }

  Widget _buildCardInfo(){
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildCardText(isRepeat?"重叠课":widget.courseData.title, fontSizeTip33),
        SizedBox(height: ScreenUtil().setSp(10),),
        _buildCardText(isRepeat?"点击查看":widget.courseData.location, fontSizeTipMini25),
      ],
    );
  }
  //详细信息卡片
  Widget _buildDialogCard(CourseData courseData) {
    Widget rowKbContent(
        String title, String content) {
      return Column(
        children: [
          SizedBox(height: fontSizeMini38 / 2,),
          title=="周次"?SizedBox(height: fontSizeMini38,):Container(),
          Row(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            children: <Widget>[
              FlyText.mainTip35(
                "$title     ",
              ),
              Expanded(
                child: FlyText.main35(content, maxLine: 3),
              )
            ],
          ),

        ],
      );
    }

    return Container(
      padding: EdgeInsets.fromLTRB(
          fontSizeMini38 * 2, 0,
          fontSizeMini38,
          fontSizeMini38),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(
              borderRadiusValue),
          color: Theme.of(context)
              .dialogBackgroundColor),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Column(
            children: [
              SizedBox(height: fontSizeMini38 * 1.5,),
              Row(
                children: [
                  Container(
                    height: fontSizeTitle45,
                    width: fontSizeTitle45 / 4.5,
                    decoration: BoxDecoration(
                        color: CourseColor.fromStr(courseData.title),
                        borderRadius: BorderRadius.circular(100)
                    ),
                  ),
                  SizedBox(
                    width: fontSizeTitle45 * 0.6,
                  ),
                  Expanded(
                    child: FlyText.title45(
                      courseData.title,
                      maxLine: 3,
                    ),
                  ),

                ],
              ),
              Padding(
                padding: EdgeInsets.all(
                    fontSizeTitle45 * 0.8),
                child: Column(
                  children: [
                    courseData.location!=''?rowKbContent('地点', courseData.location):Container(),
                    courseData.teacher!=''?rowKbContent('老师', courseData.teacher):Container(),
                    courseData.remark!=''?rowKbContent('备注', courseData.remark):Container(),
                    courseData.credit!=''?rowKbContent('学分', courseData.credit):Container(),
                    rowKbContent('周次', CourseData.weekListToString(courseData.weekList)),
                    isRepeat?rowKbContent('节次', "${courseData.lessonNum}-${courseData.lessonNum+courseData.durationNum-1}"):Container(),
                  ],
                ),
              )
            ],
          ),),
          Column(
            children: [
              SizedBox(height: fontSizeTip33,),
              IconButton(icon: Icon(Icons.delete_outline_rounded),onPressed: ()=>_delCourse(courseData),)
            ],
          )
        ],
      ),
    );
  }
  void _delCourse(CourseData delCourseData)async{
    if(await _willDel(delCourseData)){
      courseProvider.del(delCourseData);
      Navigator.of(context).pop();
    }

  }
  Future<bool> _willDel(CourseData courseData)async{
    bool result;
    result =  await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(10))),
        content: FlyText.main40('确定删除此课程?'),
        actions: <Widget>[
          FlatButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: FlyText.main40('确定',color: colorMain),),
          FlatButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: FlyText.mainTip40('取消',),
          ),
        ],
      ),
    );
    if(result == null) return false;
    return result;
  }
  Widget _buildCardText(String text,double sp){
    return Text(
      text,
      style: TextStyle(
          fontSize:
          sp,
          color: Colors.white,),
      textAlign: TextAlign.center,
      maxLines: 3,

      overflow: TextOverflow.ellipsis,
    );
  }


}
