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
import 'package:flying_kxz/pages/navigator_page_child/goal/goal_data.dart';
import 'package:provider/provider.dart';

///添加/编辑目标弹窗
///传入goal为编辑模式，否则为添加模式
class GoalAddView extends StatefulWidget {
  final GoalData goal;
  GoalAddView({this.goal});
  @override
  _GoalAddViewState createState() => _GoalAddViewState();
}

class _GoalAddViewState extends State<GoalAddView> {
  TextEditingController titleController = new TextEditingController();
  ThemeProvider themeProvider;
  int type;//目标类型
  String category;//分类
  DateTime deadline;//截止日期(学期目标可自定义)
  bool get isEdit => widget.goal != null;

  @override
  void initState() {
    super.initState();
    if (isEdit) {
      titleController.text = widget.goal.title;
      type = widget.goal.type;
      category = widget.goal.category;
      deadline = widget.goal.deadline;
    } else {
      type = 0;
      category = GoalData.categoryNames[0];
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
          title: isEdit ? "编辑目标" : "添加目标",
          onDetermine: () => determineFunc(),
          child: SingleChildScrollView(
            physics: BouncingScrollPhysics(),
            child: Wrap(
              runSpacing: spaceCardMarginBigTB * 1.5,
              children: [
                inputBar('目标内容', titleController),
                selectBar('类型',
                    child: pills(GoalData.typeFullNames, type,
                        (index) => setState(() {
                              type = index;
                              //切换类型后重置为该类型的默认截止日期
                              deadline = null;
                            }))),
                selectBar('分类',
                    child: categoryPills()),
                dateSelectBar(),
                Divider(
                  height: 0,
                ),
                Center(
                  child: FlyText.miniTip30('Tip：日/周/月目标的截止时间自动计算，学期目标可自定义'),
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

  //分类胶囊按钮组
  Widget categoryPills() {
    List<String> names = GoalData.categoryNames;
    return Wrap(
      spacing: spaceCardMarginRL / 2,
      runSpacing: spaceCardMarginRL / 2,
      children: [
        for (int i = 0; i < names.length; i++)
          FlyChip(
              label: names[i],
              selected: category == names[i],
              onTap: () => setState(() => category = names[i]))
      ],
    );
  }

  //截止日期(仅学期目标可自定义)
  Widget dateSelectBar() {
    if (type != 3) return Container();
    return InkWell(
      onTap: () => _showDataPicker(),
      child: Padding(
        padding: EdgeInsets.all(spaceCardMarginRL),
        child: Row(
          children: [
            FlyText.title45('截止日期'),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  deadline == null
                      ? FlyText.mainTip40('未选择')
                      : FlyText.main40("${deadline.year}-${deadline.month}-${deadline.day}"),
                  Icon(Icons.keyboard_arrow_right_rounded,)
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget deleteButton() {
    if (!isEdit) return Container();
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: spaceCardMarginRL * 2,
      runSpacing: spaceCardPaddingTB / 2,
      children: [
        if (!widget.goal.done)
          FlatButton(
            onPressed: () {
              widget.goal.archived = !widget.goal.archived;
              GoalData.saveAll(Global.goalList);
              showToast(widget.goal.archived ? '已归档' : '已取消归档');
              Navigator.pop(context);
            },
            child: FlyText.main40(
                widget.goal.archived ? '取消归档' : '归档此目标',
                color: themeProvider.colorNavText.withOpacity(0.6)),
          ),
        if (!widget.goal.done)
          FlatButton(
            onPressed: () => deleteFunc(),
            child: FlyText.main40('删除此目标', color: Colors.redAccent),
          ),
      ],
    );
  }

  _showDataPicker() async {
    Locale myLocale = Localizations.localeOf(context);
    DateTime date = await showDatePicker(
        context: context,
        initialDate: deadline ?? DateTime.now(),
        firstDate: DateTime(DateTime.now().year - 1),
        lastDate: DateTime(2100),
        locale: myLocale);
    if (date == null) return;
    setState(() {
      deadline = date;
    });
  }

  void determineFunc() {
    if (titleController.text.isEmpty) {
      showToast('请填写目标内容~');
      return;
    }
    DateTime newDeadline =
        deadline ?? GoalData(type: type).deadline;
    if (type == 3 && deadline == null) {
      newDeadline = DateTime(newDeadline.year, newDeadline.month,
          newDeadline.day, 23, 59);
    }
    if (isEdit) {
      widget.goal.title = titleController.text;
      widget.goal.type = type;
      widget.goal.category = category;
      widget.goal.deadline = newDeadline;
      sendInfo('目标', '编辑了目标:' + titleController.text);
    } else {
      var newGoal = GoalData(
          title: titleController.text,
          type: type,
          category: category,
          deadline: newDeadline);
      Global.goalList.add(newGoal);
      sendInfo('目标', '添加了目标:' + titleController.text);
    }
    GoalData.saveAll(Global.goalList);
    Navigator.pop(context);
  }

  void deleteFunc() async {
    bool confirm = await showDialog(
        context: context,
        builder: (context) => AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(10))),
              content: FlyText.main40('确定删除此目标？'),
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
    Global.goalList.remove(widget.goal);
    GoalData.saveAll(Global.goalList);
    sendInfo('目标', '删除了目标:' + widget.goal.title);
    Navigator.pop(context);
  }
}
