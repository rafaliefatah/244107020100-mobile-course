import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week5_offline_notes/core/failures.dart';
import 'package:week5_offline_notes/features/notes/domain/entities/note.dart';
import 'package:week5_offline_notes/features/notes/domain/repositories/note_repository.dart';
import 'package:week5_offline_notes/features/notes/presentation/pages/notes_page.dart';
import 'package:week5_offline_notes/features/notes/presentation/providers/notes_providers.dart';

class _StubNoteRepository implements NoteRepository {
  @override
  Future<({List<Note> notes, Failure? failure})> fetchNotes() async =>
      (notes: const <Note>[], failure: null);

  @override
  Future<({Note? note, Failure? failure})> addNote({
    required String title,
    String body = '',
  }) async => (
    note: Note(title: title, body: body, updatedAt: DateTime(2026, 10, 18)),
    failure: null,
  );

  @override
  Future<({int count, Failure? failure})> countDirty() async =>
      (count: 0, failure: null);

  @override
  Future<Failure?> markAllSynced() async => null;
}

void main() {
  final sampleNotes = [
    Note(
      id: 1,
      title: 'Belanja Mingguan',
      body: 'Susu',
      updatedAt: DateTime(2026, 10, 18),
    ),
    Note(
      id: 2,
      title: 'Catatan Kuliah',
      body: 'Mobile',
      updatedAt: DateTime(2026, 10, 17),
    ),
  ];

  Future<void> pumpNotesPage(WidgetTester tester, {List<Note>? notes}) async {
    final items = notes ?? sampleNotes;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          noteRepositoryProvider.overrideWithValue(_StubNoteRepository()),
          notesProvider.overrideWith((ref) async => items),
        ],
        child: const MaterialApp(home: NotesPage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('query tak cocok menampilkan empty state', (tester) async {
    await pumpNotesPage(tester);
    expect(find.text('Belanja Mingguan'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'zzz-tak-ada');
    await tester.pumpAndSettle();

    expect(find.text('Tidak ada catatan yang cocok.'), findsOneWidget);
    expect(find.text('Belanja Mingguan'), findsNothing);
  });

  testWidgets('query cocok menampilkan catatan yang difilter', (tester) async {
    await pumpNotesPage(tester);

    await tester.enterText(find.byType(TextField), 'belanja');
    await tester.pumpAndSettle();

    expect(find.text('Belanja Mingguan'), findsOneWidget);
    expect(find.text('Catatan Kuliah'), findsNothing);
    expect(find.text('Tidak ada catatan yang cocok.'), findsNothing);
  });

  testWidgets('daftar kosong menampilkan pesan belum ada catatan', (
    tester,
  ) async {
    await pumpNotesPage(tester, notes: const <Note>[]);
    expect(find.text('Belum ada catatan.'), findsOneWidget);
  });

  testWidgets('menambah catatan saat query aktif mengosongkan filter', (
    tester,
  ) async {
    await pumpNotesPage(tester);
    await tester.enterText(find.byType(TextField), 'zzz-tak-ada');
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada catatan yang cocok.'), findsOneWidget);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    expect(find.text('Belanja Mingguan'), findsOneWidget);
    expect(find.text('Tidak ada catatan yang cocok.'), findsNothing);
  });
}
