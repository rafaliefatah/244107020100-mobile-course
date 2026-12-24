# Laporan Optimasi Performa — `campus_notify` (Minggu 11)

## 1. Ringkasan

Proyek yang dioptimasi: `06-week-6-authentication-security-fcm/campus_notify` (lanjutan Minggu 7–10).  
Fokus: halaman `AnnouncementListPage` dan `AnnouncementRepositoryImpl`, karena keduanya dipakai setiap kali aplikasi dibuka dan merupakan jalur terpanjang dari UI ke data source.  
Teknik yang diterapkan: **6 teknik dari codelab** (melebihi minimum 3):

1. `ListView.builder` + `const` item (lazy loading)
2. Ekstrak widget kecil + `const` constructor
3. `RepaintBoundary` untuk isolasi paint
4. Riverpod `select` + pemisahan watch ke child
5. Repository cache-first TTL + indeks `Map` untuk `getById`
6. `ref.read` di dalam `FutureProvider` (menghindari re-eksekusi saat instance repository berubah)

Tidak ada dependensi baru yang ditambahkan.

## 2. Baseline metrics

Pengukuran nyata memakai `test/performance_benchmark_test.dart` (Flutter test binding, 200 pengumuman tiruan, viewport 800×600, 1 warmup + 20 siklus `ref.invalidate(notesProvider)`, `1× getAll + 100× getById`):

| Metrik | Baseline | Setelah optimasi | Perbaikan |
|---|---|---|---|
| Rata-rata rebuild / siklus (20 siklus) | 27.41 ms | 0.09 ms | ~304× lebih cepat (≈27,32 ms dihemat per refresh) |
| Panggilan `getToken()` setelah 21 refresh catatan | 21 | 0 | 100% hilang (di-cache 1× di provider) |
| Panggilan data source (`1× getAll + 100× getById`) | 101 | 1 | −100 panggilan (99% lebih sedikit) |
| Waktu `1× getAll + 100× getById` | 4.74 ms | 2.58 ms | ~1,8× lebih cepat |
| Mounted `ListTile` | 7 | 7 | tetap lazily mounted (tidak ada regresi) |

> **Kejujuran metode:** `flutter devices` di lingkungan ini hanya mengembalikan Windows desktop, Chrome, dan Edge; tidak ada emulator/perangkat Android, dan `main.dart` memanggil `Firebase.initializeApp()` tanpa `firebase_options.dart`. Karena itu **tidak ada angka Flame Chart / Frame Chart DevTools yang dikarang**. Angka di atas berasal dari `Stopwatch` + counter nyata pada eksekusi widget test yang sama persis untuk baseline dan optimasi (replika baseline disimpan di `test/performance_benchmark_test.dart` dengan logika identik, hanya `getToken()` di-inject agar dapat diuji tanpa plugin Firebase). Untuk mendapatkan Frame Chart DevTools asli, jalankan prosedur pada bagian 6 di perangkat dengan Firebase terkonfigurasi.

### Bukti profiling before / after

**Before** — output `BASELINE_WIDGET` & `BASELINE_REPO`:
![Before profile](screenshots/before-profile.png)

**After** — output `OPTIMIZED_WIDGET` & `OPTIMIZED_REPO` + regresi cache:
![After profile](screenshots/after-profile.png)

## 3. Temuan dari profiling (rincian di `docs/performance-findings.md`)

| # | Masalah | Bukti baseline | Optimasi |
|---|---|---|---|
| 1 | `FutureBuilder` memanggil `FirebaseMessaging.instance.getToken()` di dalam `build`; `notesProvider` di-watch di root | 21 panggilan token / 21 refresh, 27.41 ms/rebuild | `fcmTokenProvider` (`FutureProvider` cache 1×) + `_FcmTokenBanner` dengan `select((v) => v.asData?.value)` + `_NotesSection` terpisah |
| 2 | `ListView(children: [for (...) ListTile])` mengalokasikan 200 widget per build, tanpa item `const` / `RepaintBoundary` | 200 alokasi widget per rebuild | `ListView.builder` + `_AnnouncementTile` `const` + `_SectionHeader` `const` + `RepaintBoundary` pada banner |
| 3 | `getById` memanggil `getAll()` + linear scan tiap detail; tanpa cache / fallback | 101 panggilan data source | Cache-first TTL 60 dtk + `_index` `Map<String, Announcement>` + fallback offline dari cache + `invalidateCache()` |

## 4. Optimasi yang diterapkan + alasan pemilihan

### A. `ListView.builder` + ekstrak item `const` (`announcement_list_page.dart`)

Sebelum: satu `build` membuat seluruh `children` berisi `for (final a in result.announcements) ListTile(...)` (200 objek).  
Sesudah: `ListView.builder(itemCount: count + 4, itemBuilder: ...)` dengan `_FcmTokenBanner`, `_SectionHeader`, `_AnnouncementTile`, dan `_NotesSection` sebagai widget terpisah.

**Alasan:** dampak paling langsung pada CPU/allocasi saat list bertumbuh; item `const` mengizinkan Flutter melewati rebuild bila data tidak berubah. `itemBuilder` hanya dipanggil untuk indeks di viewport + `cacheExtent`.

### B. Isolasi rebuild + Riverpod `select` + `RepaintBoundary`

- `fcmTokenDataSourceProvider` / `fcmTokenProvider` di `core/notifications/fcm_token_provider.dart`: `getToken()` dipanggil **sekali**, di-cache oleh `FutureProvider`, dan error ditangkap menjadi `null` (UI tetap menampilkan `'Memuat token...'` tanpa crash).
- `_FcmTokenBanner` memakai `ref.watch(fcmTokenProvider.select((value) => value.asData?.value))` → hanya rebuild bila nilai token berubah.
- `notesProvider` dipindah dari root ke `_NotesSection` → refresh catatan **tidak lagi** membangun ulang daftar pengumuman maupun banner FCM.
- `RepaintBoundary` membungkus `_FcmTokenBanner` → repaint banner tidak merembes ke daftar.

