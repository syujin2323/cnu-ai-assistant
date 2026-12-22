// 조기 완료 추천으로 비운 쉬는 시간(`rest_marks` 표)의 읽기. 쓰기는 `PlanBlockRepository.takeRecommendation`이고, 그날이
// 끝난 행은 재계산이 지운다(`PlanApplyRepository.apply`). 폰 DB를 읽지 못하면 [StorageError]를 담은 [Err]다.

import 'package:cnu_ai_assistant/data/db/database.dart';
import 'package:cnu_ai_assistant/data/repositories/guard_storage.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/models/rest_mark.dart';

/// 쉬는 시간 저장소.
class RestMarkRepository {
  RestMarkRepository(this._db);

  final AppDatabase _db;

  /// 모든 쉬는 시간을 읽는다(재계산이 자동 배치에서 뺌).
  Future<Result<List<RestMark>>> read() =>
      guardStorage('restMarks.read', _db.select(_db.restMarks).get);
}
