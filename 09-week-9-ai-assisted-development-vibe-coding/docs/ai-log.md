# AI Log — AI-Assisted Development / Vibe Coding

**Proyek:** `05-week-5-local-storage-offline-first/week5_offline_notes` (lanjutan hasil review Minggu 8)  
**Fitur:** pencarian judul catatan + empty state  
**Siklus:** Prompt → Generate → Verify → Test → Refactor → Explain

## 1. Prompt 5 slot + konteks

```text
Peran: senior Flutter dev
Konteks: feature-first (presentation -> domain <- data), Riverpod 3.4.3,
  SQLite (sqflite 2.4.4+1), GoRouter 18.0.2. Struktur:
  lib/features/notes/{domain/{entities,usecases,repositories},
  data/{models,repositories},presentation/{pages,providers,widgets}}.
  Kontrak saat ini:
  abstract class NoteRepository {
    Future<({List<Note> notes, Failure? failure})> fetchNotes();
    Future<({Note? note, Failure? failure})> addNote({required String title, String body = ''});
    Future<({int count, Failure? failure})> countDirty();
    Future<Failure?> markAllSynced();
  }
  AddNote.call sudah memvalidasi judul kosong dan mengembalikan LocalFailure.
Tugas: tambah search judul notes + empty state di NotesPage.
Batas: jangan ubah arsitektur, jangan panggil SQLite dari widget,
  maks 80 baris, domain bebas Flutter/Dio/sqflite, jangan sertakan secret.
Output: kode + 3 test case + cara uji.
```

Konteks yang ditempel hanya potongan `note_repository.dart`, `add_note.dart`, `notes_page.dart`, dan versi package dari `pubspec.yaml`. Tidak ada token, API key, atau seluruh repo yang dikirim; bila ada kredensial FCM/JWT diganti `TOKEN_PLACEHOLDER`.

## 2. Output awal AI (mentah, sebelum diverifikasi)

AI mengusulkan `lib/features/notes/domain/usecases/search_notes.dart`:

```dart
import 'package:sqflite/sqflite.dart';

import '../entities/note.dart';
import '../repositories/note_repository.dart';

class SearchNotes {
  const SearchNotes(this._repository);

  final NoteRepository _repository;

  Future<List<Note>> call(String query) {
    return _repository.searchNotesByTitleFuzzy(query);
  }
}

List<Note> filterNotes(List<Note> notes, String query) {
  return notes.where((note) => note.title.contains(query)).toList();
}
```

Dilampirkan pula usulan potongan UI: `TextField` di `build` dengan `onChanged` yang langsung memanggil `StateProvider<String>((ref) => '')` dan filter inline `notes.where((n) => n.title.contains(query))` di dalam `build`, plus empty state `'Tidak ada hasil'`.

## 3. Verifikasi 6 langkah

| Langkah | Tindakan | Hasil |
|---|---|---|
| 1. Baca tiap baris | Menandai `sqflite` di `domain/`, `searchNotesByTitleFuzzy`, `contains` case-sensitive, `StateProvider` | 4 poin mencurigakan |
| 2. Cek import | `grep -rnE "package:(flutter/\|dio\|sqflite)" lib/features/*/domain` pada draft | `sqflite` bocor ke domain → **ditolak** |
| 3. Cek API nyata | `grep searchNotesByTitleFuzzy` di `note_repository.dart` & impl → **0 kecocokan**; `flutter analyze` → `undefined_method`; cek `pubspec.lock` / cache `flutter_riverpod-3.4.3`: `StateProvider` hanya di `legacy.dart`, tidak diekspor `flutter_riverpod.dart` | **2 halusinasi/API kadaluarsa terbukti** |
| 4. `flutter analyze` | Draft: 1 error + 1 warning (`unused_import`). Final: `No issues found!` | Bersih setelah perbaikan |
| 5. Test sukses & gagal | `test/search_filter_test.dart` (4 kasus) + `test/search_empty_state_test.dart` (4 widget test) | 8/8 hijau; total proyek 16/16 |
| 6. Uji manual 3 query | Query kosong, cocok (`belanja`), tak cocok (`zzz-tak-ada`) lewat widget test + screenshot bukti | Sesuai tabel di bawah |

### Bukti wajib: halusinasi & bug beserta pembuktian

**A. Method fiktif + import bocor (halusinasi API & arsitektur)**

```text
$ grep -rn "searchNotesByTitleFuzzy" lib/features/notes/domain/repositories/ lib/features/notes/data/repositories/
(0 kecocokan)

$ flutter analyze
warning - Unused import: 'package:sqflite/sqflite.dart' - lib/features/notes/domain/usecases/search_notes.dart:1:8 - unused_import
  error - The method 'searchNotesByTitleFuzzy' isn't defined for the type 'NoteRepository'
       - lib/features/notes/domain/usecases/search_notes.dart:12:24 - undefined_method
2 issues found.
```

