import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:campus_notify/core/failures/failure.dart';
import 'package:campus_notify/features/ai_assistant/domain/repositories/ai_assistant_repository.dart';
import 'package:campus_notify/features/ai_assistant/presentation/pages/ai_assistant_page.dart';
import 'package:campus_notify/features/ai_assistant/presentation/providers/ai_assistant_providers.dart';

class _WidgetFakeAiRepository implements AiAssistantRepository {
  _WidgetFakeAiRepository({this.answer, this.failure, this.gate});

  final String? answer;
  final Failure? failure;
  final Completer<void>? gate;
  int callCount = 0;

  @override
  Future<({String? answer, Failure? failure})> ask({
    required String question,
    required String systemPrompt,
  }) async {
    callCount++;
    await gate?.future;
    return (answer: failure == null ? answer : null, failure: failure);
  }
}

Future<void> _pumpPage(
  WidgetTester tester,
  AiAssistantRepository repository,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [aiAssistantRepositoryProvider.overrideWithValue(repository)],
      child: const MaterialApp(home: AiAssistantPage()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('AiAssistantPage - tampilan, input tidak valid, dan interaksi', () {
    testWidgets('tampilan awal menampilkan pesan pembuka dan aksi utama', (
      tester,
    ) async {
      // Arrange
      final repository = _WidgetFakeAiRepository();

      // Act
      await _pumpPage(tester, repository);

      // Assert
      expect(find.text('Asisten Kampus AI'), findsOneWidget);
      expect(find.textContaining('Jangan kirim NIK'), findsOneWidget);
      expect(find.byIcon(Icons.key), findsOneWidget);
      expect(find.byIcon(Icons.refresh), findsOneWidget);
      expect(repository.callCount, 0);
    });

    testWidgets(
      'input kosong atau spasi tidak memanggil repository dan tidak loading',
      (tester) async {
        // Arrange
        final repository = _WidgetFakeAiRepository(answer: 'Jawaban tiruan');
        await _pumpPage(tester, repository);

        // Act
        await tester.enterText(find.byType(TextField), '   \t  ');
        await tester.tap(find.byIcon(Icons.send));
        await tester.pumpAndSettle();

        // Assert
        expect(repository.callCount, 0);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.text('Jawaban tiruan'), findsNothing);
      },
    );

    testWidgets('pertanyaan valid menampilkan loading lalu jawaban', (
      tester,
    ) async {
      // Arrange
      final gate = Completer<void>();
      final repository = _WidgetFakeAiRepository(
        answer: 'Kuliah Senin pukul 08.00.',
        gate: gate,
      );
      await _pumpPage(tester, repository);

      // Act
      await tester.enterText(find.byType(TextField), 'Jadwal Senin?');
      await tester.tap(find.byIcon(Icons.send));
      await tester.pump();

      // Assert (loading)
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(repository.callCount, 1);

      // Act & Assert (selesai)
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Jadwal Senin?'), findsOneWidget);
      expect(find.text('Kuliah Senin pukul 08.00.'), findsOneWidget);
    });

    testWidgets('kegagalan repository menampilkan dialog fallback yang ramah', (
      tester,
    ) async {
      // Arrange
      final repository = _WidgetFakeAiRepository(
        failure: const ServerFailure(
          'Batas permintaan AI tercapai. Coba lagi nanti.',
        ),
      );
      await _pumpPage(tester, repository);

      // Act
      await tester.enterText(find.byType(TextField), 'Jadwal Senin?');
      await tester.tap(find.byIcon(Icons.send));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Layanan AI Sibuk'), findsOneWidget);
      expect(find.textContaining('mode offline'), findsOneWidget);
      expect(find.text('Mengerti'), findsOneWidget);
    });
  });
}
