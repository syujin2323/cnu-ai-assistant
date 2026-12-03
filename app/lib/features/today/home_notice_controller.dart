// 02 홈 알림 카드. docs/screens.md '02 홈', `domain/home_notice_card.dart`.
//
// 02 홈(`today_screen.dart`)이 [homeNoticesProvider]와 지금의 피드백 카드로 `homeTopCard`를 불러 하나를 그리고
// (`widgets/notice_card.dart`), 버튼(`NoticeAction`)에 맞는 저장소 동작을 부른 뒤(`home_notice_actions.dart`)
// `HomeNoticeRepository.resolve`로 카드를 닫는다.

import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/domain/models/home_notice.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 닫지 않은 02 홈 알림 카드(만든 순서). 카드가 바뀌면 다시 낸다.
final homeNoticesProvider = StreamProvider<List<HomeNotice>>(
  (ref) => ref.watch(homeNoticeRepositoryProvider).watchOpen(),
);
