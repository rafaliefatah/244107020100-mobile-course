import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:campus_notify/core/failures/failure.dart';
import 'package:campus_notify/core/format.dart';
import 'package:campus_notify/core/notifications/fcm_token_provider.dart';
import 'package:campus_notify/features/announcements/data/data_sources/announcement_remote_data_source.dart';
import 'package:campus_notify/features/announcements/data/repositories/announcement_repository_impl.dart';
import 'package:campus_notify/features/announcements/domain/entities/announcement.dart';
import 'package:campus_notify/features/announcements/domain/repositories/announcement_repository.dart';
import 'package:campus_notify/features/announcements/presentation/pages/announcement_list_page.dart';
import 'package:campus_notify/features/announcements/presentation/providers/announcement_providers.dart';
import 'package:campus_notify/features/notes/presentation/providers/note_providers.dart';

class _Counter {
  int value = 0;
}

class _CountingFcmTokenDataSource implements FcmTokenDataSource {
  @override
  Future<String?> getToken() async {
    tokenCalls.value++;
    return 'TOKEN_PLACEHOLDER_123456';
  }

  final _Counter tokenCalls = _Counter();
}

class _CountingRemoteDataSource implements AnnouncementRemoteDataSource {
  _CountingRemoteDataSource(this.count);

  int count;
  final List<Announcement> items = List.generate(
    200,
    (index) => Announcement(
      id: '${index + 1}',
      title: 'Pengumuman ${index + 1}',
      body: 'Isi pengumuman ${index + 1}',
      publishedAt: DateTime(2026, 9, 27),
    ),
  );

  @override
  Future<List<Announcement>> getAnnouncements() async {
    count++;
    return items;
  }
}

class _BaselineAnnouncementList extends ConsumerWidget {
  const _BaselineAnnouncementList({required this.getToken});

  final Future<String?> Function() getToken;

  static String _formatToken(String? token) {
    if (token == null || token.isEmpty) return 'Memuat token...';
    if (token.length <= 12) return token;
    return '${token.substring(0, 12)}...';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final announcements = ref.watch(announcementListProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Beranda')),
      body: announcements.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(child: Text('Error')),
        data: (result) {
          if (result.message != null) {
            return Center(child: Text(result.message!));
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              FutureBuilder<String?>(
                future: getToken(),
                builder: (context, snapshot) => Container(
                  padding: const EdgeInsets.all(12),
                  color: Colors.grey.shade200,
                  child: Text(
                    'FCM Token (Debug): ${_formatToken(snapshot.data)}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Daftar Pengumuman Terbaru:',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              for (final announcement in result.announcements)
                ListTile(
                  title: Text(announcement.title),
                  subtitle: Text(
                    'Diterbitkan ${formatDate(announcement.publishedAt)}',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                ),
              const SizedBox(height: 24),
              const Text(
                'Catatan Lokal:',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ref
                  .watch(notesProvider)
                  .when(
                    data: (notesResult) {
                      if (notesResult.failure case final failure?) {
                        return ListTile(title: Text(failure.message));
                      }
                      if (notesResult.notes.isEmpty) {
                        return const ListTile(
                          title: Text('Belum ada catatan.'),
                        );
                      }
                      return Column(
                        children: [
                          for (final note in notesResult.notes)
                            ListTile(title: Text(note.title)),
                        ],
                      );
                    },
                    error: (_, _) => const ListTile(title: Text('Error')),
                    loading: () => const ListTile(title: Text('Memuat...')),
                  ),
            ],
          );
        },
      ),
    );
  }
}

Future<Map<String, Object>> _measureWidget({
  required WidgetTester tester,
  required Widget widget,
  required _CountingRemoteDataSource dataSource,
  required _CountingFcmTokenDataSource fcmToken,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        announcementRemoteDataSourceProvider.overrideWithValue(dataSource),
        fcmTokenDataSourceProvider.overrideWithValue(fcmToken),
      ],
      child: MaterialApp(home: widget),
    ),
  );
  await tester.pumpAndSettle();

  final container = ProviderScope.containerOf(
    tester.element(find.byType(MaterialApp)),
  );
  final builtTiles = tester.widgetList<ListTile>(find.byType(ListTile)).length;
  final initialTokenCalls = fcmToken.tokenCalls.value;
  final initialRemoteCalls = dataSource.count;

  container.invalidate(notesProvider);
  await tester.pumpAndSettle();

  const cycles = 20;
  final stopwatch = Stopwatch()..start();
  for (var i = 0; i < cycles; i++) {
    container.invalidate(notesProvider);
    await tester.pumpAndSettle();
  }
  stopwatch.stop();

  return {
    'avgRebuildMs20Cycles': (stopwatch.elapsedMicroseconds / 1000 / cycles)
        .toStringAsFixed(2),
    'mountedListTiles': builtTiles,
    'tokenCallsAfter21NoteRefreshes':
        fcmToken.tokenCalls.value - initialTokenCalls,
    'remoteCallsAfter21NoteRefreshes': dataSource.count - initialRemoteCalls,
    'totalRemoteCalls': dataSource.count,
  };
}

class _BaselineAnnouncementRepository implements AnnouncementRepository {
  const _BaselineAnnouncementRepository(this._remoteDataSource);

