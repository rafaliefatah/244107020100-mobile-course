# Laporan Rilis Beta & Monitoring — Minggu 14

**Target aplikasi:** `06-week-6-authentication-security-fcm/campus_notify`  
**Versi kandidat rilis:** `1.1.0+3` (`versionName 1.1.0`, `versionCode 3` di `pubspec.yaml`)  
**Commit dasar (HEAD):** `202e641d49b32bbf382c652c2470e25938173044` (`feat: week 13 CI/CD dan automation`) + perubahan kerja lokal yang belum di-commit/push sesuai ketentuan tugas  
**Artefak lokal:** `build/app/outputs/bundle/release/app-release.aab` (gitignored, tidak disalin ke repo)

## 1. Ringkasan Kandidat Rilis

| Item | Nilai |
|---|---|
| Versi aplikasi | `1.1.0+3` (naik build number `+2` → `+3` dari Minggu 13) |
| Ukuran AAB | `53,931,871 bytes` (`51.4 MB`) |
| Waktu build | `2026-12-24 20:49:45 +07:00` (`276.7s`) |
| SHA-256 AAB | `F45AAF0311E6432C2E5F2EB8127FA13E417BBB7F924E88D0C0DC40653D39F0F6` |
| Signing config | `signingConfigs.getByName("debug")` (`android/app/build.gradle.kts:39`) — **belum layak rilis Play Store** |
| Application ID | `com.example.campus_notify` (`android/app/build.gradle.kts:22`) — **masih placeholder** |

### Catatan rilis (`1.1.0+3`)
- Menambahkan paket `firebase_crashlytics: ^5.4.1` dan `firebase_analytics: ^12.6.1`.
- Mengonfigurasi plugin Gradle `com.google.firebase.crashlytics` versi `3.0.8` di `android/build.gradle.kts` dan `android/app/build.gradle.kts` (kompatibel dengan AGP `9.1.0` & Gradle `9.3.1`).
- Memasang handler error fatal global (`FlutterError.onError` dan `PlatformDispatcher.instance.onError`) setelah `Firebase.initializeApp()` melalui helper `installCrashReporting()` di `lib/core/telemetry/crash_reporting.dart`.
- Menambahkan abstraksi `ReleaseTelemetry` (`lib/core/telemetry/release_telemetry.dart`) dan tombol aksi masukan beta (`Icons.feedback_outlined`) di `AnnouncementListPage` yang mengirim event non-sensitif `beta_feedback_sent` dengan parameter `{'screen_name': 'home'}`.
- Menambahkan 2 pengujian unit/widget baru di `test/release_telemetry_test.dart` untuk memverifikasi wiring Crashlytics dan event Analytics bebas PII.

## 2. Hasil Pemeriksaan & Build Lokal

Semua pemeriksaan dijalankan di `06-week-6-authentication-security-fcm/campus_notify` pada working tree saat ini:

| Langkah | Perintah | Hasil |
|---|---|---|
| Dependensi | `flutter pub get` | `Got dependencies!` (`EXIT=0`) |
| Format | `dart format --output=none --set-exit-if-changed lib test integration_test` | `Formatted 51 files (0 changed) in 0.28 seconds.` (`EXIT=0`) |
| Analisis statis | `flutter analyze --fatal-infos` | `No issues found! (ran in 14.8s)` (`EXIT=0`) |
| Test + coverage | `flutter test --coverage --concurrency=1` | **34/34 passed**, `coverage/lcov.info` = **341/498 baris (68.5%)** (`EXIT=0`) |
| Build AAB release | `flutter build appbundle --release` | `√ Built build\app\outputs\bundle\release\app-release.aab (51.4MB)` dalam `276.7s` (`EXIT=0`) |

Catatan `dart format`: memakai cakupan `lib test integration_test` untuk menghindari batas panjang path Windows pada direktori `build/` setelah build Android (seperti didokumentasikan pada Minggu 13). Pada CI `ubuntu-latest`, `dart format .` tetap aman karena dijalankan sebelum step build.

## 3. Konfigurasi Telemetry (Crashlytics & Analytics)

