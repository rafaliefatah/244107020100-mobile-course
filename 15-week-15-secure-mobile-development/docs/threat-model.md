# Threat Model — `campus_notify` (Minggu 15)

**Ruang lingkup:** `06-week-6-authentication-security-fcm/campus_notify` (versi `1.1.0+3`, Flutter/Android).  
**Kerangka kerja:** OWASP Mobile Top 10 (2024).  
**Prinsip dasar:** *Jangan mempercayai klien* — otorisasi final dan rahasia server tidak boleh bergantung pada kode atau penyimpanan di perangkat pengguna.

## 1. Empat Pertanyaan Dasar

1. **Apa yang dilindungi?** Token sesi (access/refresh), kunci API AI milik pengguna, token perangkat FCM, data akademik/catatan lokal, kredibilitas notifikasi pengumuman, dan integritas binary aplikasi.
2. **Siapa yang berpotensi menyalahgunakan?** Penyerang dengan akses fisik ke perangkat (hilang/di-*root*), penyerang jaringan pada Wi-Fi publik (MitM), pihak ketiga melalui dependensi usang (*supply chain*), serta pengguna iseng yang membongkar APK.
3. **Bagaimana jalur serangannya?** Penyimpanan lokal & backup Android, lalu lintas jaringan tanpa TLS/pinning, log debug & tangkapan layar, riwayat Git / file konfigurasi, dan *reverse engineering* binary release tanpa obfuscation.
4. **Kontrol apa yang tersedia?** `flutter_secure_storage` (Android KeyStore + AES-GCM), `network_security_config.xml` + `allowBackup="false"`, `buildPinnedDio` (HTTPS enforcement + dukungan pinning), redaksi log & guard `kDebugMode`, obfuscation + split debug symbols, serta higiene `.gitignore`.

## 2. Tabel Aset, Ancaman, Kontrol, dan Risiko Awal

| ID | Aset | Ancaman Utama (OWASP 2024) | Jalur Serangan | Kontrol Sebelum Hardening | Risiko Awal | Kontrol Setelah Hardening |
|---|---|---|---|---|---|---|
| A1 | Access token & refresh token sesi | Pencurian sesi / penghapusan kunci lain yang tak sengaja (M1, M9) | Backup Android terbuka, perangkat di-*root*, atau bug `deleteAll()` saat logout | `FlutterSecureStorage` default tanpa `allowBackup="false"`; `clear()` memanggil `deleteAll()` | **Tinggi** | `AndroidOptions()` eksplisit (v11: RSA-OAEP + AES-GCM, `migrateWithBackup: false`), `allowBackup="false"`, dan `clear()` dibatasi hanya pada `access_token` & `refresh_token` |
| A2 | API key AI (`ai_api_key`) | Kebocoran kunci atau terhapus saat logout (M1, M9) | Ekstraksi backup, log/error verbose, `TokenLocalDataSource.deleteAll()` | Disimpan di `FlutterSecureStorage` default; rawan ikut terhapus saat logout | **Tinggi** | `AndroidOptions()` eksplisit; tidak ikut terhapus saat logout; pola `AIza...` & `x-goog-api-key` disamarkan di `log_sanitizer.dart` |
| A3 | Token perangkat FCM | Penyalahgunaan target notifikasi / eksposur identitas perangkat (M6, M8) | Ditampilkan pada banner `FCM Token (Debug)` di semua build termasuk release | `_FcmTokenBanner` dirender tanpa cek `kDebugMode` | **Sedang** | Banner hanya dirender saat `kDebugMode == true`; `fcm_token` disamarkan pada `redactSensitiveData()` |
| A4 | Komunikasi API & pengumuman | Penyadapan MitM atau downgrade ke HTTP cleartext (M5, M8) | Tidak ada `network_security_config.xml`; `usesCleartextTraffic` belum eksplisit `false`; `Dio` tanpa validasi HTTPS/pinning | `Dio(BaseOptions(baseUrl: ...))` hardcoded tanpa timeout & helper pinning | **Tinggi** | `network_security_config.xml` (`cleartextTrafficPermitted="false"`, trust anchor `system`), `usesCleartextTraffic="false"`, `buildPinnedDio` dengan validasi HTTPS + `badCertificateCallback => false` |
| A5 | Binary aplikasi & stack trace | *Reverse engineering* simbol kode (M7) | APK/AAB release tanpa `--obfuscate` dan `--split-debug-info` | Build Minggu 13–14 belum memakai obfuscation | **Sedang** | Build release APK diuji dengan `--obfuscate --split-debug-info=build/symbols`; `/build/symbols/` di-gitignore |
| A6 | Riwayat Git & rantai pasok dependensi | Secret/keystore ter-commit (M1) & paket usang/rentan (M2) | `.gitignore` tidak mengecualikan `*.jks`, `*.keystore`, `key.properties`, `.env`; 33 paket upgradable / 17 major constrained | Belum ada audit dependensi rutin maupun pola secret di `.gitignore` | **Sedang** | Pola secret/keystore/symbols ditambahkan ke `.gitignore`; audit `flutter pub outdated` dijalankan dan dicatat di risk register |
| A7 | Log, telemetry & input ke AI | Kebocoran PII (email, NIK, telepon, token) (M6) | Log debug atau crash/analytics payload memuat teks mentah | Sanitasi PII sudah ada pada `AskAiAssistant`, belum ada helper redaksi log terpusat | **Sedang** | `lib/core/security/log_sanitizer.dart` (`redactSensitiveData` + `safeDebugLog` khusus `kDebugMode`) + unit test negatif |

## 3. Batasan Arsitektur (Di Luar Kendali Klien)

- Aplikasi saat ini masih menggunakan `MockAuthRemoteDataSource` dan endpoint contoh `https://example-campus-api.test`. Otorisasi server nyata (validasi JWT, pencegahan IDOR, rotasi & pencabutan refresh token, *rate limiting*) **wajib** diterapkan pada backend ketika terintegrasi dengan layanan produksi.
- Untuk kunci API Gemini dalam skenario produksi multi-pengguna, arsitektur yang direkomendasikan adalah **backend proxy** (kunci disimpan di secret manager backend, bukan di perangkat pengguna).

