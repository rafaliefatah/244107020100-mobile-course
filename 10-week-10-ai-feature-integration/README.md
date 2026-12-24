# Rafazian Alief Fatah - P10 - Integrasi Fitur AI

## Fitur: Asisten Kampus AI

Satu fitur AI diintegrasikan ke `campus_notify` (proyek lanjutan Minggu 7–9): **chat asisten kampus** berbasis LLM API Gemini (`generateContent`), dapat diakses lewat tombol kilau di Beranda → rute `/asisten-ai`.

- **System prompt:** "Kamu asisten kampus ramah. Jawab dalam Bahasa Indonesia, maksimal 2 kalimat. Jangan meminta atau mengulang data pribadi."
- **Privasi:** sanitasi NIK (16 digit), nomor HP, dan email di domain sebelum request; kunci API disimpan di `flutter_secure_storage` dengan kunci `ai_api_key` dan dikirim lewat header `x-goog-api-key` (bukan query string); tidak ada secret di kode sumber atau log.
- **Biaya & performa:** cache lokal per pertanyaan ternormalisasi, batas 500 karakter, timeout 8s/15s, pemetaan HTTP 429.
- **UX & fallback:** indikator loading, tombol kirim nonaktif saat memuat, dialog `Layanan AI Sibuk` dengan pesan ramah + mode offline, dialog pengaturan kunci API (`obscureText`), dan tombol mulai ulang percakapan.
- **Arsitektur:** `presentation` → `domain` ← `data`; domain murni tanpa Flutter/Dio/`flutter_secure_storage`.

Struktur `lib/` dan `test/` pada folder ini adalah salinan persis sumber yang terintegrasi di `06-week-6-authentication-security-fcm/campus_notify/lib/features/ai_assistant/` dan `test/ai_assistant*_test.dart`.

## Prompt & Log AI

System prompt, user prompt, prompt 5 slot, output awal AI, bukti test merah (respons String tak ter-decode & cache key spasi), tabel terima/tolak per usulan, dan keputusan per file: [`docs/ai-log.md`](docs/ai-log.md).

## Stack Teknologi

Flutter 3.47.2 / Dart 3.13.2, Riverpod 3.4.3 (`NotifierProvider` / `.notifier`), Dio 5.11.1, `flutter_secure_storage` 11.2.0, GoRouter 18.0.2, Firebase Messaging, GitHub Actions CI. Tidak ada dependensi baru yang ditambahkan.

## Cara Menjalankan

```powershell
cd 06-week-6-authentication-security-fcm/campus_notify
flutter pub get
flutter analyze
dart format --output=none --set-exit-if-changed lib test
flutter test --concurrency=1
flutter run
# Di aplikasi: login -> tombol Asisten Kampus AI -> ikon kunci -> masukkan API key
# (disimpan aman di perangkat; tanpa key aplikasi tetap berjalan dengan pesan fallback)
```

## Tabel Risiko + Mitigasi Privasi & Biaya

| Risiko | Mitigasi | Bukti |
|---|---|---|
| Bocor data pengguna (NIK/HP/email) | `AskAiAssistant.sanitize` → `[DATA_PRIBADI]` sebelum request; system prompt melarang data pribadi | `test('sanitize menutupi NIK, nomor telepon, dan email')` |
| Bocor API key | `flutter_secure_storage`, header `x-goog-api-key`, input `obscureText`, tanpa hardcode/log | `expect(adapter.lastOptions!.uri.query, isEmpty)` + header `TOKEN_PLACEHOLDER` |
| Biaya melonjak / rate limit | Cache lokal `trim().toLowerCase()`, batas 500 karakter, pemetaan 429 | `test('cache lokal mencegah panggilan API berulang ...')` |
| API error / down | `AuthenticationFailure`/`ServerFailure` + dialog `Layanan AI Sibuk` + mode offline | Widget test fallback & test 401/429/connectionError |
| Respons tidak relevan / rusak | System prompt 2 kalimat + validasi jawaban kosong tanpa akses indeks langsung | `test('respons AI kosong atau rusak ...')` |

## Hasil yang Dicapai

| Pemeriksaan | Hasil |
|---|---|
| `flutter analyze` (`campus_notify`) | `No issues found!` |
| `dart format --output=none --set-exit-if-changed lib test` | 42 files, 0 changed |
| `flutter test --concurrency=1` | 17/17 passed (9 test AI baru + 8 existing) |
| Grep dependensi baru / API key asli | 0 |
| Grep `sqflite`/Flutter/Dio di `ai_assistant/domain/` | 0 |

## Screenshot

### Bukti Mesin Hijau
![flutter analyze](screenshots/week10_analyze.png)
![dart format](screenshots/week10_format.png)
![flutter test ai_assistant_test.dart](screenshots/week10_test_ai_assistant.png)
![flutter test ai_assistant_page_test.dart](screenshots/week10_test_ai_page.png)

### Aplikasi & Integrasi Sebelumnya
![Testing campus_notify](screenshots/testing_campus_notify.png)
![FCM console test](screenshots/fcm-console-test.png)
![Token campus_notify](screenshots/token.png)

## Refleksi

- **Fitur yang dipilih:** chat asisten kampus karena selaras dengan `campus_notify` dan bisa diverifikasi penuh tanpa API key asli memakai stub `HttpClientAdapter`.
- **Privasi:** sanitasi di use case sebelum jaringan, kunci di secure storage + header, system prompt eksplisit, serta tidak menempelkan kredensial ke AI.
- **Fallback:** dialog `Layanan AI Sibuk` dengan pesan spesifik (timeout/offline/401/429/kunci belum diatur) dan mode offline; respons kosong tidak pernah melempar exception ke UI.
- **UX mobile:** indikator loading, tombol kirim dinonaktifkan saat request, bubble chat per peran, tombol atur kunci & reset, dan pengingat batas data pribadi di layar pembuka.
- **Tradeoff:** memakai `generateContent` (bukan `generateContentStream`) karena jawaban dibatasi 2 kalimat; cache, pemetaan error, dan pengujian lebih sederhana. OCR/STT/Image Understanding tidak diimplementasikan agar satu fitur tetap terverifikasi tuntas.
