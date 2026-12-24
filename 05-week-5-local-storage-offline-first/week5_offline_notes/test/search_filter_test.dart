import 'package:flutter_test/flutter_test.dart';
import 'package:week5_offline_notes/features/notes/domain/entities/note.dart';
import 'package:week5_offline_notes/features/notes/domain/usecases/search_notes.dart';

void main() {
  final notes = [
    Note(id: 1, title: 'Belanja Mingguan', updatedAt: DateTime(2026, 10, 18)),
    Note(id: 2, title: 'belanja Buku', updatedAt: DateTime(2026, 10, 17)),
    Note(id: 3, title: 'Catatan Kuliah', updatedAt: DateTime(2026, 10, 16)),
  ];

  test('filter abaikan huruf besar/kecil', () {
    expect(filterNotes(notes, 'belanja'), hasLength(2));
  });

  test('query tak cocok kembalikan kosong', () {
    expect(filterNotes(notes, 'zzz-tak-ada'), isEmpty);
  });

  test('query kosong atau spasi kembalikan semua catatan', () {
    expect(filterNotes(notes, ''), hasLength(3));
    expect(filterNotes(notes, '   '), hasLength(3));
  });

  test('query di-trim sebelum dicocokkan', () {
    expect(filterNotes(notes, '  KULIAH  '), hasLength(1));
  });
}
