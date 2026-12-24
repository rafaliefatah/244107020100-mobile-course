import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:campus_notify/app/router.dart';
import 'package:campus_notify/core/failures/failure.dart';
import 'package:campus_notify/core/notifications/fcm_token_provider.dart';
import 'package:campus_notify/features/ai_assistant/domain/repositories/ai_assistant_repository.dart';
import 'package:campus_notify/features/ai_assistant/presentation/providers/ai_assistant_providers.dart';
import 'package:campus_notify/features/announcements/data/data_sources/announcement_remote_data_source.dart';
import 'package:campus_notify/features/announcements/domain/entities/announcement.dart';
import 'package:campus_notify/features/announcements/presentation/providers/announcement_providers.dart';
import 'package:campus_notify/features/auth/data/data_sources/token_local_data_source.dart';
import 'package:campus_notify/features/auth/presentation/providers/auth_controller.dart';

class _InMemoryTokenDataSource extends TokenLocalDataSource {
  String? access;
  String? refresh;

  @override
  Future<void> save({required String access, required String refresh}) async {
    this.access = access;
    this.refresh = refresh;
  }

  @override
  Future<String?> readAccess() async => access;

  @override
  Future<String?> readRefresh() async => refresh;

  @override
  Future<void> clear() async {
    access = null;
    refresh = null;
  }
}

class _FakeAnnouncementDataSource implements AnnouncementRemoteDataSource {
  @override
  Future<List<Announcement>> getAnnouncements() async => [
    Announcement(
      id: '101',
      title: 'Pengumuman Libur Akademik',
      body: 'Informasi libur akademik kampus.',
      publishedAt: DateTime(2026, 9, 27),
    ),
  ];
}

class _FakeFcmTokenDataSource implements FcmTokenDataSource {
  @override
  Future<String?> getToken() async => 'TOKEN_PLACEHOLDER_123456';
}

class _IntegrationFakeAiRepository implements AiAssistantRepository {
  Failure? failure;
  int callCount = 0;

  @override
  Future<({String? answer, Failure? failure})> ask({
    required String question,
    required String systemPrompt,
  }) async {
    callCount++;
    return (
      answer: failure == null ? 'Jawaban integrasi: kuliah Senin 08.00.' : null,
      failure: failure,
    );
  }
}

class _QaRouterApp extends ConsumerWidget {
  const _QaRouterApp();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(routerConfig: ref.watch(routerProvider));
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'alur utama: login -> beranda -> asisten AI -> jawaban sukses dan fallback',
    (tester) async {
      final aiRepository = _IntegrationFakeAiRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            tokenLocalDataSourceProvider.overrideWithValue(
              _InMemoryTokenDataSource(),
            ),
            announcementRemoteDataSourceProvider.overrideWithValue(
              _FakeAnnouncementDataSource(),
            ),
            fcmTokenDataSourceProvider.overrideWithValue(
              _FakeFcmTokenDataSource(),
            ),
            aiAssistantRepositoryProvider.overrideWithValue(aiRepository),
          ],
          child: const _QaRouterApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Login'), findsOneWidget);
      await tester.enterText(
        find.byType(TextField).at(0),
        'mahasiswa@kampus.ac.id',
      );
      await tester.enterText(find.byType(TextField).at(1), 'rahasia123');
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();

      expect(find.text('Beranda'), findsOneWidget);
      expect(find.text('Pengumuman Libur Akademik'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.auto_awesome));
      await tester.pumpAndSettle();
      expect(find.text('Asisten Kampus AI'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Jadwal Senin?');
      await tester.tap(find.byIcon(Icons.send));
      await tester.pumpAndSettle();
      expect(
        find.text('Jawaban integrasi: kuliah Senin 08.00.'),
        findsOneWidget,
      );
      expect(aiRepository.callCount, 1);

      aiRepository.failure = const ServerFailure(
        'Layanan AI terlalu lama merespons.',
      );
      await tester.enterText(find.byType(TextField), 'Jadwal Selasa?');
      await tester.tap(find.byIcon(Icons.send));
      await tester.pumpAndSettle();
      expect(find.text('Layanan AI Sibuk'), findsOneWidget);
      expect(aiRepository.callCount, 2);
    },
  );
}