**Alasan:** ini menghilangkan akar masalah 27.41 ms → 0.09 ms, sekaligus memperbaiki bug fungsional (panggilan platform channel FCM berulang). `select` dipilih daripada `ref.read` agar banner tetap reaktif terhadap perubahan token.

### C. Repository cache-first TTL + indeks `Map` (`announcement_repository_impl.dart`)

- `_cache` (`List.unmodifiable`), `_index` (`Map<String, Announcement>`), `_cachedAt`, `cacheTtl = 60 detik`.
- `getAll()`: cache segar → kembalikan langsung; kedaluwarsa → fetch, perbarui cache & indeks; error → kembalikan cache sebagai fallback offline, atau `Failure` bila belum pernah ada cache.
- `getById(id)`: `await getAll()` (cache hit) lalu `_index[id]` O(1), menggantikan loop linear O(n).
- `invalidateCache()` disediakan untuk pull-to-refresh / uji TTL.
- `announcement_providers.dart`: `ref.read(announcementRepositoryProvider)` di dalam `FutureProvider`.

**Alasan:** strategi **cache-first** cocok untuk data pengumuman yang jarang berubah (tabel strategi codelab), menghemat jaringan/baterai, dan memberi fallback offline gratis. TTL mencegah data basi selamanya; tidak memakai background *stale-while-revalidate* yang melempar future tak diawasi di widget test.

### D. Keputusan "tidak dioptimasi" (menghindari placebo)

| Teknik codelab | Keputusan | Alasan |
|---|---|---|
| `CachedNetworkImage` + `memCacheWidth` | **Tidak diterapkan** | Tidak ada `Image.network` / URL gambar di `campus_notify`; menambahkan package tanpa pemakaian hanya menambah ukuran aplikasi |
| Pagination infinite scroll | **Tidak diterapkan** | Data source saat ini `MockAnnouncementRemoteDataSource` mengembalikan 2 item tetap; `ListView.builder` sudah cukup untuk skala ratusan item |
| Optimasi `ai_assistant_page.dart` | **Tidak diubah** | Sudah memakai `ListView.builder`, `const`, `dispose()` controller, dan tear-off `_send` sejak Minggu 10 |

## 5. Verifikasi hasil (bukan placebo)

| Pemeriksaan | Hasil |
|---|---|
| `dart format --output=none --set-exit-if-changed lib test` | 44 files, 0 changed |
| `flutter analyze` (`campus_notify`) | `No issues found!` |
| `flutter test --concurrency=1` (`campus_notify`) | 22/22 passed (termasuk 5 test benchmark/regresi performa) |
| `flutter test --concurrency=1` (`week5_offline_notes`) | 16/16 passed |
| Test regresi `tokenCallsAfter21NoteRefreshes == 0` | Lulus (baseline replica = 21) |
| Test regresi `remoteCallsFor1GetAllPlus100GetById == 1` | Lulus (baseline replica = 101) |
| Test regresi cache kedaluwarsa & fallback offline | Lulus |

Screenshot bukti mesin: `screenshots/week11_analyze.png`, `week11_format.png`, `week11_test_benchmark.png`, `week11_test_all.png`.

## 6. Cara mereproduksi Frame Chart DevTools asli (perangkat dengan Firebase)

```powershell
cd 06-week-6-authentication-security-fcm/campus_notify
flutter pub get
flutter run --profile
# Buka DevTools (http://127.0.0.1:9100) -> tab Performance -> Record
# Skenario: buka Beranda -> scroll cepat -> buka detail -> kembali -> ulang 5x -> Stop
# Simpan Flame Chart sebelum/sesudah sebagai before-profile.png / after-profile.png
# Tab Memory -> Heap Snapshot sebelum & sesudah 5x navigasi untuk cek leak
```

Untuk membandingkan sebelum/sesudah pada perangkat, `git stash` perubahan Minggu 11, rekam baseline, lalu `git stash pop` dan rekam ulang.

## 7. Refleksi

- **Dampak terbesar:** isolasi rebuild + penghapusan `getToken()` per build (`27.41 ms → 0.09 ms` per refresh). Akar masalahnya bukan render GPU, melainkan *state scope yang terlalu luas* (`notesProvider` di root) ditambah efek samping jaringan/platform channel di dalam `build`.
- **Verifikasi bukan placebo:** setiap klaim diukur dengan counter deterministik (`tokenCalls`, `remoteCalls`) dan `Stopwatch` pada harness yang **sama** untuk replika baseline dan kode optimasi, lalu dikunci dengan `expect()` di test. Metrik yang tidak terukur (Frame Chart DevTools) tidak diklaim.
- **Trade-off:** cache TTL 60 detik menyederhanakan kode dan menghindari future latar belakang, dengan konsekuensi data pengumuman bisa tertunda maksimal 60 detik; `invalidateCache()` disediakan untuk refresh paksa. Ekstrak 4 widget menambah baris kode, tetapi membuat tanggung jawab rebuild jelas dan mudah diuji.
- **Kapan optimasi premature dihindari:** optimasi gambar/pagination/cache jaringan tidak ditambahkan sebelum ada bukti (tidak ada gambar, data source masih mock 2 item). Profiling dulu, baru optimasi yang dapat dibuktikan; `ListView(children:)` dengan 2 item pun tidak perlu langsung diganti tanpa pengukuran.
