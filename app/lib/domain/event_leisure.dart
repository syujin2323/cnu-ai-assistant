// 일정이 여가인지 정한다. 이번 주 돌아보기의 약속 장이 여가 일정과 겹치는 할 일을 찾을 때 쓴다
// (docs/decisions.md 2026-12-09 '이번 주 돌아보기를 기획 명세 2판대로 넓힌다'의 약속).

import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/models/event.dart';

/// [event]가 여가 일정인지. 사용자가 고른 값([Event.leisure])이 있으면 그 값이고, 고르지 않았으면 제목에
/// [Defaults.leisureKeywords]의 낱말이 하나라도 들어 있을 때 여가다.
///
/// 낱말은 제목에 그대로 들어 있는지만 본다(띄어쓰기를 지우거나 고치지 않음). 낱말이 모두 한글이라 대소문자는
/// 따지지 않는다. '동아리 정기 회의'처럼 낱말이 제목 가운데 있어도 여가다.
bool isLeisure(Event event) =>
    event.leisure ??
    Defaults.leisureKeywords.any((word) => event.title.contains(word));
