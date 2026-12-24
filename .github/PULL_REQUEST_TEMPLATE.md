## Judul

`feat(scope): deskripsi singkat`

## Masalah

Jelaskan bug atau kebutuhan yang dipecahkan, tautkan issue (`Closes #12`).

## Solusi

Jelaskan perubahan logis dan alasan pendekatan yang dipilih.

## Cara uji

1. Langkah reproduksi / verifikasi manual (5 menit).
2. `flutter analyze`
3. `dart format --output=none --set-exit-if-changed lib test`
4. `flutter test test/validate_note_test.dart`

## Screenshot

Tempel screenshot Bukti UI / hasil tes di `screenshots/`.

## Checklist

- [ ] Branch berasal dari `develop` dan berumur < 3 hari
- [ ] Perubahan < 300 baris, satu tujuan
- [ ] `flutter analyze` bersih dan `flutter test` hijau
- [ ] Issue tertutup otomatis via `Closes #<nomor>`
