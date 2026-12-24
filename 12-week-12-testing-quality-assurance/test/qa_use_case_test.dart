import 'package:flutter_test/flutter_test.dart';

import 'package:campus_notify/core/failures/failure.dart';
import 'package:campus_notify/features/ai_assistant/domain/repositories/ai_assistant_repository.dart';
import 'package:campus_notify/features/ai_assistant/domain/usecases/ask_ai_assistant.dart';

class FakeAiAssistantRepository implements AiAssistantRepository {
  FakeAiAssistantRepository({
    this.answer = 'Jadwal kuliah Senin dimulai pukul 08.00.',
    this.failure,
  });

  String? answer;
  Failure? failure;
  String? lastQuestion;
  String? lastSystemPrompt;
  int callCount = 0;

  @override
  Future<({String? answer, Failure? failure})> ask({
    required String question,
    required String systemPrompt,
  }) async {
    callCount++;
    lastQuestion = question;
    lastSystemPrompt = systemPrompt;
    return (answer: failure == null ? answer : null, failure: failure);
  }
}

void main() {
  group('AskAiAssistant - skenario perilaku utama', () {
    test('sukses: meneruskan pertanyaan bersih dan system prompt', () async {
      // Arrange
      final repository = FakeAiAssistantRepository();
      final useCase = AskAiAssistant(repository);

      // Act
      final result = await useCase.call('  Jadwal kuliah Senin?  ');

      // Assert
      expect(result.failure, isNull);
      expect(result.answer, 'Jadwal kuliah Senin dimulai pukul 08.00.');
      expect(repository.callCount, 1);
      expect(repository.lastQuestion, 'Jadwal kuliah Senin?');
      expect(repository.lastSystemPrompt, AskAiAssistant.systemPrompt);
    });

    test('kasus tepi: batas 500 karakter diterima, 501 ditolak', () async {
      // Arrange
      final repository = FakeAiAssistantRepository();
      final useCase = AskAiAssistant(repository);
      final exactLimit = 'a' * AskAiAssistant.maxQuestionLength;

      // Act
      final accepted = await useCase.call(exactLimit);
      final rejected = await useCase.call('${exactLimit}a');

      // Assert
      expect(accepted.failure, isNull);
      expect(rejected.answer, isNull);
      expect(rejected.failure, isA<LocalFailure>());
      expect(rejected.failure?.message, 'Pertanyaan maksimal 500 karakter.');
      expect(repository.callCount, 1);
    });

    test(
      'kasus tepi: input kosong dan spasi saja tidak memanggil repository',
      () async {
        // Arrange
        final repository = FakeAiAssistantRepository();
        final useCase = AskAiAssistant(repository);

        // Act
        final empty = await useCase.call('');
        final spaces = await useCase.call('  \t\n  ');

        // Assert
        expect(empty.failure, isA<LocalFailure>());
        expect(spaces.failure, isA<LocalFailure>());
        expect(repository.callCount, 0);
      },
    );

    test('kasus tepi: data pribadi disanitasi sebelum ke repository', () async {
      // Arrange
      final repository = FakeAiAssistantRepository();
      final useCase = AskAiAssistant(repository);

      // Act
      await useCase.call(
        'NIK 1234567890123456, HP 081234567890, email mahasiswa@kampus.ac.id?',
      );

      // Assert
      expect(
        repository.lastQuestion,
        'NIK [DATA_PRIBADI], HP [DATA_PRIBADI], email [DATA_PRIBADI]?',
      );
    });

    test(
      'kegagalan: failure repository diteruskan, bukan jadi jawaban kosong',
      () async {
        // Arrange
        final repository = FakeAiAssistantRepository(
          failure: const ServerFailure('Layanan AI terlalu lama merespons.'),
        );
        final useCase = AskAiAssistant(repository);

        // Act
        final result = await useCase.call('Jadwal Senin?');

        // Assert
        expect(result.answer, isNull);
        expect(result.failure, isA<ServerFailure>());
        expect(result.failure?.message, 'Layanan AI terlalu lama merespons.');
        expect(repository.callCount, 1);
      },
    );
  });
}
