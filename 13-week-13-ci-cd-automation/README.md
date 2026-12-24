# Rafazian Alief Fatah - P13 - CI/CD dan Otomatisasi

## Pipeline GitHub Actions: `campus_notify`

Menyiapkan `.github/workflows/flutter-ci.yml` untuk menjalankan **format → analisis statis → test + coverage → build APK/AAB → unggah artefak** secara otomatis pada `push` ke `main`, `pull_request` ke `main`, dan `workflow_dispatch`, dengan izin minimum `contents: read` serta `concurrency` yang membatalkan run lama.

**Versi berikutnya:** `1.1.0+2` di `pubspec.yaml` (`versionName 1.1.0`, `versionCode 2`), tag `v1.1.0` pada commit yang lolos CI. Rincian alur, hash artefak, dan risiko keamanan: [`docs/ci-cd-report.md`](docs/ci-cd-report.md).

## Peta file

| File | Peran |
|---|---|
| `.github/workflows/flutter-ci.yml` | Workflow utama (identik dengan root repo) |
| `pubspec.yaml` | Versi `1.1.0+2`, dev dependency `integration_test` |
| `lib/`, `test/`, `integration_test/` | Salinan sumber & 32 test yang diverifikasi pipeline |
| `docs/ci-cd-report.md` | Laporan lengkap: step, bukti lokal, artefak, versioning, risiko |
| `screenshots/` | Bukti output terminal asli setiap step + kendala Windows |

## Stack Teknologi

GitHub Actions (`actions/checkout@v4`, `actions/setup-java@v4` Temurin 17, `subosito/flutter-action@v2`, `actions/upload-artifact@v4`), Flutter 3.47.2 / Dart 3.13.2, Gradle 9.3.1 (wrapper), Android SDK 36.

## Cara Menjalankan

```powershell
cd 06-week-6-authentication-security-fcm/campus_notify
flutter pub get
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze --fatal-infos
flutter test --coverage --concurrency=1
flutter build apk --release
flutter build appbundle --release
```

Setelah commit & push ke GitHub, buka **Actions → Flutter CI** untuk melihat tiap step dan mengunduh artefak `android-builds` (`app-release.apk`, `app-release.aab`, `retention-days: 7`).

## Hasil Verifikasi Lokal (step identik dengan workflow)

| Pemeriksaan | Hasil |
|---|---|
| `flutter pub get` | `Got dependencies!` |
| `dart format` (48 file) | 0 changed |
| `flutter analyze --fatal-infos` | `No issues found! (ran in 91.2s)` |
| `flutter test --coverage` | **32/32 passed**, cakupan **331/481 baris (68.8%)** |
| `flutter build apk --release` | `app-release.apk` 51.2 MB / 53,711,799 bytes (273.2s) |
| `flutter build appbundle --release` | `app-release.aab` 50.9 MB / 53,403,121 bytes (48.1s) |

Kedua artefak **gitignored** (`campus_notify/.gitignore:33:/build/`), tidak disalin ke repo agar tidak menambah ~102 MB biner; SHA-256 tercatat di `docs/ci-cd-report.md`. Pada CI, keduanya disimpan sebagai artefak `android-builds` oleh `upload-artifact@v4`.

## Temuan Belum Terselesaikan

- **Belum ada run GitHub Actions / bukti commit PR** karena sesuai ketentuan tugas tidak dilakukan commit maupun push; workflow dan seluruh step-nya sudah diverifikasi lokal secara identik. PEMILIK REPO perlu commit + push `.github/workflows/flutter-ci.yml`, lalu meninjau tab **Actions**, mengunduh artefak, dan membuat tag `v1.1.0`.
- **`dart format .` lokal pasca-build Windows gagal** (`PathNotFoundException` pada `build/firebase_core/.transforms/...` akibat batas panjang path Windows). Workflow tetap memakai `.` karena berjalan di `ubuntu-latest` dengan urutan format **sebelum** build; untuk pengecekan lokal setelah build pakai `lib test integration_test`.
- **Rilis belum siap dipublikasikan:** `android/app/build.gradle.kts:38` masih memakai `signingConfigs.getByName("debug")` untuk release, `applicationId` masih `com.example.campus_notify`, dan `firebase_core` masih memunculkan warning KGP. Material signing harus masuk GitHub Actions Secrets pada workflow rilis terpisah, bukan di PR fork.

## Screenshot

### Workflow & Pemeriksaan
![flutter-ci.yml](screenshots/week13_workflow.png)
![flutter pub get](screenshots/week13_pub_get.png)
![dart format](screenshots/week13_format.png)
![flutter analyze --fatal-infos](screenshots/week13_analyze.png)
![flutter test --coverage](screenshots/week13_test_coverage.png)

### Build & Artefak
![flutter build apk --release](screenshots/week13_build_apk.png)
![flutter build appbundle --release](screenshots/week13_build_aab.png)

### Catatan Kendala Windows
![dart format . pasca-build](screenshots/week13_format_caveat.png)

### Aplikasi
![Testing campus_notify](screenshots/testing_campus_notify.png)
![FCM console test](screenshots/fcm-console-test.png)

## Refleksi

- **Masalah yang tertangkap sebelum merge:** pelanggaran format (`--set-exit-if-changed`), info/warning statis (`--fatal-infos`), regresi 32 test, dan kegagalan build Android/Gradle — semuanya berjalan otomatis sebelum kode masuk `main`.
- **Informasi untuk menyelidiki build gagal:** log per step di tab Actions (urutan step yang gagal), output `flutter analyze`, ringkasan test yang gagal + `coverage/lcov.info`, serta SHA commit yang memicu run agar dapat direproduksi secara lokal.
- **Yang masih butuh persetujuan/manual:** peninjauan APK/AAB hasil unduhan pada perangkat nyata, penggantian signing debug → keystore rilis lewat Secrets, finalisasi `applicationId`/`google-services.json`, pengecekan izin & kebijakan Play Store, serta penandaan tag `v1.1.0` setelah CI hijau. Workflow ini belum mengunggah ke Play Store.
