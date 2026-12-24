# Rafazian Alief Fatah - P14 - Deployment dan Monitoring

## Kandidat Rilis Beta & Telemetry: `campus_notify` (`1.1.0+3`)

Melanjutkan kode awal buatan `opencode` pada `06-week-6-authentication-security-fcm/campus_notify` untuk menyiapkan kandidat rilis beta `1.1.0+3`, melengkapi integrasi **Firebase Crashlytics** (termasuk plugin Gradle Android `3.0.8` dan perbaikan import `FlutterError`) serta **Firebase Analytics** dengan event non-sensitif `beta_feedback_sent`.

Rincian artefak, SHA-256, konfigurasi telemetry, temuan, keputusan rilis (`HOLD`), dan catatan penggunaan AI tersedia di [`docs/release-report.md`](docs/release-report.md).

## Peta File

| File / Folder | Peran |
|---|---|
| `pubspec.yaml` | Versi `1.1.0+3`, dependensi `firebase_crashlytics: ^5.4.1` dan `firebase_analytics: ^12.6.1` |
| `android/build.gradle.kts`, `android/app/build.gradle.kts` | Registrasi & penerapan plugin Gradle `com.google.firebase.crashlytics` v`3.0.8` |
| `lib/core/telemetry/crash_reporting.dart` | Helper pemasangan handler `FlutterError.onError` & `PlatformDispatcher.instance.onError` |
| `lib/core/telemetry/release_telemetry.dart` | Abstraksi `ReleaseTelemetry` & event non-sensitif `beta_feedback_sent` |
| `lib/main.dart` | Pemanggilan `installCrashReporting(...)` setelah `Firebase.initializeApp()` |
| `lib/features/announcements/presentation/pages/announcement_list_page.dart` | Tombol masukan beta (`Icons.feedback_outlined`) yang mencatat `beta_feedback_sent` |
| `test/release_telemetry_test.dart` | Unit & widget test wiring Crashlytics dan event Analytics bebas PII |
| `docs/release-report.md` | Laporan rilis lengkap sesuai tugas Minggu 14 |
| `screenshots/` | Bukti output terminal asli setiap langkah verifikasi + artefak AAB |

## Stack Teknologi

Flutter 3.47.2 / Dart 3.13.2, Android Gradle Plugin 9.1.0, Gradle 9.3.1, Kotlin 2.4.0, Firebase BoM 35.0.0, `firebase_crashlytics: ^5.4.1` (plugin Gradle `3.0.8`), `firebase_analytics: ^12.6.1`, `flutter_riverpod: ^3.4.3`.

## Cara Menjalankan

```powershell
cd 06-week-6-authentication-security-fcm/campus_notify
flutter pub get
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze --fatal-infos
flutter test --coverage --concurrency=1
flutter build appbundle --release
```

## Ringkasan Verifikasi Lokal

| Pemeriksaan | Hasil |
|---|---|
| `flutter pub get` | `Got dependencies!` (`EXIT=0`) |
| `dart format` (`lib test integration_test`) | `Formatted 51 files (0 changed) in 0.28 seconds.` |
| `flutter analyze --fatal-infos` | `No issues found! (ran in 14.8s)` |
| `flutter test --coverage --concurrency=1` | **34/34 passed**, cakupan **341/498 baris (68.5%)** |
| `flutter build appbundle --release` | `app-release.aab` **51.4 MB** (`53,931,871 bytes`, `276.7s`) |
| SHA-256 `app-release.aab` | `F45AAF0311E6432C2E5F2EB8127FA13E417BBB7F924E88D0C0DC40653D39F0F6` |

## Perbaikan dari Kode Awal `opencode`

1. Memperbaiki import pada `lib/core/telemetry/crash_reporting.dart` (`show FlutterError, FlutterErrorDetails`) karena sebelumnya gagal di `flutter analyze` (`undefined_identifier` pada `FlutterError`).
2. Menambahkan plugin Gradle `com.google.firebase.crashlytics` versi `3.0.8` pada `android/build.gradle.kts` dan `android/app/build.gradle.kts` agar integrasi Crashlytics Android aktif saat build release.
3. Membangun ulang `app-release.aab` untuk versi `1.1.0+3` (sebelumnya masih artefak `1.1.0+2` dari Minggu 13).

## Status Distribusi & Keterbatasan

- **Keputusan saat ini: HOLD** (belum diperluas ke beta eksternal/Play Store).
- **Belum ada bukti dashboard Play Console / Firebase Console** karena sesi ini tidak memiliki akses akun console maupun perangkat Android/emulator terhubung (`flutter devices` hanya mendeteksi Windows, Chrome, Edge). Bukti dashboard **tidak dipalsukan**.
- **Blocker sebelum unggah:** `signingConfig` release masih `debug`, `applicationId` masih `com.example.campus_notify`, dan warning KGP muncul pada `firebase_analytics`, `firebase_core`, serta `firebase_crashlytics`.
- **Commit & push:** sengaja **tidak dilakukan** agar pemilik repo dapat meninjau, meng-commit, dan push sendiri.

## Screenshot

### Pemeriksaan Kandidat Rilis & Konfigurasi Telemetry
![Konfigurasi Crashlytics, Analytics & Versi 1.1.0+3](screenshots/week14_telemetry_config.png)
![flutter pub get](screenshots/week14_pub_get.png)
![dart format](screenshots/week14_format.png)
![flutter analyze --fatal-infos](screenshots/week14_analyze.png)
![flutter test --coverage](screenshots/week14_test_coverage.png)

### Build AAB & Artefak
![flutter build appbundle --release](screenshots/week14_build_aab.png)
![Artefak AAB 1.1.0+3 & SHA-256](screenshots/week14_aab_artifact.png)

### Keterbatasan Lingkungan Uji
![flutter devices](screenshots/week14_devices.png)

### Referensi Aplikasi (dari minggu sebelumnya)
![Testing campus_notify](screenshots/testing_campus_notify.png)
![FCM console test](screenshots/fcm-console-test.png)

## Refleksi

- **Bukti apa yang diperlukan sebelum memperluas distribusi beta?**  
  Build AAB release yang bertanda tangan keystore produksi, hasil CI hijau pada commit yang ditandai tag, bukti instalasi dan uji alur utama pada perangkat Android nyata oleh tester internal, verifikasi event Analytics (`beta_feedback_sent`) serta error non-fatal di dashboard Firebase, dan tingkat crash-free yang stabil tanpa issue fatal baru.
- **Bagaimana Anda memutuskan untuk menahan atau melanjutkan rilis?**  
  Rilis ditahan (*HOLD*) bila ditemukan blocker rilis (seperti signing debug, `applicationId` placeholder, crash fatal pada alur utama, atau telemetry belum terverifikasi). Rilis hanya dilanjutkan jika bukti stack trace dan reproduksi menunjukkan masalah utama sudah diperbaiki pada build number baru.
- **Data apa yang tidak perlu dikirim ke layanan monitoring?**  
  Email, nomor telepon, NIK, password, API key, token FCM/autentikasi, URL privat, isi formulir/pesan AI pengguna, serta data pribadi atau rahasia produksi lainnya — cukup kirim event agregat dan parameter teknis non-sensitif seperti `screen_name`.

