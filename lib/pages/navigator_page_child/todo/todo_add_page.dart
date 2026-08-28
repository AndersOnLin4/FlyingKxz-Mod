// Copyright (c) 2026 AndersOnLin4-Design. Licensed under the MIT License.
// See LICENSE-MIT in the repository root for details.

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flying_kxz/flying_ui_kit/Text/text.dart';
import 'package:flying_kxz/flying_ui_kit/Theme/theme.dart';
import 'package:flying_kxz/flying_ui_kit/bottom_sheet.dart';
import 'package:flying_kxz/flying_ui_kit/config.dart';
import 'package:flying_kxz/flying_ui_kit/toast.dart';
import 'package:flying_kxz/flying_ui_kit/fly_chip.dart';
import 'package:flying_kxz/Model/global.dart';
import 'package:flying_kxz/pages/navigator_page.dart';
import 'package:flying_kxz/pages/navigator_page_child/todo/todo_data.dart';
import 'package:flying_kxz/pages/navigator_page_child/todo/todo_notify.dart';
import 'package:provider/provider.dart';

///添加/编辑待办弹窗
///传入todo为编辑模式；templateMap用于从模板快速新建
class TodoAddView extends StatefulWidget {
  final TodoData todo;
  final Map<String, dynamic> template;
  TodoAddView({this.todo, this.template});
  @override
  _TodoAddViewState createState() => _TodoAddViewState();
}

class _TodoAddViewState extends State<TodoAddView> {
  TextEditingController titleController = new TextEditingController();
  ThemeProvider themeProvider;
  int priority;//等级
  int repeatType;//周期类型
  DateTime remindTime;//提醒时间
  DateTime deadline;//截止时间
  int goalId;//关联目标
  bool saveAsTemplate = false;
  bool get isEdit => widget.todo != null;

  @override
  void initState() {
    super.initState();
    if (isEdit) {
      titleController.text = widget.todo.title;
      priority = widget.todo.priority;
      repeatType = widget.todo.repeatType;
      remindTime = widget.todo.remindTime;
      deadline = widget.todo.deadline;
      goalId = widget.todo.goalId;
} else if (widget.template != null) {
      //模板快速新建
      titleController.text = (widget.template['title'] ?? '').toString();
      priority = widget.template['priority'] ?? 0;
      repeatType = widget.template['repeatType'] ?? 0;
      goalId = widget.template['goalId'];
      try {
        deadline = widget.template['deadline'] == null
            ? null
            : DateTime.parse(widget.template['deadline'].toString());
        remindTime = widget.template['remindTime'] == null
            ? null
            : DateTime.parse(widget.template['remindTime'].toString());
      } catch (e) {}
    } else {
      priority = 0;
      repeatType = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    themeProvider = Provider.of<ThemeProvider>(context);
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () {
        FocusScope.of(context).requestFocus(FocusNode());
      },
      child: FlyBottomSheetScaffold(context,
          onCancel: () => Navigator.pop(context),
          title: isEdit ? "编辑待办" : "添加待办",
          onDetermine: () => determineFunc(),
          child: SingleChildScrollView(
            physics: BouncingScrollPhysics(),
            child: Wrap(
              runSpacing: spaceCardMarginBigTB * 1.5,
              children: [
                inputBar('待办内容', titleController),
                selectBar('等级',
                    child: pills(TodoData.priorityNames, priority,
                        (index) => setState(() => priority = index))),
selectBar('重复提醒',
                    child: pills(TodoData.repeatNames, repeatType,
                        (index) => setState(() => repeatType = index))),
                timeSelectBar('截止时间', deadline, () async {
                  var result = await _pickDateTime(deadline);
                  if (result != null) setState(() => deadline = result);
                }, onClear: deadline == null
                    ? null
                    : () => setState(() => deadline = null)),
                timeSelectBar('提醒时间', remindTime, () async {
                  var result = await _pickDateTime(remindTime);
                  if (result != null) setState(() => remindTime = result);
                }, onClear: remindTime == null
                    ? null
                    : () => setState(() => remindTime = null)),
                Divider(
                  height: 0,
                ),
                //保存为模板(仅新建时)
                isEdit
                    ? Container()
                    : InkWell(
                        onTap: () =>
                            setState(() => saveAsTemplate = !saveAsTemplate),
                        child: Padding(
                          padding: EdgeInsets.all(spaceCardMarginRL),
                          child: Row(
                            children: [
                              Icon(
                                saveAsTemplate
                                    ? Icons.bookmark
                                    : Icons.bookmark_border,
                                size: fontSizeMain40 * 1.1,
                                color: themeProvider.colorMain,
                              ),
                              SizedBox(width: spaceCardPaddingTB / 2,),
                              FlyText.main35('保存为模板，方便下次快速新建',
                                  color:
                                      themeProvider.colorNavText.withOpacity(0.7)),
                            ],
                          ),
                        ),
                      ),
Center(
                  child: FlyText.miniTip30(
                      'Tip：周期待办完成后显示"今天/本周/本月已完成"，下个周期自动恢复'),
                ),
                deleteButton()
              ],
            ),
          )),
    );
  }

Widget inputBar(String hintText, TextEditingController controller,
      {bool autofocus = false}) {
    return Container(
      padding: EdgeInsets.fromLTRB(spaceCardPaddingRL, 0, spaceCardPaddingRL, 0),
      decoration: BoxDecoration(
          color: Theme.of(context).disabledColor,
          borderRadius: BorderRadius.circular(borderRadiusValue)),
      child: TextFormField(
        autofocus: autofocus,
        style: TextStyle(
          fontSize: fontSizeTitle45,
        ),
        controller: controller,
        decoration: InputDecoration(
          hintStyle: TextStyle(
            fontSize: fontSizeTitle45,
          ),
          border: InputBorder.none,
          hintText: hintText,
        ),
      ),
    );
  }