  final AnnouncementRemoteDataSource _remoteDataSource;

  @override
  Future<({List<Announcement> announcements, Failure? failure})>
  getAll() async {
    try {
      return (
        announcements: await _remoteDataSource.getAnnouncements(),
        failure: null,
      );
    } catch (error) {
      return (
        announcements: const <Announcement>[],
        failure: const LocalFailure('Gagal memuat pengumuman.'),
      );
    }
  }

  @override
  Future<({Announcement? announcement, Failure? failure})> getById(
    String id,
  ) async {
    final result = await getAll();
    if (result.failure case final failure?) {
      return (announcement: null, failure: failure);
    }
    for (final announcement in result.announcements) {
      if (announcement.id == id) {
        return (announcement: announcement, failure: null);
      }
    }
    return (
      announcement: null,
      failure: const LocalFailure('Pengumuman tidak ditemukan.'),
    );
  }
}

Future<Map<String, Object>> _measureRepository(
  _CountingRemoteDataSource dataSource, {
  required AnnouncementRepository Function(_CountingRemoteDataSource) build,
}) async {
  final repository = build(dataSource);
  final stopwatch = Stopwatch()..start();
  await repository.getAll();
  String? lastTitle;
  for (var i = 0; i < 100; i++) {
    lastTitle = (await repository.getById('199')).announcement?.title;
  }
  stopwatch.stop();
  return {
    'remoteCallsFor1GetAllPlus100GetById': dataSource.count,
    'lastTitle': lastTitle ?? '-',
    'elapsedMs': (stopwatch.elapsedMicroseconds / 1000).toStringAsFixed(2),
  };
}

void main() {
  testWidgets('baseline eager ListView + FutureBuilder per build', (
    tester,
  ) async {
    final dataSource = _CountingRemoteDataSource(0);
    final fcmToken = _CountingFcmTokenDataSource();
    final metrics = await _measureWidget(
      tester: tester,
      widget: _BaselineAnnouncementList(getToken: fcmToken.getToken),
      dataSource: dataSource,
      fcmToken: fcmToken,
    );
    // ignore: avoid_print
    print('BASELINE_WIDGET ${jsonEncode(metrics)}');
    expect(metrics['tokenCallsAfter21NoteRefreshes'], 21);
  });

  testWidgets('optimized ListView.builder + select + isolated sections', (
    tester,
  ) async {
    final dataSource = _CountingRemoteDataSource(0);
    final fcmToken = _CountingFcmTokenDataSource();
    final metrics = await _measureWidget(
      tester: tester,
      widget: const AnnouncementListPage(),
      dataSource: dataSource,
      fcmToken: fcmToken,
    );
    // ignore: avoid_print
    print('OPTIMIZED_WIDGET ${jsonEncode(metrics)}');
    expect(metrics['tokenCallsAfter21NoteRefreshes'], 0);
    expect(metrics['remoteCallsAfter21NoteRefreshes'], 0);
    expect(metrics['mountedListTiles'], lessThan(30));
  });

  test('baseline repository getAll + 100x getById', () async {
    final dataSource = _CountingRemoteDataSource(0);
    final metrics = await _measureRepository(
      dataSource,
      build: _BaselineAnnouncementRepository.new,
    );
    // ignore: avoid_print
    print('BASELINE_REPO ${jsonEncode(metrics)}');
    expect(metrics['remoteCallsFor1GetAllPlus100GetById'], 101);
  });

  test('optimized repository cache-first + indexed getById', () async {
    final dataSource = _CountingRemoteDataSource(0);
    final metrics = await _measureRepository(
      dataSource,
      build: AnnouncementRepositoryImpl.new,
    );
    // ignore: avoid_print
    print('OPTIMIZED_REPO ${jsonEncode(metrics)}');
    expect(metrics['remoteCallsFor1GetAllPlus100GetById'], 1);
    expect(metrics['lastTitle'], 'Pengumuman 199');
  });

  test(
    'cache kedaluwarsa di-refresh dan fallback offline memakai cache',
    () async {
      final dataSource = _CountingRemoteDataSource(0);
      final repository = AnnouncementRepositoryImpl(
        dataSource,
        cacheTtl: Duration.zero,
      );
      await repository.getAll();
      await repository.getAll();
      expect(dataSource.count, 2);

      final failing = _FailingRemoteDataSource();
      final offline = AnnouncementRepositoryImpl(
        failing,
        cacheTtl: Duration.zero,
      );
      await offline.getAll();
      failing.fail = true;
      final fallback = await offline.getById('101');
      expect(fallback.announcement?.title, 'Pengumuman 101');
      expect(fallback.failure, isNull);
      expect(failing.fail, true);
    },
  );
}

class _FailingRemoteDataSource implements AnnouncementRemoteDataSource {
  bool fail = false;

  @override
  Future<List<Announcement>> getAnnouncements() async {
    if (fail) throw const LocalFailure('Offline');
    fail = true;
    return [
      Announcement(
        id: '101',
        title: 'Pengumuman 101',
        body: 'Isi 101',
        publishedAt: DateTime(2026, 9, 27),
      ),
    ];
  }
}
