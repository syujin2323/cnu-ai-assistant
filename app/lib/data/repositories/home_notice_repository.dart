// 02 홈 알림 카드 저장소(`home_notices` 표). docs/decisions.md 2026-12-03 '실행 결과를 다섯 가지로 받고 LMS 변화와
// 일정 겹침을 02 홈 카드로 알린다'.
//
// 카드는 재계산이 만들고(`PlanApplyRepository.apply`), 화면은 열린 카드를 읽어 하나를 보이며(`domain/home_notice_card.dart`)
// 답하거나 닫으면 [resolve]한다. 폰 DB를 읽거나 쓰지 못하면 [StorageError]를 담은 [Err]다.

import 'package:cnu_ai_assistant/data/db/database.dart';
import 'package:cnu_ai_assistant/data/repositories/guard_storage.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/models/home_notice.dart';
import 'package:drift/drift.dart';

/// 02 홈 알림 카드 저장소.
class HomeNoticeRepository {
  HomeNoticeRepository(this._db);

  final AppDatabase _db;

  /// 닫지 않은 카드(만든 순서)를 지금 읽고 바뀔 때마다 다시 읽는다.
  Stream<List<HomeNotice>> watchOpen() => _open().watch();

  /// [watchOpen]과 같은 목록을 한 번 읽는다.
  Future<Result<List<HomeNotice>>> readOpen() =>
      guardStorage('homeNotices.readOpen', _open().get);

  /// 카드를 닫는다(답했거나 [확인]·[그대로 두기]). 없거나 이미 닫았으면 false다. 되돌리기 기록은 남기지 않는다(답의
  /// 쓰기는 그 동작의 저장소가 기록함).
  Future<Result<bool>> resolve(int id, {required DateTime now}) =>
      guardStorage('homeNotices.resolve', () async {
        final count =
            await (_db.update(_db.homeNotices)
                  ..where((n) => n.id.equals(id) & n.resolvedAt.isNull()))
                .write(HomeNoticesCompanion(resolvedAt: Value(now)));
        return count > 0;
      });

  SimpleSelectStatement<$HomeNoticesTable, HomeNotice> _open() =>
      _db.select(_db.homeNotices)
        ..where((n) => n.resolvedAt.isNull())
        ..orderBy([(n) => OrderingTerm(expression: n.id)]);
}
