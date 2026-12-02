// 우선도. docs/decisions.md 2026-12-03 '우선도와 실행 가능 검사를 두고 여유분과 마감 12시간 전은 자동 배치가 넘지
// 않는다'.
//
// 우선도 = 0.55 × 데드라인 + 0.3 × 중요도 + 0.15 × 난이도. 데드라인 점수는 여유 시간 s가 0 이하면 1이고 그 밖에는
// 1 ÷ (1 + s ÷ 12시간)이다. 여유 시간(마감 12시간 전까지의 가용 시간 − 마감이 같거나 이른 할 일들의 아직 놓지 않은
// 양)은 배치 엔진(`plan_range.dart`)이 그날들의 빈 시간과 하루 한도로 센다. 우선도는 먼저 놓을 순서만 정하고, 마감을
// 지키는 것은 엔진의 실행 가능 검사가 맡는다.

import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/task_levels.dart';

/// 여유 시간 [slackMin](분)의 데드라인 점수(0–1).
double deadlineScore(int slackMin) =>
    slackMin <= 0 ? 1.0 : 1 / (1 + slackMin / 60 / Defaults.deadlineScaleHours);

/// 우선도(0–1). 난이도가 없는 할 일(영상)은 난이도 항이 0이다.
double priorityOf({required int slackMin, required TaskLevels levels}) {
  final difficulty = levels.difficulty;
  return Defaults.priorityDeadlineWeight * deadlineScore(slackMin) +
      Defaults.priorityImportanceWeight * levelWeight(levels.importance) +
      (difficulty == null
          ? 0
          : Defaults.priorityDifficultyWeight * levelWeight(difficulty));
}
