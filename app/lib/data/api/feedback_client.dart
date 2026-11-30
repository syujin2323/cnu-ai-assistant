import 'package:cnu_ai_assistant/data/api/server_api.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/feedback.dart';
import 'package:cnu_ai_assistant/domain/models/value_codec.dart';

class FeedbackClient {
  FeedbackClient(this._api);

  static const String path = '/v1/feedback';

  final ServerApi _api;

  Future<Result<void>> send(
    FeedbackDraft draft, {
    required String appVersion,
    required FeedbackPlatform platform,
  }) async {
    final body = {
      'id': draft.id,
      'category': switch (draft.category) {
        final category? => snakeName(category),
        null => null,
      },
      'text': draft.trimmedText,
      'appVersion': appVersion,
      'platform': snakeName(platform),
    };
    return switch (await _api.postJson(path, body)) {
      Ok() => const Ok(null),
      Err(:final error) => Err(error),
    };
  }
}
