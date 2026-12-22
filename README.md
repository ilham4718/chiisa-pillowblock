# Chiisa Pillow Block

Generator pillow block UCP, UCF 4-bolt, dan UCFL 2-bolt (FYH) - 88 unit, satu shell per part, tanpa boolean.

| Item | Isi |
| --- | --- |
| Versi | 0.13.0 |
| SketchUp | 2018, 2020, 2025 |
| Paket | `dist/chiisa_pillowblock_v0.13.0.rbz` |

## Fungsi

- UCP 27 ukuran, UCF 4-bolt 25 ukuran, UCFL 2-bolt 36 ukuran.
- Satu komponen berisi grup: Base, Dome, Nipple, Bearing Outer/Inner/Fill, Screw, Shaft.
- Opsi insert bearing, shaft stub, dan grease nipple bisa dimatikan.
- Housing UCFL satu shell hasil skeleton + vertex pool, tanpa boolean/CDT.
- Fillet boss cekung, bead tepi, dan soft/hide edge di adapter.

## Cara pakai

1. Extensions > Chiisa Pillow Block (atau tombol toolbar).
2. Pilih tipe (UCP/UCF/UCFL) dan ukuran (mis. UCP 205).
3. Atur opsi bearing/shaft/nipple, lalu Buat.

## Instalasi

1. Tutup SketchUp.
2. Extension Manager > Install Extension -> pilih `dist/chiisa_pillowblock_v0.13.0.rbz`.
3. Atau salin manual: `chiisa_pillowblock.rb` dan folder `chiisa_pillowblock/` ke `%APPDATA%\SketchUp\SketchUp 20XX\SketchUp\Plugins\`.

## Struktur

```text
chiisa_pillowblock.rb           # loader extension
chiisa_pillowblock/          # modul plugin + ikon
_test/                     # uji headless (tanpa SketchUp)
dist/                      # riwayat rbz
```

## Catatan

- Sumber: katalog FYH halaman 134-135.
- Ada uji headless; `_test` menyimpan skrip uji, berkas .obj/.png tidak ikut di repo.
- Berkas geometri besar (builder, data, ucfl_shell) sengaja dipisah per modul.

## Lisensi

MIT, lihat [LICENSE](LICENSE). Bebas dipakai, diubah, dan dibagikan asal atribusi dipertahankan.

Plugin ini tidak resmi dan tidak berafiliasi dengan Trimble Inc. atau SketchUp. Merek dan data katalog yang disebut adalah milik pemiliknya masing-masing.
