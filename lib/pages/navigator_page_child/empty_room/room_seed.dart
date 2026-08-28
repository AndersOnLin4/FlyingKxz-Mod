// Copyright (c) 2026 AndersOnLin4-Design. Licensed under the MIT License.
// See LICENSE-MIT in the repository root for details.

//空教室内置数据灌入(2026-2027-1学期·博区276间·6607条占用)
//幂等：已有数据不覆盖；重置时置空后再次调用即可
import 'package:flutter/services.dart' show rootBundle;
import 'package:flying_kxz/Model/prefs.dart';

import 'room_schedule_data.dart';

///首次启动把内置空教室数据写入 Prefs.roomData(幂等)
Future<void> seedRoomData() async {
  if (Prefs.roomData != null && Prefs.roomData.isNotEmpty) return;
  try {
    final String jsonStr =
        await rootBundle.loadString('assets/data/room_schedule.json');
    Prefs.roomData = jsonStr;
    RoomScheduleData.reload();
  } catch (e) {}
}