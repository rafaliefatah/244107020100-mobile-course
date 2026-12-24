import '../../../../core/failures/failure.dart';

abstract class AiAssistantRepository {
  Future<({String? answer, Failure? failure})> ask({
    required String question,
    required String systemPrompt,
  });
}
