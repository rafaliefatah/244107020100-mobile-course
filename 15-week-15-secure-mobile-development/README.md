# Rafazian Alief Fatah - P15 - Secure Mobile Development

## Security Review & Hardening: `campus_notify` (`1.1.0+3`)

Meninjau keamanan `06-week-6-authentication-security-fcm/campus_notify` menggunakan kerangka **OWASP Mobile Top 10 (2024)**, menerapkan perbaikan *hardening* nyata pada kode dan konfigurasi Android, menambahkan **7 unit test keamanan negatif/positif**, menguji build release ter-obfuscation, serta mendokumentasikan threat model, temuan, dan risk register.

### Dokumen Utama
- [`docs/threat-model.md`](docs/threat-model.md) — 4 pertanyaan threat model, 7 aset kritis, jalur serangan, dan risiko awal.
- [`docs/security-review.md`](docs/security-review.md) — temuan `SEC-001` s/d `SEC-007`, bukti sebelum/sesudah, hasil verifikasi, dan *AI Verification Checklist*.
- [`docs/risk-register.md`](docs/risk-register.md) — risiko `R1` s/d `R11`, status mitigasi, risiko sisa, dan keputusan penerimaan risiko (`HOLD` untuk blocker signing & `applicationId`).

## Peta File

| File / Folder | Peran |
|---|---|
| `android/app/src/main/AndroidManifest.xml` | `allowBackup="false"`, `usesCleartextTraffic="false"`, `networkSecurityConfig` |
| `android/app/src/main/res/xml/network_security_config.xml` | Tolak trafik HTTP cleartext, hanya percaya CA `system` |
| `lib/core/security/network_security.dart` | `defaultApiBaseUrl`, `validateHttpsBaseUrl()`, dan `buildPinnedDio()` fail-closed |
| `lib/core/security/log_sanitizer.dart` | `redactSensitiveData()` & `safeDebugLog()` (khusus `kDebugMode`) |
| `lib/core/network/dio_provider.dart` | Menggunakan `buildPinnedDio(baseUrl: defaultApiBaseUrl)` |
| `lib/features/auth/data/data_sources/token_local_data_source.dart` | `AndroidOptions()` v11 eksplisit + `clear()` hanya hapus kunci sesi |
| `lib/features/ai_assistant/data/data_sources/ai_api_key_data_source.dart` | `AndroidOptions()` v11 eksplisit |
| `lib/features/announcements/presentation/pages/announcement_list_page.dart` | `_FcmTokenBanner` dibatasi `if (kDebugMode)` |
| `.gitignore` | Mengecualikan `*.jks`, `*.keystore`, `key.properties`, `.env`, `.env.*`, `/build/symbols/` |
| `test/security_hardening_test.dart` | 7 test verifikasi scoping storage, HTTPS/pinning fail-closed, dan redaksi log |
| `screenshots/` | Bukti output terminal asli, pemindaian statis, `pub outdated`, APK obfuscated, dan referensi aplikasi |

## Cara Menjalankan

```powershell
cd 06-week-6-authentication-security-fcm/campus_notify
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze --fatal-infos
flutter test --coverage --concurrency=1
flutter pub outdated
flutter build apk --release --obfuscate --split-debug-info=build/symbols
```

## Ringkasan Verifikasi Lokal

| Pemeriksaan | Hasil |
|---|---|
| `dart format` (`lib test integration_test`) | `Formatted 54 files (0 changed) in 0.35 seconds.` (`EXIT=0`) |
| `flutter analyze --fatal-infos` | `No issues found! (ran in 18.3s)` (`EXIT=0`) |
| `flutter test --coverage --concurrency=1` | **41/41 passed**, cakupan **379/541 baris (70.1%)** (`EXIT=0`) |
| Static secret & cleartext scan (`lib/`) | **0** secret hardcoded, **0** URL `http://` (`40` false positive terverifikasi) |
| `flutter pub outdated` | `33` upgradable, `17` major constrained, `dev_dependencies` mutakhir |
| `flutter build apk --release --obfuscate --split-debug-info=build/symbols` | `app-release.apk` **48.5 MB** (`50,900,103 bytes`, `242.3s`, `EXIT=0`) |
| SHA-256 `app-release.apk` | `6FAA863AE971BF52DB06FC9B2A4FB6C8277403DCC433CACEB775552021A2A9B0` |
| Merged release manifest | `allowBackup="false"`, `usesCleartextTraffic="false"`, `networkSecurityConfig="@xml/network_security_config"` |
| `build/symbols/` (gitignored) | `arm` (2.28 MB), `arm64` (2.67 MB), `x64` (2.67 MB) |

## Screenshot

### Ringkasan Hardening & Pemeriksaan Statis
![Ringkasan Hardening Keamanan](screenshots/week15_hardening_summary.png)
![dart format](screenshots/week15_format.png)
![flutter analyze --fatal-infos](screenshots/week15_analyze.png)
![flutter test --coverage](screenshots/week15_test_coverage.png)
![Static secret & cleartext scan](screenshots/week15_secret_scan.png)
![flutter pub outdated](screenshots/week15_pub_outdated.png)

### Build Release Ter-Obfuscation & Verifikasi APK
![flutter build apk --release --obfuscate](screenshots/week15_build_obfuscated.png)
![Verifikasi APK Obfuscated, Manifest & Split Symbols](screenshots/week15_artifact_symbols.png)

### Referensi Aplikasi (dari minggu sebelumnya)
![Testing campus_notify](screenshots/testing_campus_notify.png)
![FCM console test](screenshots/fcm-console-test.png)

## Refleksi

- **Risiko keamanan paling berdampak:** Penyimpanan & kebocoran kredensial (token sesi dan API key AI) serta otorisasi sisi klien (`M1`, `M3`, `M9`), karena sekali bocor atau terlewati, penyerang dapat mengambil alih sesi atau menyalahgunakan kuota API.
- **Kontrol yang gagal/belum ada & prioritas perbaikan:** Sebelum *hardening*, `AndroidManifest.xml` belum menutup `allowBackup`/cleartext, `TokenLocalDataSource.clear()` memakai `deleteAll()`, `dioProvider` belum menolak HTTP cleartext, dan banner token FCM tidak dijaga `kDebugMode`. Semua diperbaiki sesuai prioritas risiko tinggi/sedang sebelum membangun APK obfuscated.
- **Bagian saran/contoh yang ditolak setelah verifikasi:** Contoh `AndroidOptions(encryptedSharedPreferences: true)` ditolak karena tidak lagi valid pada `flutter_secure_storage` v11.2.0 (default v11 sudah menggunakan RSA-OAEP + AES-GCM). Pinning sertifikat aktif juga ditunda hingga domain/CA backend produksi nyata tersedia agar tidak mengunci koneksi secara keliru.
- **Risiko sisa yang diterima & justifikasi:** Upgrade major FlutterFire (`R9`) diterima sementara untuk menjaga stabilitas menjelang akhir semester dengan rencana sprint pemeliharaan terpisah. Autentikasi mock & penyimpanan API key di perangkat (`R10`) diterima hanya dalam lingkup prototipe akademik — **tidak** untuk produksi. Blocker signing `debug` (`R7`) dan `applicationId` placeholder (`R8`) **tidak diterima** untuk rilis publik (status tetap **HOLD**).

## Catatan Pengumpulan
- Tidak ada `git commit` maupun `git push` yang dilakukan sesuai instruksi pemilik repo.
- Tidak ada `google-services.json`, folder `build/`, maupun file simbol `build/symbols/` yang disalin ke folder tugas.

