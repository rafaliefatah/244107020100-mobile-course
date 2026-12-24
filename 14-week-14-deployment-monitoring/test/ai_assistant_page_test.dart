import 'package:campus_notify/core/failures/failure.dart';
import 'package:campus_notify/features/ai_assistant/domain/repositories/ai_assistant_repository.dart';
import 'package:campus_notify/features/ai_assistant/domain/usecases/ask_ai_assistant.dart';
import 'package:campus_notify/features/ai_assistant/presentation/pages/ai_assistant_page.dart';
import 'package:campus_notify/features/ai_assistant/presentation/providers/ai_assistant_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _StubAiRepository implements AiAssistantRepository {
  _StubAiRepository({this.answer, this.failure});

  final String? answer;
  final Failure? failure;

  @override
  Future<({String? answer, Failure? failure})> ask({
    required String question,
    required String systemPrompt,
  }) async {
    return (answer: answer, failure: failure);
  }
}

void main() {
  testWidgets('error AI menampilkan dialog fallback yang ramah', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          askAiAssistantProvider.overrideWithValue(
            AskAiAssistant(
              _StubAiRepository(
                failure: const ServerFailure(
                  'Layanan AI terlalu lama merespons.',
                ),
              ),
            ),
          ),
        ],
        child: const MaterialApp(home: AiAssistantPage()),
      ),
    );

    await tester.enterText(find.byType(TextField), 'Jadwal kuliah Senin?');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();

    expect(find.text('Layanan AI Sibuk'), findsOneWidget);
    expect(
      find.textContaining('Coba lagi nanti atau gunakan mode offline.'),
      findsOneWidget,
    );
  });

  testWidgets('jawaban sukses ditampilkan di percakapan', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          askAiAssistantProvider.overrideWithValue(
            AskAiAssistant(
              _StubAiRepository(
                answer: 'Kuliah Senin pukul 08.00 di Gedung A.',
              ),
            ),
          ),
        ],
        child: const MaterialApp(home: AiAssistantPage()),
      ),
    );

    await tester.enterText(find.byType(TextField), 'Jadwal kuliah Senin?');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();

    expect(find.text('Jadwal kuliah Senin?'), findsOneWidget);
    expect(find.text('Kuliah Senin pukul 08.00 di Gedung A.'), findsOneWidget);
    expect(find.text('Layanan AI Sibuk'), findsNothing);
  });
}