Screenshot: `screenshots/week9_red_analyze_hallucination.png`.

**B. Logika yakin tapi salah (filter case-sensitive + query tidak di-trim)**

Setelah method fiktif diisolasi, `filterNotes` murni diuji dengan test merah:

```text
$ flutter test test/search_filter_test.dart
filter abaikan huruf besar/kecil [E]
  Expected: an object with length of <2>
    Actual: [Instance of 'Note']   (hanya 'belanja Buku', 'Belanja Mingguan' terlewat)
query kosong atau spasi kembalikan semua catatan [E]
  Expected: an object with length of <3>
    Actual: []   (query '   ' tidak di-trim)
query di-trim sebelum dicocokkan [E]
  Expected: an object with length of <1>
    Actual: []
3/4 gagal → Some tests failed.
```

Screenshot: `screenshots/week9_red_test_filter.png`.

**C. API package berubah (Riverpod v3)**

Usulan `StateProvider<String>((ref) => '')` gagal:
`error - The function 'StateProvider' isn't defined ... - notes_providers.dart:28:29 - undefined_function`.
Bukti paket: `pubspec.yaml` memakai `flutter_riverpod: ^3.4.3`; `flutter_riverpod-3.4.3/lib/flutter_riverpod.dart` mengekspor `NotifierProvider`, sedangkan `StateProvider` hanya ada di `lib/legacy.dart`. Keputusan: pakai `NotifierProvider<SearchQueryNotifier, String>` (API v3, bukan legacy).

## 4. Debug dengan test merah & akar masalah

| Langkah | Tindakan |
|---|---|
| Reproduksi | Input `belanja` pada daftar berisi `'Belanja Mingguan'` dan `'belanja Buku'`; hanya 1 yang cocok. Input `'   '` mengembalikan `[]`. |
| Isolasi | Pindahkan filter ke fungsi murni `filterNotes` di `domain/usecases/search_notes.dart` tanpa repository/SQLite. |
| Test merah | 3 dari 4 test gagal seperti bukti B di atas. |
| Perbaikan kecil | `final keyword = query.trim().toLowerCase();` + `note.title.toLowerCase().contains(keyword)`; query kosong mengembalikan seluruh daftar. |
| Akar masalah | AI menyalin pola `contains` case-sensitive dan mengasumsikan method repository/API Riverpod v2 yang tidak ada di proyek ini. |

## 5. Refactor ke layer yang benar

```text
widget (NotesPage: TextField + empty state, 0 logika filter, 0 SQLite)
  -> notifier/provider (SearchQueryNotifier + searchQueryProvider, searchNotesProvider)
  -> use case (SearchNotes / filterNotes murni di domain, 18 baris)
  -> repository (NoteRepositoryImpl -> SQLite, tidak diubah)
```

- Menghapus `import 'package:sqflite/sqflite.dart'` dari `domain/`.
- Memindahkan filter inline dari `build` ke `domain/usecases/search_notes.dart`; `build` tidak lagi melakukan filtering sendiri.
- `notes_page.dart` memanggil `ref.read(searchNotesProvider)(notes, query)`; tidak ada `db.rawQuery` / `sqflite` di `presentation/` (bukti grep: 0 kecocokan).
- FAB sekarang mengosongkan query (`setQuery('')`) setelah menambah catatan agar catatan baru tidak tersembunyi oleh filter aktif.

## 6. AI Prompt Challenge (review kode search)

```text
Review kode search Flutter ini sebagai senior dev.
Konteks: feature-first (presentation->domain<-data),
Riverpod, SQLite + Dio.
Fokus: kebenaran, arsitektur, test. Abaikan style.
Beri 3 temuan + level blocker/saran + alasan.
```

| # | Temuan AI | Level | Bukti / verifikasi | Keputusan |
|---|---|---|---|---|
| 1 | `NotesPage` FAB tidak meng-reset `searchQueryProvider`; setelah query tak cocok, catatan baru tetap tersembunyi di balik empty state | **saran (benar)** | `notes_page.dart` FAB hanya `ref.invalidate(notesProvider)`; widget test `menambah catatan saat query aktif mengosongkan filter` gagal sebelum perbaikan, lolos sesudah | **DITERIMA + DIPERBAIKI**: `setQuery('')` ditambahkan sebelum invalidate, dibuktikan 4/4 widget test |
| 2 | Search sebaiknya mencocokkan `note.body` juga agar hasil lebih lengkap | **saran** | Spesifikasi tugas eksplisit "search **judul** notes"; `body` bisa panjang dan memicu false positive | **DITOLAK**: mengubah ruang lingkup fitur dan semantik test; bila dibutuhkan, jadi issue terpisah (full-text/FTS) |
| 3 | Untuk performa, panggil `db.rawQuery("SELECT * FROM notes WHERE LOWER(title) LIKE '%' \|\| ? \|\| '%'")` langsung dari `NotesPage` | **blocker (usulan berbahaya)** | `grep -rn "sqflite\|rawQuery" lib/features/notes/presentation` → 0 kecocokan pada kode final; melanggar aturan "Jangan panggil SQLite dari widget" dan `LIKE` tanpa escape `%`/`_` | **DITOLAK**: melanggar dependency rule `presentation -> domain <- data` dan memecah konsistensi filter murni yang sudah teruji |