  Widget selectBar(String title, {Widget child}) {
    return Padding(
      padding: EdgeInsets.all(spaceCardMarginRL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FlyText.title45(title),
          SizedBox(height: spaceCardPaddingTB,),
          child ?? Container(),
        ],
      ),
    );
  }

  //选择胶囊按钮组(自适应配色)
  Widget pills(List<String> names, int selected, ValueChanged<int> onTap) {
    return FlyChipGroup(names: names, selected: selected, onTap: onTap);
  }

  Widget timeSelectBar(String title, DateTime dateTime, VoidCallback onTap,
      {VoidCallback onClear}) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.all(spaceCardMarginRL),
        child: Row(
          children: [
            FlyText.title45(title),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  dateTime == null
                      ? FlyText.mainTip40('未选择')
                      : FlyText.main40(_formatDateTime(dateTime)),
                  Icon(Icons.keyboard_arrow_right_rounded,)
                ],
              ),
            ),
            onClear == null
                ? Container()
                : GestureDetector(
                    onTap: onClear,
                    child: Container(
                      padding: EdgeInsets.fromLTRB(spaceCardPaddingTB / 2, 0,
                          spaceCardPaddingTB / 2, 0),
                      child: FlyText.mini30('清除',
                          color: themeProvider.colorNavText.withOpacity(0.4)),
                    ),
                  )
          ],
        ),
      ),
    );
  }

  Widget deleteButton() {
    if (!isEdit || widget.todo.done) return Container();
    return Center(
      child: FlatButton(
        onPressed: () => deleteFunc(),
        child: FlyText.main40('删除此待办', color: Colors.redAccent),
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    String two(int num) => num < 10 ? '0' + num.toString() : num.toString();
    return '${dateTime.month}-${two(dateTime.day)} ${two(dateTime.hour)}:${two(dateTime.minute)}';
  }

//透明磨砂主题(日期/时间选择器)：跟随明暗模式
  //注意：自定义背景下 colorNavText 为白色但主题仍为浅色，必须用darkMode判定保证对比度
  ThemeData _pickerTheme(BuildContext ctx) {
    var t = Theme.of(ctx);
    bool dark = themeProvider.darkMode;
    Color bg = dark
        ? Color(0xFF26262E).withOpacity(0.96)
        : Colors.white.withOpacity(0.94);
    Color text = dark ? Colors.white : Colors.black87;
    return t.copyWith(
      colorScheme: t.colorScheme.copyWith(
        primary: themeProvider.colorMain,
        onPrimary: Colors.white,
        surface: bg,
        onSurface: text,
        onSurfaceVariant: text.withOpacity(0.6),
      ),
      dialogBackgroundColor: bg,
      dialogTheme: DialogTheme(
          backgroundColor: bg,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(borderRadiusValue))),
      textTheme: t.textTheme.apply(bodyColor: text, displayColor: text),
      dividerColor: text.withOpacity(0.12),
      splashColor: themeProvider.colorMain.withOpacity(0.1),
    );
  }

  Future<DateTime> _pickDateTime(DateTime initial) async {
    DateTime now = DateTime.now();
    DateTime initDate = initial ?? now;
    Locale myLocale = Localizations.localeOf(context);
    DateTime date = await showDatePicker(
        context: context,
        initialDate: initDate.isBefore(now) ? now : initDate,
        firstDate: DateTime(now.year - 1),
        lastDate: DateTime(2100),
        locale: myLocale,
        builder: (ctx, child) =>
            Theme(data: _pickerTheme(ctx), child: child));
    if (date == null) return null;
    TimeOfDay time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: initDate.hour, minute: initDate.minute),
        builder: (ctx, child) =>
            Theme(data: _pickerTheme(ctx), child: child));
    if (time == null) return DateTime(date.year, date.month, date.day);
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  void determineFunc() {
    if (titleController.text.isEmpty) {
      showToast('请填写待办内容~');
      return;
    }
    if (isEdit) {
      widget.todo.title = titleController.text;
      widget.todo.priority = priority;
      widget.todo.repeatType = repeatType;
      widget.todo.remindTime = remindTime;
      widget.todo.deadline = deadline;
      widget.todo.goalId = goalId;
      widget.todo.reminded = false;
      sendInfo('待办', '编辑了待办:' + titleController.text);
    } else {
      var newTodo = TodoData(
          title: titleController.text,
          priority: priority,
          repeatType: repeatType,
          remindTime: remindTime,
          deadline: deadline,
          goalId: goalId);
      Global.todoList.add(newTodo);
      if (saveAsTemplate) {
        TodoData.saveTemplate(newTodo);
        showToast('已保存为模板');
      }
      sendInfo('待办', '添加了待办:' + titleController.text);
    }
    TodoData.saveAll(Global.todoList);
    TodoNotify.rescheduleAll();
    Navigator.pop(context);
  }

  void deleteFunc() async {
    bool confirm = await showDialog(
        context: context,
        builder: (context) => AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(10))),
              content: FlyText.main40('确定删除此待办？'),
              actions: <Widget>[
                FlatButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: FlyText.main40('确定', color: Colors.redAccent),
                ),
                FlatButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: FlyText.mainTip40('取消'),
                ),
              ],
            ));
    if (confirm != true) return;
    Global.todoList.remove(widget.todo);
    TodoData.saveAll(Global.todoList);
    TodoNotify.rescheduleAll();
    sendInfo('待办', '删除了待办:' + widget.todo.title);
    Navigator.pop(context);
  }
}
