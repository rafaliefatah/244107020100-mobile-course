import 'package:flutter_test/flutter_test.dart';
import 'package:week5_offline_notes/core/failures.dart';
import 'package:week5_offline_notes/features/notes/domain/entities/note.dart';
import 'package:week5_offline_notes/features/notes/domain/repositories/note_repository.dart';
import 'package:week5_offline_notes/features/notes/domain/usecases/add_note.dart';

class _SpyNoteRepository implements NoteRepository {
  _SpyNoteRepository({this.failure});

  final Failure? failure;
  int addCalls = 0;
  String? lastTitle;

  @override
  Future<({List<Note> notes, Failure? failure})> fetchNotes() async =>
      (notes: const <Note>[], failure: failure);

  @override
  Future<({Note? note, Failure? failure})> addNote({
    required String title,
    String body = '',
  }) async {
    addCalls++;
    lastTitle = title;
    if (failure != null) {
      return (note: null, failure: failure);
    }
    return (
      note: Note(title: title, body: body, updatedAt: DateTime(2026, 10, 4)),
      failure: null,
    );
  }

  @override
  Future<({int count, Failure? failure})> countDirty() async =>
      (count: 0, failure: failure);

  @override
  Future<Failure?> markAllSynced() async => failure;
}

void main() {
  test('menolak judul kosong tanpa memanggil repository', () async {
    final repository = _SpyNoteRepository();
    final addNote = AddNote(repository);

    final result = await addNote.call(title: '');

    expect(result.note, isNull);
    expect(result.failure, isA<LocalFailure>());
    expect(result.failure?.message, 'Judul catatan tidak boleh kosong.');
    expect(repository.addCalls, 0);
  });

  test('menolak judul hanya spasi, tab, dan newline', () async {
    final repository = _SpyNoteRepository();
    final addNote = AddNote(repository);

    final result = await addNote.call(title: '  \t \n ');

    expect(result.note, isNull);
    expect(result.failure, isA<LocalFailure>());
    expect(repository.addCalls, 0);
  });

  test('memanggil repository dengan judul yang sudah di-trim', () async {
    final repository = _SpyNoteRepository();
    final addNote = AddNote(repository);

    final result = await addNote.call(title: '  Belanja  ', body: 'Susu');

    expect(result.failure, isNull);
    expect(result.note?.title, 'Belanja');
    expect(result.note?.body, 'Susu');
    expect(repository.addCalls, 1);
    expect(repository.lastTitle, 'Belanja');
  });

  test('meneruskan failure repository saat penyimpanan gagal', () async {
    final repository = _SpyNoteRepository(
      failure: const LocalFailure('db locked'),
    );
    final addNote = AddNote(repository);

    final result = await addNote.call(title: 'Belanja');

    expect(result.note, isNull);
    expect(result.failure?.message, 'db locked');
    expect(repository.addCalls, 1);
  });
}
