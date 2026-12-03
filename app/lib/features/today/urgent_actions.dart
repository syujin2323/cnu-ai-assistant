// 02 홈 긴급 과업 재배치안의 [반영]. docs/screens.md '02 홈'의 긴급 과업 재배치안, `urgent_controller.dart`.
//
// 토스트 문구는 디자인 전 임시 문구다.

import 'package:cnu_ai_assistant/app/logging.dart';
import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/design/strings.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/features/today/urgent_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// [반영]의 토스트.
const String urgentAppliedToast = '재배치안을 반영했어요';

/// [반영]: 재배치안을 저장하고 10초 되돌리기 토스트를 띄운다.
Future<void> applyUrgent(WidgetRef ref) async {
  final toast = ref.read(toastControllerProvider.notifier);
  switch (await ref.read(urgentProvider.notifier).apply()) {
    case Ok(value: true):
      toast.show(urgentAppliedToast, undoable: true);
    case Ok():
      break;
    case Err(:final error):
      appLog('urgent_apply_failed', area: 'today', data: errorLogData(error));
      toast.show(AppStrings.saveFailed);
  }
}
