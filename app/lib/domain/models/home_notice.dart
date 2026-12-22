/// 02 홈 알림 카드의 종류(docs/decisions.md 2026-12-03 '실행 결과를 다섯 가지로 받고 LMS 변화와 일정 겹침을 02 홈
/// 카드로 알린다'). [unknown]은 이 앱이 모르는 값(새 버전이 쓴 값)이고 보이지 않는다.
enum HomeNoticeKind {
  /// 확정 블록 위에 일정이 들어와 그 블록을 빼고 제안으로 되돌렸다.
  eventOverlap,

  /// 마감이 앞당겨져 확정 블록이 새 마감 뒤에 있다.
  dueEarlier,

  /// 예상 시간만큼 했는데 할 일이 남았다('다 끝났어요?').
  askDone,

  /// LMS 제출·출석 인정을 확인했다('얼마나 걸렸어요?').
  submitted,

  /// LMS에서 사라져 일정에서 뺐다.
  lmsGone,

  /// 같은 할 일을 세 번 못 했다.
  missedThrice,

  unknown,
}

/// 02 홈 알림 카드 하나. `home_notices` 표의 한 행. 같은 일에는 한 번만 만든다([key]가 고유).
class HomeNotice {
  const HomeNotice({
    required this.id,
    required this.key,
    required this.kind,
    required this.taskId,
    this.blockId,
    this.startAt,
    this.endAt,
    this.title,
    required this.createdAt,
    this.resolvedAt,
  });

  final int id;

  /// 같은 일을 가르는 열쇠('submitted:12', 'overlap:34').
  final String key;
  final HomeNoticeKind kind;

  /// `tasks.id`(외래 키 없음).
  final int taskId;

  /// 그 일과 묶인 블록(`plan_blocks.id`, 있으면). 블록을 지운 뒤에도 남을 수 있다.
  final int? blockId;

  /// 카드에 쓸 블록의 시각(빼거나 옮기기 전).
  final DateTime? startAt;
  final DateTime? endAt;

  /// 카드에 쓸 이름(겹친 일정의 제목).
  final String? title;

  final DateTime createdAt;

  /// 답했거나 닫은 시각. 그 뒤로는 보이지 않는다.
  final DateTime? resolvedAt;
}
