# Rafazian Alief Fatah - P9 - AI-Assisted Development / Vibe Coding

## Fitur yang Ditambahkan

Satu fitur kecil pada `week5_offline_notes` (lanjutan proyek yang lolos review Minggu 8): **pencarian judul catatan + empty state**.

- `TextField` "Cari judul catatan" di `NotesPage`.
- Filter judul **case-insensitive**, di-trim, query kosong/spasi menampilkan semua catatan.
- Dua empty state: `'Belum ada catatan.'` (daftar kosong) dan `'Tidak ada catatan yang cocok.'` (query tak cocok).
- FAB menambah catatan mengosongkan query aktif agar catatan baru tidak tersembunyi.
- Aturan filter berada di use case domain murni (`SearchNotes` / `filterNotes`), widget tidak memanggil SQLite.

## Prompt Inti & Konteks

Formula 5 slot (peran, konteks, tugas, batas, output) lengkap dengan kontrak `NoteRepository`, `AddNote`, versi `pubspec.yaml` (`flutter_riverpod: ^3.4.3`, `sqflite: ^2.4.4+1`, `go_router: ^18.0.2`), tanpa secret. Prompt mentah, output awal AI, verifikasi 6 langkah, bukti halusinasi/test merah, review AI, dan keputusan per file: [`docs/ai-log.md`](docs/ai-log.md).

Ringkasan halusinasi yang terbukti:
1. `NoteRepository.searchNotesByTitleFuzzy` tidak ada → `grep` 0 kecocokan + `flutter analyze` `undefined_method`.
2. `StateProvider` tidak diekspor Riverpod v3 → `undefined_function`; diganti `NotifierProvider<SearchQueryNotifier, String>`.
3. `contains` case-sensitive tanpa trim → 3 test merah, diperbaiki di `filterNotes`.

## Stack Teknologi

Flutter 3.47.2 / Dart 3.13.2, Riverpod 3.4.3 (`NotifierProvider`), GoRouter 18.0.2, SQLite (`sqflite`), `SharedPreferences`, GitHub Actions CI.

## Cara Menjalankan

```powershell
cd 05-week-5-local-storage-offline-first/week5_offline_notes
flutter pub get
flutter analyze
dart format --output=none --set-exit-if-changed lib test
flutter test test/search_filter_test.dart
flutter test test/search_empty_state_test.dart
flutter test
flutter run
```

Uji manual 3 query: kosong (`''`/`'   '` → semua tampil), cocok (`belanja` → `'Belanja Mingguan'` tampil), tak cocok (`zzz-tak-ada` → `'Tidak ada catatan yang cocok.'`).

## Hasil yang Dicapai

| Pemeriksaan | Hasil |
|---|---|
| `flutter analyze` | `No issues found!` |
| `dart format --output=none --set-exit-if-changed lib test` | 24 files, 0 changed |
| `flutter test test/search_filter_test.dart` | 4/4 passed |
| `flutter test test/search_empty_state_test.dart` | 4/4 passed |
| `flutter test --concurrency=1` | 16/16 passed |
| Grep `sqflite`/Flutter di `domain/` search | 0 kecocokan |
| Grep `sqflite`/`rawQuery` di `presentation/` | 0 kecocokan |

Review AI: 1 temuan terbukti benar dan diperbaiki (FAB tidak mereset query), 2 temuan ditolak beralasan (cari `body` di luar spesifikasi; `db.rawQuery` dari widget melanggar dependency rule). Tabel lengkap di `docs/ai-log.md`.

## Screenshot

### Bukti Halusinasi & Test Merah
![flutter analyze halusinasi method](screenshots/week9_red_analyze_hallucination.png)
![test merah filter case-sensitive](screenshots/week9_red_test_filter.png)

### Bukti Mesin Hijau
![flutter analyze akhir](screenshots/week9_analyze_final.png)
![dart format akhir](screenshots/week9_format_final.png)
![flutter test search filter](screenshots/week9_test_search.png)
![flutter test empty state](screenshots/week9_test_empty_state.png)

### Aplikasi
![Offline Notes setelah Clean Architecture](screenshots/notes_after_clean-architecture.png)
![Offline Notes sebelum sinkronisasi](screenshots/praktikum_sebelum.png)
![Offline Notes sesudah sinkronisasi](screenshots/praktikum_sesudah.png)
