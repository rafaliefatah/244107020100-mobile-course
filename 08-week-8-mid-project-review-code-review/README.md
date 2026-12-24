# Rafazian Alief Fatah - P8 - Mid Project Review & Code Review

## Status Paruh Semester

Fondasi paruh semester dinyatakan **siap** untuk paruh kedua: dua proyek lanjutan (`week5_offline_notes` hasil refactor Clean Architecture Minggu 7 dan `campus_notify`) berjalan identik dengan akhir Minggu 7, dependency rule `presentation -> domain <- data` terbukti lewat grep sterilitas, tiga pemeriksaan mesin hijau, dan kontrak kolaborasi (branch, commit konvensional, PR kecil, issue, CI) sudah dipasang.

## Peta Issue / PR

| Issue | Branch | PR | Target | Status |
|---|---|---|---|---|
| #12 — validasi judul kosong | `feat/notes-validation` | `feat(notes): validasi judul kosong + test` | `develop` | Selesai direview (approve), siap di-merge via squash; `Closes #12` |
| #13 — `int.parse` raw di `/note/:id` | `fix/13-note-route-parse` | follow-up | `develop` | Saran reviewer |
| #14 — DI `openNotesDb` & rute `/settings` | `refactor/14-di-router` | follow-up | `develop` | Saran reviewer |
| #15 — input judul & konstanta rute | `feat/15-note-title-input` | follow-up | `develop` | Saran reviewer |

Rincian PR, review sejawat, dan audit riwayat: [`docs/review-checklist.md`](docs/review-checklist.md) dan [`docs/pr-template.md`](docs/pr-template.md).  
Verifikasi saran AI: [`docs/ai-review-vs-keputusan.md`](docs/ai-review-vs-keputusan.md).

## Fitur Utama yang Direview

### Offline Notes (`week5_offline_notes`)
- CRUD catatan offline dengan SQLite (`sqflite`), preferensi tema dengan `SharedPreferences`.
- Badge `dirty` / "Belum tersinkron" pada `NoteTile` dan halaman detail, sinkronisasi via `SyncNotes`.
- Navigasi GoRouter ke detail catatan (`/note/:id`), state reaktif Riverpod.
- **Perubahan Minggu 8:** `AddNote` menolak judul kosong/whitespace dengan `LocalFailure` dan memanggil repository hanya dengan judul yang sudah di-trim + 4 unit test baru.

### Campus Notify (`campus_notify`)
- Login/token aman (`flutter_secure_storage`), Dio + pemetaan error, FCM foreground/background/terminated, local notification, deep link lewat `routeFromMessage`.

## Stack Teknologi

Flutter 3.47.2 / Dart 3.13.2, Riverpod, GoRouter, SQLite (`sqflite`), `SharedPreferences`, Dio, Firebase Core & Messaging, `flutter_local_notifications`, `flutter_secure_storage`, GitHub Actions CI.

## Cara Menjalankan

```powershell
cd 05-week-5-local-storage-offline-first/week5_offline_notes
flutter pub get
flutter analyze
dart format --output=none --set-exit-if-changed lib test
flutter test
flutter run

cd ../06-week-6-authentication-security-fcm/campus_notify
flutter pub get
flutter analyze
dart format --output=none --set-exit-if-changed lib test
flutter test
flutter run
```

## Hasil yang Dicapai

| Pemeriksaan | `week5_offline_notes` | `campus_notify` |
|---|---|---|
| `flutter analyze` | No issues found | No issues found |
| `dart format --output=none --set-exit-if-changed lib test` | 21 files, 0 changed | 32 files, 0 changed |
| `flutter test` | 8/8 passed | 6/6 passed |
| Grep domain bebas Flutter/Dio/SQLite | 0 kecocokan | 0 kecocokan |

CI otomatis: `.github/workflows/ci.yml` (matrix dua proyek, menolak PR yang gagal analyze/format/test). Template PR: `.github/PULL_REQUEST_TEMPLATE.md`.

## Screenshot

### Audit & Pemeriksaan Mesin
![flutter analyze week5_offline_notes](screenshots/week8_analyze_notes.png)
![dart format check](screenshots/week8_format_notes.png)
![flutter test validate_note_test.dart](screenshots/week8_test_notes.png)
![flutter test campus_notify](screenshots/week8_test_campus_notify.png)
![audit git log & branch](screenshots/week8_git_audit.png)

### Aplikasi (lanjutan akhir Minggu 7)
![Offline Notes setelah Clean Architecture](screenshots/notes_after_clean-architecture.png)
![Offline Notes mode offline & sinkronisasi](screenshots/praktikum_sebelum.png)
![Offline Notes setelah sinkronisasi](screenshots/praktikum_sesudah.png)
![Testing campus_notify](screenshots/testing_campus_notify.png)

## Refleksi

- **LGTM buta vs approve bertanggung jawab:** LGTM buta hanya menekan tombol tanpa menjalankan kode, sehingga bug kebenaran dan pelanggaran arsitektur lolos ke `develop`. Approve yang bertanggung jawab menuntut reviewer melakukan checkout, menjalankan `flutter analyze`/`flutter test`, uji manual 5 menit, dan memberi komentar yang bisa ditindaklanjuti tanpa bertanya ulang; risikonya bila tidak dilakukan adalah erosi fondasi Clean Architecture dalam dua minggu dan biaya perbaikan yang jauh lebih mahal.
- **Kapan wajib *request changes*:** bila ada kebenaran yang rusak (validasi bisa dilewati, error path tidak ditangani, state/edge case berisiko), pelanggaran dependency rule, atau perubahan perilaku tanpa test. Saran cukup bila hanya perbaikan tambahan yang tidak menghalangi kebenaran PR saat ini (misalnya #13/#14/#15) dan dapat dipecah ke issue follow-up agar PR tetap < 300 baris.
- **Bagian review AI yang ditolak/disederhanakan:** temuan #3 menyarankan `TextEditingController`/`InputFormatter` di entity `Note` dengan mengimpor `package:flutter/material.dart` — ditolak karena melanggar dependency rule (bukti: 0 import eksternal di `domain/`). Temuan #5 (spasi/urutan import) disederhanakan dan dipindahkan ke `dart format` + CI, bukan diskusi manual. Rincian ada di `docs/ai-review-vs-keputusan.md`.
- **Satu perbaikan konkret setelah review sejawat:** menambahkan validasi judul kosong/whitespace di `AddNote` (`lib/features/notes/domain/usecases/add_note.dart`) beserta 4 test di `test/validate_note_test.dart`. Dampaknya: repository tidak lagi menerima judul kosong, use case tetap murni tanpa import Flutter, dan CI kini menangkap regresi secara otomatis (test 4 → 8).
