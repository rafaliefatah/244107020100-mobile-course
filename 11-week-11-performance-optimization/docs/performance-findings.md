# Performance Findings — Baseline `campus_notify`

**Sumber dianalisis:** `06-week-6-authentication-security-fcm/campus_notify` (proyek Minggu 7–10)  
**Metode:** inspeksi kode + benchmark widget/test yang dapat diulang (`test/performance_benchmark_test.dart`), 200 data pengumuman tiruan, 20 siklus refresh catatan, 100 kali `getById`.  
**Catatan lingkungan:** perangkat fisik/emulator Android tidak tersedia (`flutter devices` hanya Windows desktop, Chrome, Edge); `main.dart` memanggil `Firebase.initializeApp()` tanpa `firebase_options.dart`, sehingga `flutter run --profile` tidak dapat dipakai untuk merekam Flame Chart DevTools yang valid. Maka metrik di bawah adalah **pengukuran nyata pada Flutter test binding** (build + layout + async frame pada UI thread), bukan angka DevTools yang dibuat-buat. Untuk reproduksi DevTools asli, ikuti prosedur di `performance-report.md` pada perangkat yang terpasang.

## Skenario baseline

- Buka `AnnouncementListPage` dengan 200 pengumuman.
- Refresh catatan lokal (`ref.invalidate(notesProvider)`) 21 kali — mewakili siklus tambah/hapus catatan atau pembaruan state yang memicu rebuild halaman.
- Panggil `getAll()` sekali lalu `getById('199')` 100 kali — mewakili buka detail pengumuman berulang.

## Tiga masalah utama (minimal 3 sesuai Langkah 2)

### 1. Rebuild seluruh halaman + `FutureBuilder` membuat ulang `getToken()` tiap build

**Lokasi:** `announcement_list_page.dart` (sebelum optimasi, baris 52–62 dan 85–115).

```dart
FutureBuilder<String?>(
  future: FirebaseMessaging.instance.getToken(),
  ...
),
...
ref.watch(notesProvider).when(...)
```

`FirebaseMessaging.instance.getToken()` dipanggil **di dalam `build`**, sehingga setiap rebuild halaman (misalnya saat `notesProvider` berubah) memicu permintaan platform channel/FCM baru. Karena `notesProvider` di-watch di root `AnnouncementListPage`, seluruh daftar pengumuman ikut rebuild hanya karena catatan lokal berubah.

**Bukti terukur:** `tokenCallsAfter21NoteRefreshes = 21` (1 panggilan token per rebuild), `avgRebuildMs20Cycles = 27.41 ms`.

### 2. `ListView(children: [...])` membangun 200 widget `ListTile` di setiap build

**Lokasi:** `announcement_list_page.dart` (sebelum optimasi, baris 49–78).

```dart
ListView(
  padding: const EdgeInsets.all(16),
  children: [
    ...,
    for (final announcement in result.announcements)
      ListTile(...),
  ],
)
```

`SliverChildListDelegate` memang masih melazikan *mounting* (`mountedListTiles = 7` pada viewport 800×600), tetapi **200 objek widget `ListTile` + `Text` + `formatDate()` dialokasikan pada setiap `build`**, sebelum sliver memilih yang terlihat. Tidak ada `ListView.builder`, tidak ada item `const` yang terisolasi, dan tidak ada `RepaintBoundary` pada banner FCM.

**Bukti terukur:** 200 alokasi `ListTile`/build vs `itemBuilder` yang hanya memanggil untuk indeks terlihat; `avgRebuildMs20Cycles = 27.41 ms` (didominasi rebuild root + 200 alokasi widget).

### 3. Repository tanpa cache + `getById` linear scan memanggil `getAll()` tiap kali

**Lokasi:** `announcement_repository_impl.dart` (sebelum optimasi, baris 13–46).

```dart
Future<...> getById(String id) async {
  final result = await getAll();
  ...
  for (final announcement in result.announcements) {
    if (announcement.id == id) return (...);
  }
}
```

Setiap buka detail memanggil ulang data source dan melakukan pencarian linear O(n). Tidak ada TTL, tidak ada fallback ke cache saat data source gagal, dan `FutureProvider` memakai `ref.watch(repositoryProvider)` yang dapat memicu eksekusi ulang saat instance provider berubah.

**Bukti terukur:** `remoteCallsFor1GetAllPlus100GetById = 101`, `elapsedMs = 4.74 ms` (vs 1 panggilan / 2.58 ms setelah optimasi).

### Temuan tambahan (pemeriksaan memori & dokumentasi)

- Tidak ada `dispose()` yang bocor di `ai_assistant_page.dart` (`_controller.dispose()` sudah benar); `ai_assistant_page.dart` juga sudah memakai `ListView.builder`, sehingga tidak diubah pada tugas ini.
- Tidak ada `Image.network` / aset gambar besar di `campus_notify`, sehingga optimasi gambar (`cached_network_image`, `memCacheWidth`) **tidak diterapkan secara placebo** — dicatat sebagai keputusan "tidak relevan" di `performance-report.md`.
- `core/format.dart` sudah murni tanpa `DateFormat()` per panggilan; tidak perlu dioptimasi.

## Baseline metrics ringkas

| Metrik ( Flutter test binding, 200 item ) | Baseline |
|---|---|
| Rata-rata rebuild / siklus (20 siklus) | 27.41 ms |
| Mounted `ListTile` (viewport 800×600) | 7 |
| Panggilan `getToken()` setelah 21 refresh catatan | 21 |
| Panggilan data source (`1× getAll + 100× getById`) | 101 |
| Waktu `1× getAll + 100× getById` | 4.74 ms |

Screenshot bukti baseline: [`screenshots/before-profile.png`](../screenshots/before-profile.png) (dirender dari output terminal `flutter test test/performance_benchmark_test.dart` yang menampilkan `BASELINE_WIDGET` dan `BASELINE_REPO`).
