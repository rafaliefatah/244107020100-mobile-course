# Security Review & Hardening Report — `campus_notify` (Minggu 15)

**Target:** `06-week-6-authentication-security-fcm/campus_notify` (versi `1.1.0+3`)  
**Metode:** Inventaris aset → review statis kode & manifest → pemetaan OWASP Mobile Top 10 (2024) → audit dependensi → hardening → uji regresi/negatif → verifikasi build obfuscated.  
**Batas etika:** Pengujian hanya dilakukan pada kode dan build milik sendiri dengan data sintetis/dummy. Tidak ada kredensial produksi, token asli, maupun data pribadi nyata di laporan atau tangkapan layar.

## 1. Daftar Temuan & Bukti Sebelum/Sesudah

### `SEC-001` — Backup Android & Cleartext Traffic Tidak Ditutup Eksplisit
- **Kategori:** M8 (Security Misconfiguration), M5 (Insecure Communication), M9 (Insecure Data Storage)
- **Severity:** Tinggi | **Likelihood:** Sedang | **Status:** **Diperbaiki**
- **Sebelum:** `android/app/src/main/AndroidManifest.xml` tidak menetapkan `android:allowBackup="false"`, `android:usesCleartextTraffic="false"`, maupun `android:networkSecurityConfig`; file `res/xml/network_security_config.xml` belum ada.
- **Sesudah:**
  - Ditambahkan `android/app/src/main/res/xml/network_security_config.xml` dengan `cleartextTrafficPermitted="false"` dan `<trust-anchors>` hanya `system`.
  - Diperbarui `AndroidManifest.xml` dengan `android:allowBackup="false"`, `android:usesCleartextTraffic="false"`, dan `android:networkSecurityConfig="@xml/network_security_config"`.
- **Verifikasi:** Terbukti muncul pada *merged release manifest* (`build/app/intermediates/merged_manifests/release/processReleaseManifest/AndroidManifest.xml`).

### `SEC-002` — `TokenLocalDataSource.clear()` Memanggil `deleteAll()` & Opsi `AndroidOptions` Belum Eksplisit
- **Kategori:** M9 (Insecure Data Storage), M1 (Improper Credential Usage)
- **Severity:** Sedang | **Likelihood:** Tinggi | **Status:** **Diperbaiki**
- **Sebelum:** `clear()` memanggil `_storage.deleteAll()`, sehingga logout menghapus seluruh entri `FlutterSecureStorage` termasuk `ai_api_key` pengguna. Konstruktor memakai `const FlutterSecureStorage()` tanpa parameter eksplisit.
- **Sesudah:**
  - `TokenLocalDataSource` dan `AiApiKeyDataSource` memakai `AndroidOptions()` eksplisit (API `flutter_secure_storage` v11.2.0: `RSA_ECB_OAEPwithSHA_256andMGF1Padding` + `AES_GCM_NoPadding`, `migrateWithBackup: false`).
  - `TokenLocalDataSource.clear()` hanya memanggil `delete(key: _accessKey)` dan `delete(key: _refreshKey)`.
- **Verifikasi:** Unit test `security_hardening_test.dart` membuktikan `deleteAllCalled == false`, `deletedKeys == ['access_token', 'refresh_token']`, dan `ai_api_key` tetap utuh.

### `SEC-003` — Klien `Dio` Tanpa Validasi HTTPS, Timeout Eksplisit, atau Helper Pinning
- **Kategori:** M5 (Insecure Communication), M8 (Security Misconfiguration)
- **Severity:** Tinggi | **Likelihood:** Sedang | **Status:** **Diperbaiki (kode siap untuk pinning produksi)**
- **Sebelum:** `lib/core/network/dio_provider.dart` melakukan `Dio(BaseOptions(baseUrl: 'https://example-campus-api.test'))` secara hardcoded tanpa pemisahan konfigurasi environment, tanpa penolakan `http://`, tanpa timeout eksplisit, dan tanpa helper certificate pinning.
- **Sesudah:**
  - Ditambahkan `lib/core/security/network_security.dart`:
    - `defaultApiBaseUrl` dari `String.fromEnvironment('API_BASE_URL', defaultValue: 'https://example-campus-api.test')` (konfigurasi non-rahasia).
    - `validateHttpsBaseUrl()` menolak `http://` cleartext, URL kosong, dan host tidak valid.
    - `buildPinnedDio()` menerapkan timeout (`10s` connect, `15s` receive), mendukung `SecurityContext(withTrustedRoots: false)` + `setTrustedCertificatesBytes(pinnedCaBytes)` saat CA pinning diberikan, menolak `pinnedCaBytes` kosong (*fail-closed*), dan selalu mengembalikan `false` pada `badCertificateCallback`.
  - `dio_provider.dart` kini menggunakan `buildPinnedDio(baseUrl: defaultApiBaseUrl)`.
