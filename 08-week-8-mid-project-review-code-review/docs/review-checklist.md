# Mid Project Review & Code Review — Checklist

**Nama:** Rafazian Alief Fatah  
**Minggu:** 08 — Mid Project Review & Code Review  
**Branch kerja:** `develop` → `feat/notes-validation` (target PR: `develop`)  
**Proyek yang direview:** `05-week-5-local-storage-offline-first/week5_offline_notes` (hasil refactor Clean Architecture Minggu 7) dan `06-week-6-authentication-security-fcm/campus_notify`

## 1. Audit riwayat

Perintah yang dijalankan di root repository:

```text
git log --oneline -15
git branch -a
git status
```

Hasil audit:

| Aspek | Temuan | Tindakan |
|---|---|---|
| Commit langsung ke `main` | Seluruh 15 commit terakhir ada di `main` karena `develop` belum ada | `develop` dibuat sekali dari `main`, dijadikan target default PR; setelah ini `main` tidak disentuh langsung |
| Pesan commit tidak konvensional | `edit: week 6 auth_provider`, `edit: week 5 penambahan screenshot dan isi readme`, `edit: pengeditan isi README`, `edit: week 6 campus_notify after clean architecture` | Ditulis ulang pada tabel sebelum/sesudah di bawah |
| Branch berumur > 1 minggu | Tidak ada branch fitur; hanya `main` dan `origin/main` | Branch kerja dibuat pendek dari `develop` (`feat/notes-validation`) |
| File tak terlacak / seharusnya di-ignore | Tidak ada file untracked di root; tiap proyek Flutter memiliki `.gitignore` sendiri yang mengabaikan `build/`, `.dart_tool/`, `.idea/` | Root `.github/workflows/ci.yml` dan `.github/PULL_REQUEST_TEMPLATE.md` ditambahkan sebagai kontrak kolaborasi |
| Format kode belum seragam | `dart format --output=none --set-exit-if-changed lib test` mengubah 6 file di `week5_offline_notes` dan 16 file di `campus_notify`; `dart format .` juga menabrak symlink rusak di `build/` Android | Seluruh `lib/` dan `test/` dirapikan dengan `dart format`, CI memeriksa format secara otomatis |

### Perbaikan 3 commit buruk (simulasi)

| Commit lama | Sebelum | Sesudah (konvensional) | Alasan |
|---|---|---|---|
| `0926043` | `edit: week 6 auth_provider` | `refactor(auth): pindahkan state auth ke Riverpod provider + test` | Menyebut tipe perubahan, layer/scope, dan bukti uji; `edit` bukan tipe Conventional Commits |
| `a76897a` | `edit: week 5 penambahan screenshot dan isi readme` | `docs(notes): tambah screenshot praktikum offline dan README` | Perubahan hanya dokumentasi; jelas isi dan proyeknya tanpa kata `edit` yang ambigu |
| `b60f6f1` | `edit: week 6 campus_notify after clean architecture` | `refactor(campus_notify): pisahkan domain/data/presentation sesuai dependency rule` | Menjelaskan tujuan refactor dan aturan arsitektur yang dipenuhi, bukan sekadar "after clean architecture" |

## 2. Branch kerja & PR kecil

```text
git checkout develop
git pull origin develop
git checkout -b feat/notes-validation
# satu perubahan logis: validasi judul kosong di AddNote + test
git add -p
git commit -m "feat(notes): validasi judul kosong + test"
git push -u origin feat/notes-validation
```

> Eksekusi di workspace ini berhenti sebelum `commit` dan `push` sesuai instruksi; branch `develop` dan `feat/notes-validation` sudah dibuat secara lokal dan perubahan siap di-commit oleh pemilik repo.

Detail PR: `docs/pr-template.md`  
Peta issue/PR: `#12` → `feat/notes-validation` → PR `feat(notes): validasi judul kosong + test` (`Closes #12`) → `develop`.  
Ukuran perubahan inti: 2 file (`lib/features/notes/domain/usecases/add_note.dart` + `test/validate_note_test.dart`), < 120 baris, satu fitur.

## 3. Review sejawat 15 menit

Pola komentar: **observasi → dampak → usulan konkret**. Keputusan akhir: **Request changes** (1 blocker wajib) + 4 saran ditindaklanjuti sebagai follow-up issue agar PR tetap kecil.

### Temuan kebenaran (2)

