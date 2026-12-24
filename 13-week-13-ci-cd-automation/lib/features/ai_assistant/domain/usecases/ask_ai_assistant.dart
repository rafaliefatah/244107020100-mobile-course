import '../../../../core/failures/failure.dart';
import '../repositories/ai_assistant_repository.dart';

class AskAiAssistant {
  const AskAiAssistant(this._repository);

  static const maxQuestionLength = 500;
  static const systemPrompt =
      'Kamu asisten kampus ramah. Jawab dalam Bahasa Indonesia, maksimal 2 '
      'kalimat. Jangan meminta atau mengulang data pribadi.';
  static const personalDataMarker = '[DATA_PRIBADI]';

  final AiAssistantRepository _repository;

  Future<({String? answer, Failure? failure})> call(String rawQuestion) async {
    final question = rawQuestion.trim();
    if (question.isEmpty) {
      return (
        answer: null,
        failure: const LocalFailure('Pertanyaan tidak boleh kosong.'),
      );
    }
    if (question.length > maxQuestionLength) {
      return (
        answer: null,
        failure: const LocalFailure('Pertanyaan maksimal 500 karakter.'),
      );
    }
    return _repository.ask(
      question: sanitize(question),
      systemPrompt: systemPrompt,
    );
  }

  static String sanitize(String input) {
    var result = input;
    result = result.replaceAllMapped(
      RegExp(r'\b\d{16}\b'),
      (_) => personalDataMarker,
    );
    result = result.replaceAllMapped(
      RegExp(r'(?:\+62|0)8\d{8,13}\b'),
      (_) => personalDataMarker,
    );
    result = result.replaceAllMapped(
      RegExp(r'\b[\w.+-]+@[\w-]+\.[\w.-]+\b'),
      (_) => personalDataMarker,
    );
    return result;
  }
}