### A. Crashlytics (`lib/core/telemetry/crash_reporting.dart` & `lib/main.dart`)
- Dipasang segera setelah `await Firebase.initializeApp();` di `main()`:
  - `FlutterError.onError` → `FirebaseCrashlytics.instance.recordFlutterFatalError`
  - `PlatformDispatcher.instance.onError` → `FirebaseCrashlytics.instance.recordError(error, stack, fatal: true)` dan mengembalikan `true` agar error tertangani oleh handler.
- Plugin Gradle `com.google.firebase.crashlytics` v`3.0.8` diterapkan pada modul `:app` agar mapping/build ID Crashlytics terintegrasi saat build Android.
- **Perbaikan bug dari kode awal opencode:** import di `lib/core/telemetry/crash_reporting.dart` semula hanya `show FlutterErrorDetails`, sehingga memicu error analisis `undefined_identifier` pada `FlutterError.onError`. Diperbaiki menjadi `show FlutterError, FlutterErrorDetails`, lalu diverifikasi lulus `flutter analyze --fatal-infos` dan 34/34 test.

### B. Analytics (`lib/core/telemetry/release_telemetry.dart`)
| Nama Event | Pemicu | Parameter | Arti | Privasi |
|---|---|---|---|---|
| `beta_feedback_sent` | Ketuk ikon `Icons.feedback_outlined` (*Kirim masukan beta*) di AppBar `Beranda` | `screen_name` (`'home'`) | Mencatat bahwa pengguna menekan aksi masukan beta dari layar tertentu | Tidak mengirim email, token FCM, isi form, nama pengguna, atau ID pribadi |

`FirebaseReleaseTelemetry` juga menangani `MissingPluginException` dengan aman agar pemanggilan di lingkungan tanpa plugin native tidak menjatuhkan UI.

## 4. Bukti Distribusi & Pengujian Perangkat (Status Jujur)

- **Distribusi Play Console / Firebase App Distribution:** **Belum dilakukan di sesi ini.** Lingkungan ini tidak memiliki akses akun Google Play Console maupun autentikasi Firebase App Distribution, dan sesuai ketentuan tugas tidak dilakukan commit/push maupun pembuatan bukti dashboard palsu.
- **Perangkat uji Android:** Hasil `flutter devices` hanya mendeteksi **Windows (desktop)**, **Chrome (web)**, dan **Edge (web)** — tidak ada perangkat Android fisik atau emulator yang terhubung. Oleh karena itu:
  - Pengujian langsung alur `beta_feedback_sent` di DebugView Firebase Analytics belum terekam.
  - Uji error non-fatal/crash fatal pada dashboard Firebase Crashlytics belum terekam.
  - Pembuatan bukti screenshot dashboard **sengaja tidak dipalsukan**.

### Checklist distribusi internal yang siap dijalankan pemilik repo
1. Ganti `signingConfig` debug di `android/app/build.gradle.kts` dengan keystore rilis yang disimpan di luar repo (atau GitHub Actions Secrets).
2. Finalisasi `applicationId` unik dan perbarui `google-services.json` bila ID berubah.
3. Commit & push perubahan, pastikan GitHub Actions hijau, dan buat tag rilis `v1.1.0+3` pada commit yang lulus.
4. Bangun AAB release bertanda tangan produksi, lalu unggah ke **Google Play Console → Internal testing** (atau **Firebase App Distribution** sebagai alternatif privat).
5. Undang tester menggunakan daftar email terbatas; bagikan tautan opt-in hanya kepada tester.
6. Jalankan di perangkat Android uji: tekan ikon *Kirim masukan beta* di Beranda, verifikasi event `beta_feedback_sent` (`screen_name: home`) di Firebase Analytics DebugView, dan kirim 1 error non-fatal uji untuk memverifikasi versi `1.1.0+3` di dashboard Crashlytics.
7. Catat bukti nyata (perangkat, versi OS, versi build, hasil aktual, dan screenshot yang sudah disamarkan dari PII/token).

## 5. Temuan, Dampak, Keputusan, dan Langkah Berikutnya