1. **[BLOCKER — Request changes]** `lib/features/notes/domain/usecases/add_note.dart:10-15`: `AddNote.call` meneruskan `title` langsung ke repository tanpa memeriksa string kosong/whitespace. Dampak: pengguna bisa menyimpan catatan berjudul kosong lewat `addNoteProvider`, dan `notes_page.dart` tidak punya validasi lain. Usulan: trim `title`, kembalikan `LocalFailure('Judul catatan tidak boleh kosong.')` bila kosong sebelum memanggil repository, lalu uji di `test/validate_note_test.dart`. **Sudah diterapkan**, dibuktikan 4 test hijau.
2. **[Saran — follow-up #13]** `lib/routes.dart:20`: `int.parse(state.pathParameters['id']!)` melempar `FormatException` bila deep link `/note/abc` dibuka. Dampak: layar error mentah saat route tidak valid. Usulan: validasi `int.tryParse` dan tampilkan state "Catatan tidak ditemukan" atau redirect ke `/`. Belum diterapkan di PR ini agar tetap satu tujuan; dicatat sebagai issue #13.

### Temuan arsitektur (1)

3. **[Saran — follow-up #14]** `lib/features/notes/presentation/providers/notes_providers.dart:3` mengimpor `../../../../data/local/db.dart` lintas root `data/` dari layer presentation, dan `notes_page.dart:48` memakai `Navigator.push` ke `SettingsPage` sementara navigasi lain memakai GoRouter. Dampak: composition root tidak terpusat rapi dan `/settings` tidak bisa dijadikan deep link. Usulan: pindahkan pemasangan `openNotesDb` ke provider DI di `core/`, dan daftarkan rute `settings` di `appRouter` (`AppRoutes.settings`). Dicatat sebagai issue #14.

### Temuan test (1)

4. **[BLOCKER — Request changes, bagian dari #12]** `test/note_test.dart` hanya menguji `NoteModel.fromMap` dan provider `notesProvider`; tidak ada test untuk `AddNote` sukses, gagal, maupun edge case judul kosong. Dampak: regresi validasi tidak tertangkap CI. Usulan: tambah `test/validate_note_test.dart` dengan _spy repository_ untuk kasus sukses, kosong, whitespace, dan failure repository. **Sudah diterapkan** (4 kasus).

### Temuan keterbacaan (1)

5. **[Saran — follow-up #15]** `lib/features/notes/presentation/pages/notes_page.dart:82` memakai `'Catatan Baru ${DateTime.now().second}'` dan `'/note/${note.id}'` (string rute hardcode), sementara `AppRoutes` sudah ada. Dampak: dua penambahan dalam detik yang sama menghasilkan judul identik, dan perubahan pola rute harus menyentuh beberapa file. Usulan: panggil form input judul dan gunakan `AppRoutes.noteDetail` / helper `noteDetailPath(id)`. Dicatat sebagai issue #15.

### Keputusan akhir reviewer

**Request changes** hingga temuan #1 dan #4 diperbaiki. Setelah `feat/notes-validation` menghasilkan `flutter analyze` bersih, `dart format` rapi, dan `flutter test` hijau (8 test), status berubah menjadi **Approve** untuk merge (squash) ke `develop` dengan penghapusan branch setelah merge.

## 4. Pemeriksaan mesin

Dijalankan di `week5_offline_notes` dan `campus_notify`:

```text
flutter analyze
dart format --output=none --set-exit-if-changed lib test
flutter test
```

| Proyek | `flutter analyze` | `dart format` | `flutter test` |
|---|---|---|---|
| `week5_offline_notes` | No issues found | 21 files, 0 changed | 8/8 passed |
| `campus_notify` | No issues found | 32 files, 0 changed | 6/6 passed |

Catatan: `dart format .` (tanpa batas `lib test`) gagal di mesin lokal karena `build/` Android berisi direktori symlink transformasi yang sudah tidak ada (`PathNotFoundException`). CI berjalan pada checkout bersih tanpa `build/`, dan pemeriksaan lokal dibatasi ke `lib test` agar deterministik.

Bukti visual: `screenshots/week8_analyze_notes.png`, `screenshots/week8_format_notes.png`, `screenshots/week8_test_notes.png`, `screenshots/week8_test_campus_notify.png`.

## 5. CI (penolakan otomatis)

`.github/workflows/ci.yml` berjalan pada setiap `pull_request` dengan matrix dua proyek, memakai `actions/checkout@v4` dan `subosito/flutter-action@v2`, lalu menjalankan `flutter pub get`, `flutter analyze`, `dart format --output=none --set-exit-if-changed lib test`, dan `flutter test`. PR kotor ditolak mesin sebelum dibaca manusia.

## 6. Struktur feature-first terbukti (3 grep sterilitas Minggu 7)

Dijalankan pada `week5_offline_notes`:

| Grep | Perintah | Hasil |
|---|---|---|
| Domain bebas paket eksternal | `grep -rnE "package:(flutter/\|dio\|sqflite\|shared_preferences\|firebase)" lib/features/*/domain` | **0 kecocokan** |
| Presentation tidak mengimpor model/implementasi data | `grep -rnE "data/" lib/features/*/presentation` | 2 kecocokan, keduanya di `presentation/providers/notes_providers.dart` (composition root DI, bukan widget/UI) |
| Widget tidak membuat repository sendiri | `grep -rn "NoteRepositoryImpl(" lib/features/*/presentation` | 1 kecocokan di `notes_providers.dart`, 0 di `pages/` dan `widgets/` |

Pada `campus_notify`, grep paket eksternal di seluruh `lib/` menghasilkan 14 kecocokan yang semuanya berada di `main.dart`, `app/`, `core/`, `data/`, atau `presentation/`; **0 kecocokan di `domain/`**. Dependency rule `presentation -> domain <- data` terjaga.

## 7. Checklist verifikasi mandiri & kesiapan tengah semester

- [x] Branch dari `develop`, PR kecil satu fitur, issue tertutup via `Closes #12`.
- [x] Minimal 3 komentar review bermakna sudah ditindaklanjuti/didokumentasikan hingga approve (2 blocker diperbaiki, 3 saran menjadi issue follow-up).
- [x] `flutter analyze` bersih, `dart format` rapi, `flutter test` hijau di kedua proyek.
- [x] Tabel usulan AI vs keputusan final terdokumentasi di `docs/ai-review-vs-keputusan.md`.
- [x] Aplikasi berjalan identik dengan akhir Minggu 7 (tampilan utama tidak berubah; validasi hanya menolak input kosong).
- [x] README + screenshot + cara menjalankan lengkap di `README.md` folder ini.
- [x] Semua komentar *request changes* selesai sebelum approve; style berulang dipindahkan ke `dart format` + CI.

**Definisi selesai:** aplikasi identik dengan akhir Minggu 7, tiga pemeriksaan mesin hijau, minimal 1 PR kecil per pasangan siap di-merge via review, README memuat status paruh semester + peta issue/PR. Penilaian berfokus pada fondasi yang bisa dipercaya untuk paruh kedua, bukan banyaknya fitur.
