import 'dart:math';

import 'package:cnu_ai_assistant/app/logging.dart';
import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/app/update_required.dart';
import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/feedback.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter_riverpod/flutter_riverpod.dart';

FeedbackPlatform? resolveFeedbackPlatform(TargetPlatform platform) =>
    switch (platform) {
      TargetPlatform.android => FeedbackPlatform.android,
      TargetPlatform.iOS => FeedbackPlatform.ios,
      _ => null,
    };

final feedbackPlatformProvider = Provider<FeedbackPlatform?>(
  (ref) => resolveFeedbackPlatform(defaultTargetPlatform),
);

enum FeedbackSendStatus { idle, sending, sent, failed }

class FeedbackFormState {
  const FeedbackFormState({
    required this.draft,
    this.status = FeedbackSendStatus.idle,
    this.idMayBeStored = false,
    this.limitReachedOn,
  });

  final FeedbackDraft draft;
  final FeedbackSendStatus status;

  /// 응답을 받지 못한 채 이 id로 보낸 적이 있어 서버에 이미 저장됐을 수 있다. 글을 고치면 새 id를 쓴다.
  final bool idMayBeStored;

  /// 429를 받은 한국 달력 날짜. 횟수는 서버만 세므로 앱을 다시 켜면 다음 전송의 429로 다시 안다.
  final String? limitReachedOn;

  FeedbackFormState copyWith({
    FeedbackDraft? draft,
    FeedbackSendStatus? status,
    bool? idMayBeStored,
    String? limitReachedOn,
  }) => FeedbackFormState(
    draft: draft ?? this.draft,
    status: status ?? this.status,
    idMayBeStored: idMayBeStored ?? this.idMayBeStored,
    limitReachedOn: limitReachedOn ?? this.limitReachedOn,
  );
}

bool isFeedbackLimitReached(FeedbackFormState form, DateTime now) =>
    form.limitReachedOn == isoDate(now);

class FeedbackController extends Notifier<FeedbackFormState> {
  final Random _random = Random.secure();

  @override
  FeedbackFormState build() => FeedbackFormState(
    draft: FeedbackDraft.initial(createFeedbackId(_random)),
  );

  void editText(String text) => _edit(state.draft.replaceText(text));

  void toggleCategory(FeedbackCategory category) => _edit(
    state.draft.replaceCategory(
      state.draft.category == category ? null : category,
    ),
  );

  void resetStatus() {
    if (state.status == FeedbackSendStatus.sending) return;
    state = state.copyWith(status: FeedbackSendStatus.idle);
  }

  Future<FeedbackSendStatus> send() async {
    final now = ref.read(clockProvider).now();
    final platform = ref.read(feedbackPlatformProvider);
    if (state.status == FeedbackSendStatus.sending ||
        !state.draft.isSendable ||
        isFeedbackLimitReached(state, now)) {
      return state.status;
    }
    if (platform == null) {
      state = state.copyWith(status: FeedbackSendStatus.failed);
      return FeedbackSendStatus.failed;
    }
    final draft = state.draft;
    state = state.copyWith(status: FeedbackSendStatus.sending);
    final version = await ref.read(appVersionProvider.future) ?? '0.0.0';
    if (!_isSending(draft)) return FeedbackSendStatus.failed;
    final result = await ref
        .read(feedbackClientProvider)
        .send(draft, appVersion: version, platform: platform);
    if (!_isSending(draft)) return FeedbackSendStatus.failed;
    return switch (result) {
      Ok() => _succeed(),
      Err(error: ApiError(status: 429)) => _recordLimit(isoDate(now)),
      Err(:final error) => _fail(error),
    };
  }

  bool _isSending(FeedbackDraft draft) =>
      ref.mounted &&
      state.status == FeedbackSendStatus.sending &&
      state.draft.id == draft.id;

  void _edit(FeedbackDraft draft) {
    if (state.status == FeedbackSendStatus.sending) return;
    state = FeedbackFormState(
      draft: state.idMayBeStored
          ? draft.replaceId(createFeedbackId(_random))
          : draft,
      limitReachedOn: state.limitReachedOn,
    );
  }

  FeedbackSendStatus _succeed() {
    appLog('feedback_sent', area: 'feedback');
    state = FeedbackFormState(
      draft: FeedbackDraft.initial(createFeedbackId(_random)),
      status: FeedbackSendStatus.sent,
      limitReachedOn: state.limitReachedOn,
    );
    return FeedbackSendStatus.sent;
  }

  FeedbackSendStatus _recordLimit(String today) {
    appLog('feedback_limit_reached', area: 'feedback');
    state = state.copyWith(
      status: FeedbackSendStatus.idle,
      limitReachedOn: today,
    );
    return FeedbackSendStatus.idle;
  }

  FeedbackSendStatus _fail(AppError error) {
    appLog('feedback_send_failed', area: 'feedback', data: errorLogData(error));
    state = state.copyWith(
      status: FeedbackSendStatus.failed,
      idMayBeStored:
          state.idMayBeStored || (error is ApiError && error.status == null),
    );
    return FeedbackSendStatus.failed;
  }
}

final feedbackControllerProvider =
    NotifierProvider<FeedbackController, FeedbackFormState>(
      FeedbackController.new,
    );
