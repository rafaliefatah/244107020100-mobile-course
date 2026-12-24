# Laporan CI/CD — Minggu 13

**Workflow utama:** `.github/workflows/flutter-ci.yml` (root repo dan salinan identik di folder tugas).  
**Target:** `06-week-6-authentication-security-fcm/campus_notify`  
**Versi yang disiapkan:** `1.1.0+2` (`versionName 1.1.0`, `versionCode 2` dari `pubspec.yaml`), tag yang disarankan `v1.1.0` pada commit hijau.

## Alur pipeline (commit → artefak)

1. `push` ke `main`, `pull_request` ke `main`, atau `workflow_dispatch` memicu workflow.
2. `permissions: contents: read` (minimum; tidak ada izin tulis/token).
3. `concurrency` membatalkan run lama pada ref yang sama agar runner tidak menumpuk.
4. `actions/checkout@v4` → `actions/setup-java@v4` (Temurin 17, sesuai Gradle 9.3.1 & `JavaVersion.VERSION_17` di `android/app/build.gradle.kts`) → `subosito/flutter-action@v2` (`stable`).
5. `flutter pub get` → `dart format --output=none --set-exit-if-changed .` → `flutter analyze --fatal-infos` → `flutter test --coverage`.
6. Bila hijau: `flutter build apk --release` → `flutter build appbundle --release`.
7. `actions/upload-artifact@v4` mengunggah `android-builds` (`if-no-files-found: error`, `retention-days: 7`).

`path` pada `upload-artifact@v4` ditulis relatif terhadap root workspace (`06-week-6-.../build/...`) karena input `path` action tidak mengikuti `defaults.run.working-directory`. Urutan format **sebelum** build juga penting agar direktori `build/` hasil Gradle yang berisi file `.dart` sementara tidak ikut dipindai `dart format .`.

## Bukti verifikasi lokal (perintah identik dengan step workflow)

Semua perintah dijalankan di `06-week-6-authentication-security-fcm/campus_notify` pada commit kerja saat ini:

| Step | Hasil |
|---|---|
| `flutter pub get` | `Got dependencies!` |
| `dart format --output=none --set-exit-if-changed lib test integration_test` | 48 files, 0 changed |
| `flutter analyze --fatal-infos` | `No issues found! (ran in 91.2s)` |
| `flutter test --coverage --concurrency=1` | **32/32 passed**, `coverage/lcov.info` = **331/481 baris (68.8%)** |
| `flutter build apk --release` | `√ Built build\app\outputs\flutter-apk\app-release.apk (51.2MB)` (273.2s) |
| `flutter build appbundle --release` | `√ Built build\app\outputs\bundle\release\app-release.aab (50.9MB)` (48.1s) |

### Artefak lokal (gitignored via `campus_notify/.gitignore:33:/build/`)

| Artefak | Ukuran | SHA-256 |
|---|---|---|
| `build/app/outputs/flutter-apk/app-release.apk` | 53,711,799 bytes | `2DD83C9F5AF35994012DF71F35F25A76B256C27F020E0C0FEA16B41D6FB57CC5` |
| `build/app/outputs/bundle/release/app-release.aab` | 53,403,121 bytes | `77D1C5F8DFC2E2DADD5A902BF33C2381A77BDBA05B4D32A28E2CD294062135E7` |

Artefak tidak disalin ke repo agar tidak menambah ~102 MB biner; pada GitHub Actions artefak disimpan oleh `upload-artifact@v4` selama 7 hari dan dapat diunduh dari tab **Actions → run → Artifacts**.

## Catatan lokal: `dart format .` setelah build di Windows

Saat `dart format --output=none --set-exit-if-changed .` dijalankan **setelah** build Android di Windows, pemindai menabrak path dalam `build/firebase_core/.transforms/.../bundleLibRuntimeToDirDebug_global-synthetics/...` dan gagal dengan `PathNotFoundException` (batas panjang path Windows). Ini **tidak** terjadi di workflow karena: (1) runner `ubuntu-latest` tidak memiliki batas MAX_PATH tersebut, dan (2) step format berada sebelum step build sehingga `build/` belum ada pada checkout bersih. Untuk pemeriksaan lokal pasca-build, gunakan `dart format --output=none --set-exit-if-changed lib test integration_test`.

## Versioning

`pubspec.yaml`: `version: 1.1.0+2`. Minor naik dari `1.0.0` karena fitur Asisten AI, optimasi performa, dan pengujian QA ditambahkan dengan kompatibilitas mundur; build number `+1 → +2` untuk unggahan baru. Tag `v1.1.0` sebaiknya dibuat **setelah** commit workflow lolos seluruh step CI. `android/app/build.gradle.kts` membaca `versionCode = flutter.versionCode` dan `versionName = flutter.versionName` sehingga APK/AAB otomatis mengikuti versi ini.

## Risiko keamanan yang masih perlu ditangani

| Risiko | Bukti | Tindakan |
|---|---|---|
| **Release APK/AAB ditandatangani kunci debug** | `android/app/build.gradle.kts:38` `signingConfig = signingConfigs.getByName("debug")` | Tidak layak distribusi Play Store. Siapkan keystore rilis, simpan di GitHub Actions **Secrets** (mis. `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`), dan batasi job signing hanya pada `push`/tag rilis — jangan pada PR dari fork. |
| **Application ID placeholder** | `android/app/build.gradle.kts:21` `com.example.campus_notify` | Ganti ke ID unik sebelum rilis; perubahan ID memengaruhi `google-services.json` dan identitas aplikasi. |
| **`google-services.json` ikut ter-commit** | `android/app/google-services.json` | Berisi konfigurasi klien Firebase (API key Android bersifat publik), bukan server secret; tetap pastikan Firebase Security Rules & App Check aktif, dan jangan menaruh `service-account.json` di repo. |
| **Nilai `--dart-define` bukan secret** | Panduan codelab | Dapat diekstrak dari biner klien. Gemini API key saat ini disimpan di `flutter_secure_storage` pengguna, bukan di kode/workflow; jangan menyuntikkan token privat lewat `--dart-define`. |
| **PR dari fork tidak mendapat Secrets** | `pull_request` + `contents: read` | Workflow ini sengaja tidak butuh secret, sehingga aman untuk PR fork; pekerjaan rilis bertanda tangan harus dipisah dari event PR. |
| **Peringatan plugin KGP** | Log build: `firebase_core` masih memakai Kotlin Gradle Plugin | Perlu upgrade plugin ke versi Built-in Kotlin sebelum Flutter masa depan memblokir build; saat ini masih warning, bukan kegagalan. |

## Menjalankan workflow di GitHub (butuh commit/push oleh pemilik repo)

Sesuai ketentuan tugas, tidak ada commit maupun push yang dilakukan di sesi ini. Setelah Anda commit & push `.github/workflows/flutter-ci.yml`:

1. Buka tab **Actions** → pilih **Flutter CI** → buka run terbaru (atau buka PR ke `main`).
2. Periksa tiap step; pastikan kegagalan test membuat job gagal (`flutter analyze --fatal-infos` & `flutter test --coverage` sebelum build).
3. Unduh artefak `android-builds` (`app-release.apk` + `app-release.aab`) dan catat SHA commit yang menghasilkan artefak tersebut, lalu buat tag `v1.1.0` pada commit tersebut.
