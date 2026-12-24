# Rafazian Alief Fatah - P11 - Optimasi Performa

## Fokus: `AnnouncementListPage` & `AnnouncementRepositoryImpl` (`campus_notify`)

Optimasi performa pada proyek Minggu 7–10 yang sudah ada, tanpa dependensi baru dan tanpa mengubah perilaku UI:

| Optimasi | Teknik codelab | Dampak terukur |
|---|---|---|
| `ListView.builder` + `_AnnouncementTile`/`_SectionHeader` `const` | Lazy loading + const constructor | 200 alokasi `ListTile`/build → itemBuilder hanya untuk viewport |
| Ekstrak `_FcmTokenBanner`, `_NotesSection`; `notesProvider` tidak lagi di root | Ekstrak widget + isolasi rebuild | Rebuild rata-rata 27.41 ms → 0.09 ms per siklus |
| `fcmTokenProvider` + `select((v) => v.asData?.value)` + `RepaintBoundary` | Riverpod `select` + RepaintBoundary | `getToken()` 21× → 0× per 21 refresh catatan |
| Cache-first TTL 60 dtk + `_index` `Map` + fallback offline | Repository cache | `1× getAll + 100× getById`: 101 → 1 panggilan data source (4.74 ms → 2.58 ms) |
| `ref.read(repositoryProvider)` di `FutureProvider` | Hindari re-eksekusi provider | Tidak ada fetch ulang saat instance provider berubah |

Struktur `lib/` dan `test/` di folder ini adalah salinan persis file yang dioptimasi di `06-week-6-authentication-security-fcm/campus_notify`.

## Laporan & Temuan

- [`docs/performance-findings.md`](docs/performance-findings.md) — baseline, 3 masalah utama + bukti, metode pengukuran.
- [`docs/performance-report.md`](docs/performance-report.md) — baseline vs after, alasan tiap optimasi, keputusan tidak dioptimasi, refleksi, dan prosedur DevTools `--profile` asli.

## Stack Teknologi

Flutter 3.47.2 / Dart 3.13.2, Riverpod 3.4.3, GoRouter 18.0.2, Dio 5.11.1, Firebase Messaging, `flutter_test`. Tidak ada dependensi baru.

## Cara Menjalankan

```powershell
cd 06-week-6-authentication-security-fcm/campus_notify
flutter pub get
flutter analyze
dart format --output=none --set-exit-if-changed lib test
flutter test --concurrency=1
flutter test test/performance_benchmark_test.dart --concurrency=1

# Profiling DevTools nyata (butuh perangkat/emulator + Firebase terkonfigurasi):
flutter run --profile
```

## Hasil Mesin Hijau

| Pemeriksaan | Hasil |
|---|---|
| `dart format --output=none --set-exit-if-changed lib test` | 44 files, 0 changed |
| `flutter analyze` (`campus_notify`) | `No issues found!` |
| `flutter test --concurrency=1` (`campus_notify`) | **22/22 passed** (5 test performa/regresi baru + 17 existing) |
| `flutter test --concurrency=1` (`week5_offline_notes`) | **16/16 passed** |
| `flutter analyze` (`week5_offline_notes`) | `No issues found!` |

### Metrik performa (Flutter test binding, 200 item, 20 siklus)

| Metrik | Baseline | Setelah |
|---|---|---|
| Rata-rata rebuild / siklus | 27.41 ms | 0.09 ms |
| `getToken()` / 21 refresh catatan | 21 | 0 |
| Data source `1× getAll + 100× getById` | 101 panggilan · 4.74 ms | 1 panggilan · 2.58 ms |
| Mounted `ListTile` | 7 | 7 |

> Catatan metode: tidak ada emulator Android di lingkungan ini, sehingga screenshot `before-profile.png`/`after-profile.png` menampilkan output benchmark widget nyata (bukan Flame Chart DevTools yang dibuat-buat). Prosedur DevTools asli ada di `docs/performance-report.md` bagian 6.

## Screenshot

### Profiling Before / After (benchmark terukur)
![Before profile](screenshots/before-profile.png)
![After profile](screenshots/after-profile.png)

### Bukti Mesin Hijau
![flutter analyze](screenshots/week11_analyze.png)
![dart format](screenshots/week11_format.png)
![flutter test benchmark](screenshots/week11_test_benchmark.png)
![flutter test all](screenshots/week11_test_all.png)

### Aplikasi
![Testing campus_notify](screenshots/testing_campus_notify.png)
![FCM console test](screenshots/fcm-console-test.png)
![Token campus_notify](screenshots/token.png)

## Refleksi

- **Dampak terbesar:** isolasi scope `notesProvider` + penghapusan `getToken()` dari `build` (27.41 ms → 0.09 ms); akar masalah ada pada state scope & efek samping platform channel, bukan GPU.
- **Verifikasi:** counter deterministik (`tokenCalls`, `remoteCalls`) dan `Stopwatch` pada harness identik untuk replika baseline vs kode optimasi, dikunci dengan `expect()` di test; metrik yang tidak terukur tidak diklaim.
- **Trade-off:** cache TTL 60 dtk (maksimal 60 dtk data tertunda, ada `invalidateCache()`) vs kompleksitas background refresh; ekstrak 4 widget menambah baris tetapi membuat scope rebuild jelas.
- **Optimasi premature dihindari:** tidak menambah `cached_network_image` (tidak ada gambar jaringan), tidak menambah pagination (data source masih mock 2 item), tidak mengubah `ai_assistant_page.dart` yang sudah bersih sejak Minggu 10.
