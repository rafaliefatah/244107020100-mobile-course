# Rafazian Alief Fatah - P12 - Pengujian dan Jaminan Kualitas

## Fitur yang Diuji: Asisten Kampus AI + Alur Utama `campus_notify`

Minggu 12 menambah pengujian berbasis perilaku pada proyek Minggu 7–11 (`campus_notify`), memakai pola **Arrange–Act–Assert**, `group`, dan **fake repository** untuk sukses maupun kegagalan.

| Jenis | File | Cakupan |
|---|---|---|
| Unit | `test/qa_use_case_test.dart` | `AskAiAssistant`: sukses, batas 500/501 karakter, input kosong/spasi, sanitasi NIK/HP/email, propagasi `ServerFailure` |
| Widget | `test/qa_widget_test.dart` | `AiAssistantPage`: tampilan awal, input tidak valid, loading terkontrol (`Completer`) → jawaban, dialog `'Layanan AI Sibuk'` |
| Alur penuh | `test/qa_flow_test.dart` | Router + login + Beranda + tombol AI + jawaban sukses + fallback error |
| Integrasi | `integration_test/app_test.dart` | Alur sama via `IntegrationTestWidgetsFlutterBinding` (lihat kendala di bawah) |

Rincian 10 skenario, daftar fake, dan perintah kendala integrasi: [`docs/test-scenarios.md`](docs/test-scenarios.md).

## Stack Teknologi

Flutter 3.47.2 / Dart 3.13.2, `flutter_test`, `integration_test` (SDK Flutter, ditambahkan ke `dev_dependencies` di `pubspec.yaml`), Riverpod 3.4.3, GoRouter 18.0.2. Tidak ada dependensi pub.dev baru.

## Cara Menjalankan

```powershell
cd 06-week-6-authentication-security-fcm/campus_notify
flutter pub get
flutter analyze
dart format --output=none --set-exit-if-changed lib test integration_test
flutter test --concurrency=1
flutter test test/qa_use_case_test.dart test/qa_widget_test.dart test/qa_flow_test.dart
flutter test --coverage
flutter test integration_test/app_test.dart -d <android_device_id>
```

## Skenario Utama (ringkas)

1. **Sukses (unit):** pertanyaan di-trim + sanitasi, dikirim dengan `AskAiAssistant.systemPrompt`.
2. **Kasus tepi (unit):** tepat 500 karakter diterima, 501 ditolak; kosong/spasi tidak memanggil repository; NIK/HP/email → `[DATA_PRIBADI]`.
3. **Kegagalan (unit & widget):** `ServerFailure` diteruskan, tidak berubah jadi jawaban kosong; UI menampilkan dialog `'Layanan AI Sibuk'` + mode offline.
4. **Interaksi (widget):** loading muncul saat `Completer` belum selesai, lalu jawaban tampil; tanpa `Future.delayed`.
5. **Alur utama:** login → Beranda → buka Asisten AI → sukses → gagal → fallback.

## Hasil `flutter test` & `flutter analyze`

| Pemeriksaan | Hasil |
|---|---|
| `flutter analyze` (`campus_notify`, termasuk `integration_test/`) | `No issues found!` |
| `dart format --output=none --set-exit-if-changed lib test integration_test` | 48 files, 0 changed |
| `flutter test --concurrency=1` | **32/32 passed** (10 test QA baru + 22 existing) |
| `flutter test --coverage --concurrency=1` | **32/32 passed**, cakupan **331/481 baris (68.8%)** |
| `flutter test --concurrency=1` (`week5_offline_notes`) | **16/16 passed**, `flutter analyze` bersih |

Sorotan cakupan: `ask_ai_assistant.dart` 100%, `ai_remote_data_source.dart` 95.6%, `ai_assistant_repository_impl.dart` 90.9%, `router.dart` 88.9%, `login_page.dart` 83.9%. Cakupan dipakai untuk menemui cabang yang belum diuji, bukan sekadar menaikkan angka.

## Temuan Belum Terselesaikan

- **Pengujian integrasi pada perangkat belum dapat dieksekusi di lingkungan ini.** `flutter devices` hanya menyediakan `windows`, `chrome`, `edge` (tanpa emulator Android / Visual Studio toolchain).
  - `flutter test integration_test/app_test.dart -d windows` → `Unable to find suitable Visual Studio toolchain. Please run flutter doctor for more details.`
  - `flutter test integration_test/app_test.dart -d chrome` → `Web devices are not supported for integration tests yet.`
  - `main.dart` juga memanggil `Firebase.initializeApp()` tanpa `firebase_options.dart`, sehingga boot penuh tidak tersedia di host ini.
  - `integration_test/app_test.dart` sudah ditulis & lolos `flutter analyze`; alur identik diverifikasi hijau lewat `test/qa_flow_test.dart` dengan `routerProvider` asli. Perintah untuk perangkat yang memenuhi syarat: `flutter test integration_test/app_test.dart -d <android_device_id>`.

## Screenshot

### Bukti Mesin Hijau
![flutter analyze](screenshots/week12_analyze.png)
![dart format](screenshots/week12_format.png)
![flutter test QA unit](screenshots/week12_test_unit.png)
![flutter test QA widget](screenshots/week12_test_widget.png)
![flutter test semua](screenshots/week12_test_all.png)
![flutter test coverage](screenshots/week12_coverage.png)

### Kendala Integrasi (output terminal asli)
![integration test blocker](screenshots/week12_integration_blocker.png)

### Aplikasi
![Testing campus_notify](screenshots/testing_campus_notify.png)
![FCM console test](screenshots/fcm-console-test.png)
![Token campus_notify](screenshots/token.png)

## Refleksi

- **Bug yang paling mungkin terlewat tanpa test:** `getToken()` yang terpanggil ulang tiap rebuild serta `FutureBuilder` yang gagal diam-diam menjadi `'Memuat token...'`; juga sanitasi data pribadi yang bisa hilang saat refactor `AskAiAssistant`. Test `tokenCallsAfter21NoteRefreshes == 0` (Minggu 11) dan `sanitize menutupi NIK...` mengunci keduanya.
- **Peran fake:** `FakeAiAssistantRepository` menggantikan Dio + Gemini API sehingga skenario error 429/timeout dan batas 500 karakter dapat dipicu deterministik tanpa jaringan, kunci API, atau urutan test yang rapuh; `callCount` memastikan input tidak valid benar-benar tidak melakukan request.
- **Nilai widget vs integrasi:** widget test memverifikasi state tampilan (loading, bubble, dialog) secara cepat dan terisolasi, sedangkan integration test memverifikasi bahwa rute, auth redirect, provider, dan halaman bekerja bersama dalam satu alur nyata di perangkat — keduanya saling melengkapi, bukan saling menggantikan.
