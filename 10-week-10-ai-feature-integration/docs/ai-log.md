# AI Log — Integrasi Fitur AI (Asisten Kampus AI)

**Proyek:** `06-week-6-authentication-security-fcm/campus_notify` (lanjutan Minggu 7–9)  
**Fitur:** chat asisten kampus berbasis LLM API (`generateContent`) dengan penyimpanan kunci aman, sanitasi data pribadi, cache lokal, dan fallback  
**Kebijakan:** AI membantu merancang dan meng-generate, developer membaca tiap baris, memverifikasi API, menguji, me-refactor, dan menjelaskan keputusan.

## 1. System prompt, user prompt, dan konteks

**System prompt (final, di `AskAiAssistant.systemPrompt`):**

```text
Kamu asisten kampus ramah. Jawab dalam Bahasa Indonesia, maksimal 2
kalimat. Jangan meminta atau mengulang data pribadi.
```

**User prompt (contoh):**

```text
Jadwal kuliah Senin?
```

**Prompt ke AI coding assistant (5 slot):**

```text
Peran: senior Flutter dev
Konteks: campus_notify, feature-first (presentation -> domain <- data),
  Riverpod 3.4.3, Dio 5.11.1, flutter_secure_storage 11.2.0,
  GoRouter 18.0.2. Kontrak Failure: LocalFailure, ServerFailure,
  AuthenticationFailure. Jangan sertakan secret.
Tugas: integrasikan satu fitur chat asisten kampus ke LLM API Gemini
  (generateContent) + system prompt + loading + fallback ramah.
Batas: API key hanya di flutter_secure_storage, tidak pernah di kode/URL;
  domain bebas Flutter/Dio/secure_storage; jangan kirim data pribadi;
  tangani error dan batasi biaya.
Output: struktur domain/data/presentation + test + cara uji.
```

Konteks yang ditempel: `core/failures/failure.dart`, `app/routes.dart`, `features/auth/data/data_sources/token_local_data_source.dart`, dan versi package dari `pubspec.yaml`. Tidak ada API key asli yang ditempel; semuanya memakai `TOKEN_PLACEHOLDER`.

## 2. Output awal AI (mentah, sebelum diverifikasi)

AI mengusulkan `lib/ai/ai_service.dart` (diringkas sesuai draf asli):

```dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AiService {
  final _storage = const FlutterSecureStorage();
  final _apiUrl = 'https://generativelanguage.googleapis.com/v1beta/models/gemini-pro:generateContent';

  Future<String> ask(String question) async {
    final apiKey = await _storage.read(key: 'ai_api_key');
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('API key tidak tersedia. Silakan atur di pengaturan.');
    }
    final response = await http.post(
      Uri.parse('$_apiUrl?key=$apiKey'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'contents': [{
          'parts': [{'text': question}]
        }]
      }),
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['candidates'][0]['content']['parts'][0]['text'];
    } else {
      throw Exception('Gagal memanggil AI API: ${response.statusCode}');
    }
  }

  Future<void> saveApiKey(String key) async {
    await _storage.write(key: 'ai_api_key', value: key);
  }
}
```

Masalah yang ditemukan saat membaca baris demi baris: API key di query string (`?key=`), `candidates[0]...!` tanpa pengecekan, tidak ada system prompt, tidak ada sanitasi NIK/HP/email, tidak ada cache/batas panjang, `Exception` mentah bocor ke UI, dan struktur `lib/ai/` melanggar feature-first + menambah dependensi `http` padahal `dio` sudah ada.

## 3. Verifikasi & pembuktian dengan test merah

Dua bug nyata terbukti lewat `flutter test` sebelum perbaikan:

**A. Respons JSON berbentuk String tidak di-decode**

