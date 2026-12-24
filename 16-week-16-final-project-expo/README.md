# Rafazian Alief Fatah - P16 - Final Project Expo

## Final Project: PilahIn (`joenasiq/PilahIn-app`)

- **Repository Utama:** [https://github.com/joenasiq/PilahIn-app](https://github.com/joenasiq/PilahIn-app)
- **Branch Default & Commit Terakhir (saat dokumentasi dibuat):** `develop` — `be4e2c5` (`2026-12-14`, Merge PR #19)
- **Versi (`pubspec.yaml`):** `1.0.0+1`
- **Anggota Tim (berdasarkan kontributor GitHub):** `joenasiq`, `artsybyte`, **`rafaliefatah`**, `BagasArdiansaPutra`, `navertp`

> Source code lengkap tidak disalin ke repo portofolio ini karena dikembangkan secara kolaboratif di repository kelompok di atas.

## Ringkasan Produk

**PilahIn** adalah aplikasi klasifikasi sampah berbasis Flutter untuk membantu pengguna memilah **12 jenis sampah** (organik, anorganik, dan B3) secara *on-device* menggunakan model **YOLOv8n TFLite**, dilengkapi penyimpanan hibrida (**Cloud Firestore** untuk akun, `SharedPreferences` untuk mode tamu), video panduan pengolahan sampah, serta fitur gamifikasi (level, EXP, streak, misi, lencana, hadiah login harian, dan penukaran poin ke voucher).

**Tech Stack:** Flutter (`>=3.47.0`) / Dart (`>=3.13.0 <4.0.0`, target Android), `flutter_riverpod`, `go_router`, `firebase_core`, `firebase_auth`, `cloud_firestore`, `shared_preferences`, `tflite_flutter`, `image`, `camera`, `image_picker`, `youtube_player_iframe`, `audioplayers`.

## Peran & Kontribusi Individu (`rafaliefatah`)

Berdasarkan riwayat commit dan Pull Request pada branch `develop` (**17 commit** total termasuk merge):

| Area | Pull Request / Commit | Ringkasan Kontribusi | File Utama |
|---|---|---|---|
| **Fitur Tukar Poin & Voucher** | PR [#15](https://github.com/joenasiq/PilahIn-app/pull/15), `67d5494`, `7f00cfb` | Menambah fitur penukaran poin dengan voucher, menyempurnakan tampilan poin & EXP di Beranda, serta mengintegrasikan riwayat/poin yang sudah ditukar ke Cloud Firestore. | `lib/features/voucher/*`, `lib/features/gamification/data/points_ledger_service.dart`, `lib/features/gamification/presentation/user_progress_provider.dart`, `lib/features/home/presentation/widgets/level_card.dart`, `lib/core/routes/app_router.dart` |
| **Panduan Video YouTube** | PR [#14](https://github.com/joenasiq/PilahIn-app/pull/14), PR [#15](https://github.com/joenasiq/PilahIn-app/pull/15), `20c291a`, `34445f9` | Menambahkan embed video YouTube panduan pengolahan sampah dan memperbaiki masalah video belum muncul di embed. | `lib/features/result/data/guidance_content.dart`, `lib/features/result/presentation/guidance_screen.dart`, `lib/features/result/presentation/widgets/guidance_video_card.dart`, `android/app/src/main/AndroidManifest.xml`, `pubspec.yaml` |
| **Kamera, Scan & UX Notifikasi** | PR [#11](https://github.com/joenasiq/PilahIn-app/pull/11), `b7ffd1f`, `697b5a2` | Memperbaiki bug flash kamera tetap menyala setelah foto, memperbaiki alur kamera agar langsung bisa scan setelah izin diberikan, dan menambah timer pop-up notifikasi. | `lib/features/scan/data/scan_camera_service.dart`, `lib/features/scan/presentation/scan_controller.dart`, `lib/features/scan/presentation/scan_screen.dart`, `lib/core/widgets/main_wrapper.dart` |
| **Profil, Streak & Migrasi Data Tamu** | PR [#11](https://github.com/joenasiq/PilahIn-app/pull/11), `49fa2f5`, `f19ff03` | Memperbaiki tampilan pengguna di Profil & widget streak, serta memperbaiki pemindahan dan penghapusan data tamu setelah login/daftar ke akun. | `lib/features/home/presentation/widgets/streak_card.dart`, `lib/features/profile/presentation/profile_screen.dart`, `lib/features/auth/data/firebase_auth_repository.dart`, `lib/features/gamification/data/points_ledger_service.dart` |
| **Dokumentasi & Kasus Uji** | `da92089` | Menambahkan dokumen Test Scenario & Test Case (`PilahIn_TC-TS.xlsx`, `docs/test_cases.md`) terbaru dan memperbarui `README.md` proyek. | `README.md`, `docs/PilahIn_TC-TS.xlsx`, `docs/test_cases.md` |

## Status Kualitas & Pengujian (dari `docs/automated_test_report.md`)

Mengacu pada laporan pengujian otomatis di repo utama (eksekusi tim tanggal **13 Desember 2026**):

| Metrik | Hasil |
|---|---|
| Unit & Widget Test (`test/`) | 37 file, 249 skenario — **224 lulus (89,96%)**, **25 gagal (10,04%)** |
| Integration / E2E (`integration_test/`) | 1 file (`app_e2e_test.dart`, 3 skenario `E2E-01` s.d. `E2E-03`) — `dart analyze` bersih, siap dijalankan di Android |
| Code Coverage | **65,34%** (4.730 / 7.239 baris); `features/voucher` masih **2,2%** (fitur baru) |

**Catatan defect terbuka yang terkait langsung dengan area kontribusi saya (penting untuk tanya jawab expo):**
- **`DEF-01` (High):** `lib/features/voucher/presentation/voucher_provider.dart` memanggil `firebaseFirestoreProvider` untuk user non-tamu tanpa memeriksa `Firebase.apps.isEmpty` (memicu 13 test gagal saat widget test offline).
- **`DEF-02` (Medium):** `lib/features/result/presentation/widgets/guidance_video_card.dart` menginisialisasi `YoutubePlayerController.fromVideoId` tanpa memeriksa `WebViewPlatform.instance` (memicu 11 test gagal di lingkungan headless).
- **`DEF-03` (Low):** Perubahan label `LevelCard` (`'Level Maksimal'` → `'Maksimal'`) belum disinkronkan dengan ekspektasi pada `level_sync_and_card_test.dart` (1 test gagal).

## Dokumen Pendukung di Repo Utama

Berikut pemetaan dokumen teknis pada repository `joenasiq/PilahIn-app` yang menjadi padanan dokumentasi arsitektur, pengujian, dan penggunaan AI:

| Kebutuhan Dokumentasi | Dokumen Padanan di Repo Utama | Keterangan |
|---|---|---|
| **Arsitektur & Skema Data** | [README.md](https://github.com/joenasiq/PilahIn-app/blob/develop/README.md), [docs/database_plan.md](https://github.com/joenasiq/PilahIn-app/blob/develop/docs/database_plan.md), [firebase/firestore.rules](https://github.com/joenasiq/PilahIn-app/blob/develop/firebase/firestore.rules) | Gambaran produk, struktur folder *feature-first*, skema koleksi Firestore (`users/{uid}/{scans,badges,missions,vouchers,meta}`), dan *security rules*. |
| **Pengujian & QA** | [docs/automated_test_report.md](https://github.com/joenasiq/PilahIn-app/blob/develop/docs/automated_test_report.md), [docs/test_cases.md](https://github.com/joenasiq/PilahIn-app/blob/develop/docs/test_cases.md), `docs/PilahIn_TC-TS.xlsx` | Laporan hasil 249 unit/widget test, *code coverage* (65,34%), daftar defect (`DEF-01` s.d. `DEF-03`), serta skenario uji manual. |
| **Panduan Media & Aset** | [docs/media_guide.md](https://github.com/joenasiq/PilahIn-app/blob/develop/docs/media_guide.md) | Standar pengelolaan aset gambar dan media aplikasi. |
| **Pengungkapan Penggunaan AI** | Bagian **Refleksi Individu & Penggunaan AI** di README ini | Rangkuman alat AI yang dipakai, konteks bantuan, dan cara verifikasi kode. |
| **Build / Demo APK** | Build lokal Android (`flutter build apk --release`) | Disiapkan secara lokal di perangkat Android untuk demonstrasi langsung saat Expo. |

## Screenshot Demo

> **Catatan:** Simpan 4 tangkapan layar berikut (menggunakan akun/data demo tanpa informasi pribadi) ke folder `screenshots/` dengan nama file yang sesuai agar otomatis tampil pada tabel di bawah.

| Beranda (Poin & EXP) | Pindai & Panduan Video YouTube |
| :---: | :---: |
| ![Beranda & Poin/EXP](screenshots/pilahin_home.png) | ![Scan & Panduan YouTube](screenshots/pilahin_scan_guidance.png) |
| **Tukar Poin & Voucher** | **Profil & Streak** |
| ![Tukar Poin & Voucher](screenshots/pilahin_voucher.png) | ![Profil & Streak](screenshots/pilahin_profile.png) |

## Refleksi Individu & Penggunaan AI

- **Bukti paling meyakinkan bahwa proyek memenuhi kebutuhan pengguna:**  
  1. **Deteksi sampah *on-device* yang cepat:** Model YOLOv8n TFLite berjalan langsung di perangkat Android untuk mengenali 12 kategori sampah beserta panduan pengolahan (teks dan video YouTube) tanpa ketergantungan server inferensi.
  2. **Keamanan & konsistensi data pengguna:** Pengujian langsung di perangkat nyata (termasuk skenario *uninstall* & *reinstall*) membuktikan bahwa pemisahan saldo `availablePoints` dan `totalPoints` (EXP) serta penyimpanan riwayat voucher di Cloud Firestore (`users/{uid}/vouchers`) menjaga level pengguna tetap utuh dan voucher tidak hilang.
  3. **Verifikasi fungsionalitas:** Sebanyak **224 dari 249 unit/widget test (89,96%)** lulus bersama **65,34% *code coverage*** dan 3 skenario *End-to-End* (`E2E-01` s.d. `E2E-03`) yang siap dijalankan di perangkat Android.

- **Keputusan teknis yang dipertahankan atau diubah:**  
  - **Dipertahankan:** Arsitektur penyimpanan hibrida (Cloud Firestore untuk akun terdaftar dan `SharedPreferences` untuk mode tamu) beserta *auto-merge* progres tamu saat login/daftar layak dipertahankan karena memberikan pengalaman *onboarding* tanpa hambatan sekaligus mencegah kebocoran poin tamu ke sesi berikutnya. Pemisahan `spentPoints` dari `totalPoints` juga dipertahankan agar penukaran voucher tidak menurunkan level/EXP pengguna. Selain itu, penanganan *lifecycle* kamera (`fromLifecycle` guard di `ScanController`) dipertahankan agar kamera langsung aktif begitu izin diberikan.
  - **Perlu segera diperbaiki:** Menambahkan pengecekan `Firebase.apps.isEmpty` pada `voucher_provider.dart` (`DEF-01`), menambahkan *guard/fallback* `WebViewPlatform.instance` pada `guidance_video_card.dart` (`DEF-02`), menyelaraskan ekspektasi teks `'Maksimal'` pada `level_sync_and_card_test.dart` (`DEF-03`), serta menambah unit/widget test untuk modul `features/voucher` (saat ini coverage baru 2,2%).

- **Membedakan fitur yang terlihat berfungsi vs benar-benar teruji:**  
  Fitur yang berjalan mulus saat dicoba langsung di perangkat Android (seperti embed video YouTube dan penukaran voucher ke Firestore) ternyata tetap memicu regresi pada *automated test* (`DEF-01`, `DEF-02`, `DEF-03`) ketika dijalankan di lingkungan *headless*/offline. Pengalaman ini menunjukkan bahwa fitur baru belum bisa dianggap selesai hanya dari pengujian manual di emulator/HP; ia harus dirancang dengan *dependency injection*, *guard* platform, dan *fallback* yang ramah pengujian otomatis sejak awal.

- **Kolaborasi tim & pengungkapan penggunaan AI:**  
  - **Kolaborasi:** Pengembangan dilakukan secara kolaboratif bersama 4 rekan tim melalui alur *branching* dan *Pull Request* ke branch `develop` (termasuk PR #11, #14, dan #15). Pembagian tugas berjalan per fitur dan terintegrasi melalui *review* PR serta dokumen *Test Case* bersama (`docs/test_cases.md` dan `docs/automated_test_report.md`).
  - **Penggunaan AI:** Saya menggunakan asisten AI (**Gemini**) sebagai rekan *debugging* dan perancangan teknis—khususnya untuk menelusuri *race condition* pada *lifecycle* izin kamera (`ScanController`), merancang struktur `FirebaseVoucherRepository` beserta validasi *Security Rules* Firestore, memperbaiki migrasi & pembersihan *ledger* poin tamu, serta membuat animasi notifikasi *unlock* kosmetik berbasis `SlideTransition`.
  - **Cara verifikasi:** Setiap kode yang dihasilkan AI tidak langsung disalin mentah, melainkan diverifikasi melalui `dart analyze` di VS Code, diuji langsung di perangkat Android fisik (termasuk skenario *reinstall*, cabut izin kamera, dan keluar-masuk akun tamu), serta diperiksa struktur datanya secara langsung di **Firebase Console (Firestore Data & Rules)**. Tidak ada kredensial, API key pribadi, maupun data pengguna asli yang dibagikan ke alat AI.

## Checklist Penyerahan Individu

- [x] Melengkapi dokumen `README.md` (ringkasan produk, peran & kontribusi, status pengujian, refleksi individu, dan pengungkapan AI).
- [ ] Tambahkan 4 screenshot aplikasi PilahIn (menggunakan akun/data demo) ke folder `screenshots/` sesuai nama file di atas.
- [ ] Siapkan video demo cadangan / build APK lokal (`flutter build apk --release`) untuk expo.
- [ ] Siapkan jawaban lisan untuk tanya jawab individu (alur data voucher/Firestore, perbaikan izin & flash kamera, migrasi data tamu, serta mitigasi `DEF-01` & `DEF-02`).
- [ ] Kirim *peer assessment* untuk anggota tim selain diri sendiri secara **rahasia** sesuai instruksi dosen.