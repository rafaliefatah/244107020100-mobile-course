# AI Review vs Keputusan Final

**Prompt yang digunakan** (dari codelab Minggu 8, dijalankan untuk PR `feat(notes): validasi judul kosong + test` pada `week5_offline_notes`):

```text
Review PR Flutter ini sebagai senior Flutter dev.
Konteks: feature-first Clean Architecture (presentation -> domain <- data),
Riverpod, GoRouter, SQLite + Dio.
Fokus: kebenaran, arsitektur, dan test. Abaikan style.
Berikan 5 temuan teratas + level (blocker/saran)
+ alasan + usulan potongan kode perbaikan.
```

## Output awal AI (5 temuan teratas)

1. **[blocker] `lib/features/notes/domain/usecases/add_note.dart` — judul kosong tetap tersimpan.**  
   Alasan: `call()` meneruskan `title` apa adanya ke `NoteRepository.addNote`; whitespace-only juga lolos.  
   Usulan:
   ```dart
   final trimmedTitle = title.trim();
   if (trimmedTitle.isEmpty) {
     return Future.value((
       note: null,
       failure: const LocalFailure('Judul catatan tidak boleh kosong.'),
     ));
   }
   return _repository.addNote(title: trimmedTitle, body: body);
   ```
2. **[blocker] `test/note_test.dart` — tidak ada test untuk jalur sukses/gagal `AddNote`.**  
   Alasan: tes yang ada hanya mencakup `NoteModel.fromMap` dan `notesProvider`; perubahan validasi tidak punya bukti uji.  
   Usulan: tambah `test/validate_note_test.dart` dengan repository palsu yang menghitung pemanggilan `addNote`, mencakup judul kosong, whitespace, sukses trim, dan failure repository.
3. **[blocker] Validasi sebaiknya dipaksakan di `Note` entity dengan `TextEditingController`/`InputFormatter`.**  
   Alasan AI: agar aturan judul tidak bisa dilewati siapa pun, termasuk pemanggilan langsung dari UI.  
   Usulan AI:
   ```dart
   import 'package:flutter/material.dart';
   // di entity Note:
   TextEditingController titleController; // atau InputFormatter di constructor entity
   ```
4. **[saran] `lib/routes.dart:20` — `int.parse` pada parameter rute bisa melempar `FormatException`.**  
   Alasan: deep link `/note/abc` belum divalidasi. Usulan: `int.tryParse` lalu tampilkan state tidak ditemukan / redirect ke `/`.
5. **[saran] Rapikan spasi, urutan import, dan `prefer_const_constructors` di `notes_page.dart` dan `note_detail_page.dart`.**

## Verifikasi temuan & keputusan final

| # | Temuan AI | Bukti verifikasi | Keputusan | Alasan teknis |
|---|---|---|---|---|
| 1 | Judul kosong lolos ke repository | `grep -n "trim\|isEmpty" lib/features/notes/domain/usecases/add_note.dart` → 0 sebelum perbaikan; `notes_page.dart:79-84` hanya mengirim judul generated; test `menolak judul kosong tanpa memanggil repository` gagal sebelum perbaikan, lolos sesudah | **DITERIMA** | Benar-benar ada, pelaanggagalan repository dipoleh lewat `addNoteProvider`. Diterapkan persis di use case (domain murni, hanya memakai `core/failures.dart`) |
| 2 | Kurang test `AddNote` | `grep -rn "AddNote" test/` → 0 sebelum perbaikan; `flutter test` sebelum perbaikan = 4 test, sesudah = 8 test | **DITERIMA** | Bukti test langsung tersedia; 4 kasus baru mencakup sukses, gagal, kosong, whitespace, dan error path repository |
| 3 | Validasi di entity + `TextEditingController`/`InputFormatter` | `grep -rnE "package:(flutter/\|dio\|sqflite\|shared_preferences\|firebase)" lib/features/*/domain` → **0 kecocokan**; `core/failures.dart` sudah menyediakan `LocalFailure` | **DITOLAK** | Melanggar dependency rule: domain mengimpor `package:flutter/material.dart` dan menyimpan objek UI (`TextEditingController`), sehingga domain tidak lagi murni dan tidak bisa diuji tanpa Flutter. Validasi aturan bisnis sudah tepat di use case; formatting input adalah tanggung jawab presentation |
| 4 | `int.parse` raw di `routes.dart` | `lib/routes.dart:20`: `NoteDetailPage(noteId: int.parse(state.pathParameters['id']!))` | **DITERIMA SEBAGAI SARAN (follow-up #13)** | Temuan benar, tetapi di luar tujuan satu fitur PR ini. Didokumentasikan sebagai issue #13 agar PR tetap < 300 baris dan satu tujuan |
| 5 | Nitpick spasi / urutan import / `prefer_const` | `flutter analyze` → `No issues found!` sebelum perapian; `dart format --output=none --set-exit-if-changed lib test` justru melaporkan 6 file berubah di `week5_offline_notes` dan 16 di `campus_notify` | **DIALIHKAN KE OTOMATISASI** | Bukan temuan review manual: `dart format` + CI sudah menangani seluruh style. Sesuai instruksi "Abaikan style", komentar ini tidak masuk diskusi review sejawat |

## Ringkasan keputusan

- **Minimal 2 temuan AI terbukti benar dengan bukti:** #1 (kode + test gagal/lolos) dan #2 (`grep` + hitungan test 4 → 8), ditambah #4 yang benar tetapi ditunda ke issue #13.
- **Minimal 1 temuan ditolak dengan alasan tertulis:** #3 melanggar dependency rule `presentation -> domain <- data` (buktinya 0 import eksternal di `domain/`); #5 dialihkan ke formatter/CI.
- **Keputusan final milik manusia:** menerapkan #1 + #2 di PR `feat(notes): validasi judul kosong + test`, menolak #3, menjadwalkan #4/#5 di luar PR ini.

## Bukti mesin setelah keputusan

```text
$ flutter analyze
Analyzing week5_offline_notes...
No issues found! (ran in 7.6s)

$ dart format --output=none --set-exit-if-changed lib test
Formatted 21 files (0 changed) in 0.14 seconds.

$ flutter test
00:00 +8: All tests passed!
```

Screenshot bukti: `screenshots/week8_analyze_notes.png`, `screenshots/week8_format_notes.png`, `screenshots/week8_test_notes.png`.
