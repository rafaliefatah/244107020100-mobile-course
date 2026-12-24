# Template Pull Request Kecil

## Judul

`feat(notes): validasi judul kosong + test`

## Masalah

Pengguna bisa menyimpan catatan tanpa judul (atau judul hanya spasi) lewat `addNoteProvider` karena `AddNote.call` meneruskan `title` langsung ke repository.

## Solusi

Validasi di use case `lib/features/notes/domain/usecases/add_note.dart`: trim judul, kembalikan `LocalFailure('Judul catatan tidak boleh kosong.')` bila kosong sebelum memanggil repository. UI sudah menampilkan `failure.message` lewat `ScaffoldMessenger`, sehingga tidak perlu mengubah tampilan.

## Cara uji

1. Buka aplikasi `week5_offline_notes`, tekan FAB `+`; judul default tetap valid dan catatan tersimpan seperti akhir Minggu 7.
2. Unit test: `flutter test test/validate_note_test.dart` — 4 kasus (kosong, whitespace, sukses trim, failure repository).
3. Mesin: `flutter analyze`, `dart format --output=none --set-exit-if-changed lib test`, `flutter test` (8/8 hijau).

## Screenshot

Lihat `screenshots/week8_test_notes.png` dan `screenshots/notes_after_clean-architecture.png`.

## Penutup issue

`Closes #12`

## Peta issue / PR

| Issue | Branch | PR | Status |
|---|---|---|---|
| #12 —_catatan berjudul kosong tersimpan_ | `feat/notes-validation` | `feat(notes): validasi judul kosong + test` | Request changes → approve (blocker #1 & #4 selesai) |
| #13 — `FormatException` pada `/note/abc` | `fix/13-note-route-parse` | _belum dibuat (follow-up)_ | Saran reviewer |
| #14 — DI `openNotesDb` & rute `/settings` | `refactor/14-di-router` | _belum dibuat (follow-up)_ | Saran reviewer |
| #15 — input judul & konstanta rute di `NotesPage` | `feat/15-note-title-input` | _belum dibuat (follow-up)_ | Saran reviewer |