- **Verifikasi:** Unit test `security_hardening_test.dart` lulus untuk kasus positif (`https://...`) dan kasus negatif (`http://...`, URL kosong, URL tidak valid, `pinnedCaBytes` kosong).

### `SEC-004` — Banner Prefix Token FCM Tampil di Release Build & Belum Ada Helper Redaksi Log
- **Kategori:** M6 (Inadequate Privacy Controls), M1 (Improper Credential Usage)
- **Severity:** Sedang | **Likelihood:** Tinggi | **Status:** **Diperbaiki**
- **Sebelum:** `_FcmTokenBanner` pada `AnnouncementListPage` menampilkan `FCM Token (Debug): ...` tanpa memeriksa `kDebugMode`. Belum ada utility terpusat untuk menyamarkan kredensial dan PII di log.
- **Sesudah:**
  - `_FcmTokenBanner` dibatasi dengan `if (kDebugMode) ... else const SizedBox.shrink()`.
  - Ditambahkan `lib/core/security/log_sanitizer.dart` dengan `redactSensitiveData()` (menyamarkan `Bearer`, pola `AIza...`, `api_key`, `x-goog-api-key`, `access_token`, `refresh_token`, `fcm_token`, `password`, email, NIK 16 digit, nomor telepon `+62`/`08...`) dan `safeDebugLog()` (no-op di luar `kDebugMode`).
- **Verifikasi:** Unit test `security_hardening_test.dart` membuktikan semua pola sensitif disamarkan dan log teknis biasa tidak berubah.

### `SEC-005` — Pola Secret, Keystore, dan Simbol Obfuscation Belum Ada di `.gitignore`
- **Kategori:** M1 (Improper Credential Usage), M8 (Security Misconfiguration)
- **Severity:** Sedang | **Likelihood:** Sedang | **Status:** **Diperbaiki**
- **Sebelum:** `06-week-6-authentication-security-fcm/campus_notify/.gitignore` belum mengabaikan `*.jks`, `*.keystore`, `key.properties`, `.env`, `.env.*`, dan `/build/symbols/`.
- **Sesudah:** Seluruh pola di atas ditambahkan ke `.gitignore`.
- **Verifikasi:** `flutter build apk --release --obfuscate --split-debug-info=build/symbols` menghasilkan `build/symbols/` berisi 3 file simbol yang tidak muncul di `git status`.

### `SEC-006` — Build Release Belum Memakai Obfuscation & Audit Dependensi
- **Kategori:** M7 (Insufficient Binary Protections), M2 (Inadequate Supply Chain Security)
- **Severity:** Sedang | **Status:** **Diverifikasi (build obfuscated lulus; upgrade major dijadwalkan)**
- **Bukti obfuscated APK:**
  - Perintah: `flutter build apk --release --obfuscate --split-debug-info=build/symbols`
  - Hasil: `app-release.apk` **48.5 MB** (`50,900,103 bytes`, `242.3s`, `EXIT=0`) — lebih ramping dibanding APK Minggu 13 (`51.2 MB`).
  - SHA-256: `6FAA863AE971BF52DB06FC9B2A4FB6C8277403DCC433CACEB775552021A2A9B0`
  - Isi APK: `130` entries, `res/*.xml = 5` (diminifikasi oleh aapt2/R8), **0** file `.env`/`.jks`/`.keystore`/`.pem`/`.key` bocor.
  - File simbol terpisah (`build/symbols/`, gitignored): `app.android-arm.symbols` (2.28 MB), `app.android-arm64.symbols` (2.67 MB), `app.android-x64.symbols` (2.67 MB).
  - Catatan warning: `Warning: The generated ELF library contains unobfuscated DWARF debugging information. To avoid this, use --strip to remove it.` dan warning KGP untuk `firebase_analytics`, `firebase_core`, `firebase_crashlytics`.
- **Bukti audit dependensi (`flutter pub outdated`):**
  - `33` dependensi upgradable (minor/patch di `pubspec.lock`), `17` dependensi tertahan oleh batas major di `pubspec.yaml` (termasuk `firebase_core` `4.15.2 → 5.3.0`, `firebase_crashlytics` `5.4.1 → 6.2.0`, `firebase_analytics` `12.6.1 → 13.2.0`). `dev_dependencies`: semua mutakhir.