```text
test/ai_assistant_test.dart: cache lokal mencegah panggilan API berulang [E]
  Expected: null
    Actual: <Instance of 'ServerFailure'>
test/ai_assistant_test.dart: respons AI kosong atau rusak dipetakan ... [E]
  Expected: ServerFailure dengan message contains 'tidak mengembalikan jawaban'
    Actual: ServerFailure('Respons AI tidak valid.')
```
Akar masalah: `AiRemoteDataSource._extractText` mengasumsikan `response.data` sudah `Map<String, dynamic>`, padahal bila header `Content-Type` tidak json, Dio mengembalikan `String`. Perbaikan: `final decoded = data is String ? jsonDecode(data) : data;` lalu validasi bertahap tanpa `[]` langsung.

**B. Cache key belum di-normalisasi (spasi menyebabkan panggilan API ganda)**

```text
test/ai_assistant_test.dart: cache lokal mencegah panggilan API berulang [E]
  Expected: <1>
    Actual: <2>
```
Akar masalah: cache key memakai `question.toLowerCase()` tanpa `trim()`, sehingga `'Jadwal Senin?'` dan `'  jadwal senin?  '` dianggap dua pertanyaan berbeda (biaya dobel). Perbaikan: `question.trim().toLowerCase()`.

**C. API Riverpod v3 (verifikasi sebelumnya dari Minggu 9)**

`ref.read(aiAssistantControllerProvider)` mengembalikan `AiChatState`, bukan controller; `flutter analyze` memberi `undefined_method` untuk `ask`, `saveApiKey`, `clearChat`. Verifikasi paket `riverpod-3.4.3/test/src/providers/notifier_test.dart` menunjukkan akses notifier lewat `provider.notifier`. Perbaikan: `ref.read(aiAssistantControllerProvider.notifier)`.

**D. Lint `prefer_initializing_formals` & unused import**

`flutter analyze` memberi 3 info + 2 warning dari draf awal; diperbaiki dengan initializing formal (`required this._dio`, `required this._keyDataSource`) dan menghapus import tak terpakai.

## 4. Tabel usulan AI vs keputusan final

| Usulan AI | Keputusan | Alasan teknis / bukti |
|---|---|---|
| `AiService` di `lib/ai/` memakai `http: ^1.2.0` | **Tolak + tulis manual** | Melanggar feature-first; `dio: ^5.11.1` dan `flutter_secure_storage: ^11.2.0` sudah ada di `campus_notify`, tidak perlu dependensi baru. Diimplementasikan sebagai `features/ai_assistant/{domain,data,presentation}` |
| API key di `?key=$apiKey` | **Tolak + perbaiki** | Kunci bocor di URL, log server/proxy, dan history; diganti header `x-goog-api-key`. Bukti test: `adapter.lastOptions!.uri.query` kosong dan header berisi `TOKEN_PLACEHOLDER` |
| `data['candidates'][0]['content']['parts'][0]['text']` | **Tolak + perbaiki** | `RangeError`/`TypeError` bila respons kosong/rusak; diganti `_extractText` bertahap + `ServerFailure` ramah. Bukti: test `respons AI kosong atau rusak ...` hijau |
| `throw Exception(...)` langsung ke UI | **Tolak + perbaiki** | Dipetakan ke `Failure` (`AuthenticationFailure`, `ServerFailure`) di `AiRemoteDataSource`, lalu `AlertDialog('Layanan AI Sibuk')` + pesan mode offline. Bukti: widget test `error AI menampilkan dialog fallback yang ramah` |
| System prompt singleton di service | **Terima + refactor** | System prompt dipindah ke konstanta `AskAiAssistant.systemPrompt` di domain dan dikirim sebagai `system_instruction`, bersama batas persona & privasi |
| Penyimpanan kunci di `FlutterSecureStorage` | **Terima** | Dipisah ke `AiApiKeyDataSource` agar injectable dan bisa diuji tanpa plugin; kunci tidak pernah di-hardcode atau di-log |
| Tidak ada cache / batas panjang / sanitasi | **Tambah manual** | `AskAiAssistant.sanitize` menutupi NIK 16 digit, HP, email; batas 500 karakter; `AiAssistantRepositoryImpl` cache lokal `question.trim().toLowerCase()` |
| Streaming `generateContentStream` (tujuan codelab) | **Tunda, pakai `generateContent`** | Jawaban dibatasi 2 kalimat sehingga streaming kurang bermanfaat; pemetaan error & cache lebih sederhana dan dapat diuji penuh dengan stub `HttpClientAdapter` |