| ID | Temuan | Dampak | Status / Tindak Lanjut |
|---|---|---|---|
| F1 | `FlutterError` belum di-import pada `crash_reporting.dart` (kode awal opencode) | Gagal kompilasi & gagal `flutter analyze` | **Selesai** — diperbaiki dan lulus 34/34 test + build AAB |
| F2 | Plugin Gradle `com.google.firebase.crashlytics` belum ditambahkan di `android/` | Upload simbol/mapping & integrasi Crashlytics Android belum lengkap | **Selesai** — ditambahkan versi `3.0.8` (terverifikasi sukses pada `bundleRelease`) |
| F3 | Signing release masih memakai `debug` keystore | Play Console menolak AAB debug-signed; tidak aman untuk distribusi beta eksternal | **Blocker rilis** — pindahkan ke keystore rilis via Secrets sebelum unggah |
| F4 | `applicationId` masih `com.example.campus_notify` | Bentrok identitas paket jika dirilis ke Play Store | **Blocker rilis** — tentukan ID unik & sinkronkan `google-services.json` |
| F5 | Warning KGP pada `firebase_analytics`, `firebase_core`, dan `firebase_crashlytics` | Belum memblokir build saat ini, tetapi versi Flutter mendatang akan gagal bila plugin masih memakai Kotlin Gradle Plugin lama | **Pantau** — jadwalkan upgrade plugin FlutterFire yang mendukung Built-in Kotlin |
| F6 | Tidak ada perangkat Android & akses Play Console/Firebase Console di sesi ini | Event Analytics & laporan Crashlytics belum terverifikasi end-to-end di dashboard | **Perlu verifikasi manual** oleh pemilik repo sebelum memperluas distribusi |

### Keputusan Rilis Saat Ini: **HOLD (Tahan Perluasan Distribusi)**
Rilis `1.1.0+3` **lolos gerbang kualitas lokal** (format, analisis statis, 34/34 test, build AAB `51.4 MB`), tetapi **belum layak diperluas** ke beta publik/Play Store sampai blocker F3 (signing key rilis), F4 (`applicationId`), dan F6 (verifikasi instalasi + dashboard Crashlytics/Analytics pada perangkat uji nyata) diselesaikan.

## 6. Catatan Penggunaan AI & Sanitasi Log

### Konteks yang diberikan ke AI
- Ringkasan output terminal terstruktur dari `flutter pub get`, `dart format`, `flutter analyze --fatal-infos`, `flutter test --coverage`, dan `flutter build appbundle --release`.
- Potongan konfigurasi `android/build.gradle.kts`, `android/app/build.gradle.kts`, `lib/main.dart`, `lib/core/telemetry/*.dart`, serta `test/release_telemetry_test.dart`.

### Data yang disamarkan / tidak dikirim ke AI maupun layanan monitoring
- Tidak mengirim `google-services.json` penuh, keystore/password, API key Gemini, token FCM aktual, email mahasiswa/tester, maupun payload catatan pribadi.
- Dalam `release_telemetry_test.dart`, verifikasi eksplisit memastikan parameter event `beta_feedback_sent` tidak memuat token (`test-token`) maupun karakter email (`@`).

### Cara memverifikasi saran AI
- **Hipotesis AI:** Error `undefined_identifier` pada `crash_reporting.dart` disebabkan klausa `show` tidak menyertakan `FlutterError`; plugin `com.google.firebase.crashlytics` v`3.0.8` dibutuhkan untuk kompatibilitas AGP `9.1.0`.
- **Verifikasi nyata:** Setelah perbaikan diterapkan, dijalankan ulang `dart format` (0 berubah), `flutter analyze --fatal-infos` (`No issues found!`), `flutter test --coverage --concurrency=1` (34/34 lulus), dan `flutter build appbundle --release` (`app-release.aab` 51.4 MB, `EXIT=0`).
- Untuk verifikasi runtime (dashboard Crashlytics & Analytics), tetap wajib diuji ulang pada perangkat Android nyata oleh pemilik repo.