### `SEC-007` — Pemindaian Statis Secret & Cleartext URL pada `lib/`
- **Perintah:** `Select-String lib/**/*.dart '(api[_-]?key|secret|password|AIza|http://)'`
- **Hasil:** `40` kecocokan — seluruhnya **false positive** yang sudah diverifikasi manual (pola regex di `log_sanitizer.dart`, nama variabel/parameter `apiKey`/`password`, label UI, header `'x-goog-api-key'`, dan key `ai_api_key`). **0** hardcoded secret dan **0** URL `http://` cleartext.

## 2. Hasil Verifikasi & Uji Regresi

| Pemeriksaan | Hasil |
|---|---|
| `dart format --output=none --set-exit-if-changed lib test integration_test` | `Formatted 54 files (0 changed) in 0.35 seconds.` (`EXIT=0`) |
| `flutter analyze --fatal-infos` | `No issues found! (ran in 18.3s)` (`EXIT=0`) |
| `flutter test --coverage --concurrency=1` | **41/41 passed**, cakupan **379/541 baris (70.1%)** (`EXIT=0`) |
| `flutter build apk --release --obfuscate --split-debug-info=build/symbols` | `app-release.apk` **48.5 MB** (`50,900,103 bytes`, `EXIT=0`) |
| Static secret & cleartext scan (`lib/`) | `0` secret hardcoded, `0` URL `http://` (`40` false positive terverifikasi) |
| `flutter pub outdated` | `33` upgradable, `17` constrained major, `dev_dependencies` up-to-date |

## 3. AI Challenge & AI Verification Checklist

### Prompt (Konteks yang Sudah Disamarkan)
```text
Peran: reviewer keamanan aplikasi mobile.
Konteks: aplikasi Flutter (campus_notify), autentikasi sesi lokal, Dio, flutter_secure_storage v11, FCM, Asisten AI.
Tugas: petakan kode ke OWASP Mobile Top 10 (2024), beri bukti yang perlu diperiksa,
dan tandai ketidakpastian (jangan mengarang API paket).
[Potongan kode tanpa token, email, URL privat, atau google-services.json]
```

### Verifikasi & Koreksi Manual terhadap Saran / Contoh Codelab
| Poin Review | Hasil Verifikasi Manual | Keputusan |
|---|---|---|
| Codelab menampilkan `AndroidOptions(encryptedSharedPreferences: true)` | Dicek langsung pada sumber `flutter_secure_storage-11.2.0/lib/options/android_options.dart`: parameter `encryptedSharedPreferences` **sudah tidak ada** di v11; default v11 sudah memakai `RSA_ECB_OAEPwithSHA_256andMGF1Padding` + `AES_GCM_NoPadding` dengan `migrateWithBackup: false`. | **Ditolak** (menghindari compile error); gunakan `const AndroidOptions()` dan dokumentasikan versi paketnya. |
| Usulan mengaktifkan CA pinning langsung di `dioProvider` sekarang | Backend saat ini masih placeholder `https://example-campus-api.test` tanpa CA milik sendiri. Mem-pin sertifikat palsu atau domain pihak ketiga akan merusak koneksi. | **Diubah** — sediakan `buildPinnedDio()` fail-closed yang siap dipakai begitu sertifikat CA & rencana rotasi backend produksi tersedia. |
| Temuan `TokenLocalDataSource.clear()` memakai `deleteAll()` | Diverifikasi di baris 20 file asli — memang berpotensi menghapus `ai_api_key` saat logout. | **Diterima & diperbaiki** + ditambah unit test negatif. |
| Temuan `_FcmTokenBanner` tidak dijaga `kDebugMode` | Diverifikasi di `announcement_list_page.dart` — memang tampil di semua build mode. | **Diterima & diperbaiki** dengan `if (kDebugMode)`. |

## 4. Keterbatasan Uji Dinamis
- Tidak ada perangkat fisik Android maupun emulator yang terhubung (`flutter devices` hanya mendeteksi Windows, Chrome, Edge), sehingga demo `adb shell run-as ...`, pengujian *pinning* terhadap sertifikat palsu secara langsung di perangkat, dan pemindaian MobSF belum dapat dijalankan di sesi ini.
- Seluruh bukti dan tangkapan layar yang ditampilkan bersumber dari pemeriksaan lokal nyata — tidak ada bukti perangkat atau dashboard yang dipalsukan.