**Keputusan per file:** `domain/usecases/ask_ai_assistant.dart` (tulis manual), `domain/repositories/ai_assistant_repository.dart` (tulis manual), `data/data_sources/ai_api_key_data_source.dart` (terima + refactor injectable), `data/data_sources/ai_remote_data_source.dart` (tulis manual + perbaiki parsing/header), `data/repositories/ai_assistant_repository_impl.dart` (tulis manual + cache), `presentation/providers/ai_assistant_providers.dart` (tulis manual, Riverpod v3), `presentation/pages/ai_assistant_page.dart` (terima + refactor UI/fallback), `app/routes.dart` + `app/router.dart` + `announcement_list_page.dart` (integrasi rute `/asisten-ai`).

## 5. Tabel risiko & mitigasi

| Risiko | Mitigasi yang diterapkan | Bukti |
|---|---|---|
| Bocor data pengguna | `AskAiAssistant.sanitize` mengganti NIK/HP/email dengan `[DATA_PRIBADI]` sebelum request; system prompt melarang meminta data pribadi; UI mengingatkan pengguna | Test `sanitize menutupi NIK, nomor telepon, dan email` + `use case mengirim pertanyaan bersih + system prompt` |
| Bocor API key | `flutter_secure_storage` (`ai_api_key`), header `x-goog-api-key` (bukan query string), tidak ada hardcode/log, input dialog `obscureText: true` | Test `cache lokal ...` memeriksa `uri.query` kosong & header `TOKEN_PLACEHOLDER`; `grep` 0 kunci asli |
| Biaya melonjak / rate limit | Cache lokal per pertanyaan normalisasi, batas 500 karakter/pertanyaan, timeout 8s/15s, pemetaan HTTP 429 ke pesan ramah | Test `cache lokal mencegah panggilan API berulang` + `HTTP 401, 429, dan connection error ...` |
| API error / down | `ServerFailure`/`AuthenticationFailure` + dialog `Layanan AI Sibuk` + opsi mode offline/coba lagi; tidak ada crash pada respons kosong/rusak | Widget test fallback + test `_extractText` |
| Respons tidak relevan | System prompt persona/batas 2 kalimat + validasi jawaban kosong → `ServerFailure('Jawaban AI kosong. Coba lagi.')` | Test `respons AI kosong atau rusak ...` |

## 6. Bukti mesin

```text
$ dart format --output=none --set-exit-if-changed lib test
Formatted 42 files (0 changed) in 0.22 seconds.

$ flutter analyze
Analyzing campus_notify...
No issues found! (ran in 6.4s)

$ flutter test --concurrency=1
...
00:05 +17: All tests passed!
```

Rincian 17 test: 9 test baru AI (`ai_assistant_test.dart` + `ai_assistant_page_test.dart`) dan 8 test existing. Screenshot: `screenshots/week10_analyze.png`, `screenshots/week10_format.png`, `screenshots/week10_test_ai_assistant.png`, `screenshots/week10_test_ai_page.png`.

## 7. Refleksi

- **Fitur yang dipilih:** chat asisten kampus karena paling relevan dengan `campus_notify` (pengumuman & layanan kampus) dan dapat dibuktikan sepenuhnya tanpa API key sungguhan lewat stub `HttpClientAdapter`, sehingga privasi dan biaya tetap aman.
- **Privasi:** sanitasi di domain sebelum request, API key di secure storage + header (bukan URL), system prompt eksplisit, dan tidak pernah menempelkan kredensial asli ke AI/prompt.
- **Fallback:** dialog `Layanan AI Sibuk` dengan pesan spesifik (timeout/offline/401/429/key belum diatur) + mode offline, dan respons kosong tidak pernah melempar error mentah ke UI.
- **UX mobile:** indikator loading saat menunggu, tombol kirim dinonaktifkan saat loading, riwayat percakapan terpisah per peran (user/assistant), tombol atur kunci & mulai ulang percakapan, serta pesan pembuka yang mengingatkan batas data pribadi.