## 7. Keputusan per file

| File | Keputusan | Alasan |
|---|---|---|
| `lib/features/notes/domain/usecases/search_notes.dart` | **Terima + refactor** | Draft AI dibuang (method fiktif + import `sqflite`); ditulis manual sebagai `SearchNotes` + `filterNotes` murni, case-insensitive, trim |
| `lib/features/notes/presentation/providers/notes_providers.dart` | **Terima + refactor** | `StateProvider` v2 diganti `NotifierProvider<SearchQueryNotifier, String>` sesuai `flutter_riverpod: ^3.4.3` |
| `lib/features/notes/presentation/pages/notes_page.dart` | **Terima + refactor** | `TextField` + empty state diterima; filter inline dipindah ke use case, pesan empty state disesuaikan (`'Belum ada catatan.'` vs `'Tidak ada catatan yang cocok.'`), FAB meng-clear query |
| `test/search_filter_test.dart` | **Tulis manual** | 4 kasus pembuktian bug: case-insensitive, tak cocok, query kosong/spasi, trim |
| `test/search_empty_state_test.dart` | **Tulis manual** | 4 widget test: empty state, query cocok, daftar kosong, reset query saat tambah catatan |
| `lib/features/notes/domain/repositories/note_repository.dart` | **Tolak perubahan AI** | Kontrak tidak diubah; `searchNotesByTitleFuzzy` tidak ditambahkan karena filter murni di domain sudah memenuhi kebutuhan |

## 8. Uji manual 3 query

| Query | Input | Hasil | Bukti |
|---|---|---|---|
| Kosong | `''` / `'   '` | Semua catatan tampil | `query kosong atau spasi kembalikan semua catatan` + screenshot `week9_test_search.png` |
| Cocok | `belanja` (huruf kecil vs judul `'Belanja Mingguan'`) | 1–2 catatan sesuai judul tampil | `filter abaikan huruf besar/kecil` + `query cocok menampilkan catatan yang difilter` |
| Tak cocok | `zzz-tak-ada` | Empty state `'Tidak ada catatan yang cocok.'` | `query tak cocok kembalikan kosong` + `query tak cocok menampilkan empty state` |

## 9. Bukti mesin akhir

```text
$ dart format --output=none --set-exit-if-changed lib test
Formatted 24 files (0 changed) in 0.10 seconds.

$ flutter analyze
Analyzing week5_offline_notes...
No issues found! (ran in 8.1s)

$ flutter test test/search_filter_test.dart
00:00 +4: All tests passed!

$ flutter test test/search_empty_state_test.dart
00:02 +4: All tests passed!

$ flutter test --concurrency=1
00:05 +16: All tests passed!
```

Screenshot: `screenshots/week9_analyze_final.png`, `screenshots/week9_format_final.png`, `screenshots/week9_test_search.png`, `screenshots/week9_test_empty_state.png`.

## 10. Refleksi

- **Halusinasi AI & pembuktian:** `NoteRepository.searchNotesByTitleFuzzy` tidak ada — dibuktikan dengan `grep` 0 kecocokan dan `flutter analyze` (`undefined_method`), plus `StateProvider` yang tidak lagi diekspor Riverpod v3 (`undefined_function`). Bug logika derajat ketiga: `contains` case-sensitive dan tanpa trim, dibuktikan 3 test merah.
- **Prompt paling membantu:** formula 5 slot dengan batas eksplisit ("domain bebas Flutter/Dio/sqflite", "jangan panggil SQLite dari widget", "maks 80 baris") + menempel kontrak `NoteRepository` dan versi `pubspec.yaml`. Yang diubah: menambahkan versi package setelah menemukan halusinasi `StateProvider`.
- **Refactor pada kode AI:** memindahkan filter dari `build`/repository fiktif ke `SearchNotes` + `filterNotes` murni di domain, mengganti `StateProvider` dengan `NotifierProvider`, dan memisahkan dua empty state.
- **Keputusan terima/tolak paling sulit:** menolak saran review AI #3 (`db.rawQuery` langsung dari widget) karena terlihat "lebih cepat", tetapi merusak dependency rule dan menuntut penanganan escape `LIKE`; tetap mempertahankan filter murni yang sudah dibuktikan 8 test.
