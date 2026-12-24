# Skenario Pengujian — Minggu 12 (QA)

**Aplikasi:** `06-week-6-authentication-security-fcm/campus_notify`  
**Fitur utama yang diuji:** Asisten Kampus AI (`AskAiAssistant`, `AiAssistantController`, `AiAssistantPage`) + alur aplikasi `Login → Beranda → Asisten AI`.  
**Prinsip:** Arrange–Act–Assert, `group`, fake repository untuk sukses & error, tanpa `Future.delayed` (loading diuji dengan `Completer` yang dikontrol test).

## Peta jenis pengujian

| Jenis | File | Yang diperiksa | Dependensi |
|---|---|---|---|
| Unit | `test/qa_use_case_test.dart` | Aturan bisnis `AskAiAssistant` (sukses, tepi, sanitasi, kegagalan) | `FakeAiAssistantRepository` (sukses & `ServerFailure`) |
| Widget | `test/qa_widget_test.dart` | Tampilan awal, input tidak valid, loading → jawaban, dialog fallback | `_WidgetFakeAiRepository` + `Completer` |
| Alur penuh (widget harness) | `test/qa_flow_test.dart` | Router + login + beranda + asisten AI + sukses/fallback | Fake token, announcements, FCM token, AI repository |
| Integrasi | `integration_test/app_test.dart` | Alur sama dengan `IntegrationTestWidgetsFlutterBinding` di perangkat | Fake yang sama; **terkendala toolchain** (lihat bawah) |
| Regresi existing | `test/ai_assistant*_test.dart`, `auth_push_test.dart`, `get_notes_test.dart`, `performance_benchmark_test.dart` | 22 test dari Minggu 6–11 tetap lulus | Fake existing |

## Skenario wajib (≥3, termasuk kasus tepi & kegagalan)

| # | Skenario | Jenis | Assert kunci |
|---|---|---|---|
| 1 | **Sukses:** pertanyaan `'  Jadwal kuliah Senin?  '` diteruskan bersih + `systemPrompt` ke repository | Unit | `failure == null`, `lastQuestion == 'Jadwal kuliah Senin?'`, `callCount == 1` |
| 2 | **Kasus tepi batas:** 500 karakter diterima; 501 karakter ditolak | Unit | `accepted.failure == null`, `rejected.failure` `LocalFailure('Pertanyaan maksimal 500 karakter.')`, `callCount == 1` |
| 3 | **Kasus tepi input:** `''` dan `'  \t\n  '` tidak memanggil repository | Unit | `callCount == 0` |
| 4 | **Kasus tepi privasi:** NIK 16 digit, HP `08…`, email disanitasi menjadi `[DATA_PRIBADI]` | Unit | `lastQuestion` cocok persis dengan marker |
| 5 | **Kegagalan:** fake repository melempar `ServerFailure('Layanan AI terlalu lama merespons.')` | Unit | `answer == null`, `failure` diteruskan (tidak berubah jadi daftar/jawaban kosong) |
| 6 | **Widget tampilan awal:** pesan pembuka, tombol kunci & refresh tampil | Widget | `find.textContaining('Jangan kirim NIK')`, `find.byIcon(Icons.key)` |
| 7 | **Widget input tidak valid:** spasi saja + tap kirim | Widget | `callCount == 0`, tidak ada `CircularProgressIndicator` |
| 8 | **Widget interaksi sukses:** ketik pertanyaan, tap kirim, `Completer` digate | Widget | `CircularProgressIndicator` muncul → `gate.complete()` → jawaban & pertanyaan tampil |
| 9 | **Widget kegagalan:** fake repository `ServerFailure` 429 | Widget | dialog `'Layanan AI Sibuk'` + `'mode offline'` + tombol `'Mengerti'` |
| 10 | **Alur utama:** login → Beranda → tombol `auto_awesome` → tanya → jawaban → ubah fake ke error → tanya lagi → fallback | Alur / Integrasi | `find.text('Pengumuman Libur Akademik')`, `'Jawaban integrasi: ...'`, `'Layanan AI Sibuk'`, `callCount == 2` |

## Fake yang dipakai dan mengapa konsisten

- `FakeAiAssistantRepository` / `_WidgetFakeAiRepository` / `_IntegrationFakeAiRepository`: implementasi `AiAssistantRepository` dengan `answer`, `failure`, `callCount`, dan opsional `Completer` + `lastQuestion`/`lastSystemPrompt`. Menggantikan `AiRemoteDataSource` (Dio + Gemini API) sehingga **tidak ada jaringan, tidak ada API key, dan hasil deterministik**.
- `_InMemoryTokenDataSource` / `_FlowTokenDataSource`: subclass `TokenLocalDataSource` tanpa `flutter_secure_storage` asli.
- `_FakeAnnouncementDataSource`, `_FakeFcmTokenDataSource`: menggantikan `MockAnnouncementRemoteDataSource` dan `FirebaseMessaging.instance.getToken()`.

Dengan fake, test kegagalan (429/timeout) dapat dipicu kapan saja tanpa menunggu server atau merusak kredensial; `callCount` membuktikan bahwa input tidak valid benar-benar tidak melakukan panggilan.

## Pengujian integrasi & kendala yang belum terselesaikan

Perintah yang dijalankan:

```powershell
cd 06-week-6-authentication-security-fcm/campus_notify
flutter test integration_test/app_test.dart -d windows
flutter test integration_test/app_test.dart -d chrome
```

Hasil nyata:

```text
Failed to load integration_test/app_test.dart: Unable to find suitable Visual Studio toolchain. Please run `flutter doctor` for more details.
package:flutter_tools/src/windows/build_windows.dart 96:5  buildWindows
```
```text
Web devices are not supported for integration tests yet.
```

`flutter devices` hanya menampilkan `windows`, `chrome`, `edge`; tidak ada emulator/perangkat Android, dan toolchain Visual Studio untuk build Windows desktop tidak terpasang. Selain itu `main.dart` memanggil `Firebase.initializeApp()` tanpa `firebase_options.dart`, sehingga boot penuh `app.main()` tidak dapat dijalankan di host ini.

**Mitigasi yang dilakukan:** `integration_test/app_test.dart` tetap ditulis lengkap memakai `IntegrationTestWidgetsFlutterBinding.ensureInitialized()` dan fake yang sama, serta diverifikasi statis lewat `flutter analyze` (`No issues found!`). Alur yang persis sama dijalankan dan **lulus** sebagai `test/qa_flow_test.dart` memakai `routerProvider` + `go_router` sungguhan (tanpa `PushService`/Firebase). Untuk menjalankan integration test asli pada lingkungan yang memenuhi syarat:

```powershell
flutter pub get
flutter test integration_test/app_test.dart -d <android_device_id>
```

## Cakupan kode (`flutter test --coverage`)

`coverage/lcov.info`: **331/481 baris (68.8%)**. Sorotan: `ask_ai_assistant.dart` 100%, `ai_remote_data_source.dart` 95.6%, `ai_assistant_repository_impl.dart` 90.9%, `login_page.dart` 83.9%, `router.dart` 88.9%. Cakupan dipakai sebagai petunjuk cabang yang belum diuji, bukan target persentase; file dengan cakupan 0% terutama adapter platform plugin (`token_local_data_source.dart`, `ai_api_key_data_source.dart`) yang justru sengaja diganti fake agar test tetap deterministik.
