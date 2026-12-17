# Diagram — Seblak Lokuak

> Use case diagram dan skenario aktor. Perilaku yang digambarkan mengikuti
> [`../architecture/README.md`](../architecture/README.md) dan
> [`../architecture/data-model.md`](../architecture/data-model.md).

**Format sumber:** PlantUML, bahasa Indonesia, satu file diagram.
**Hasil render:** PNG (untuk laporan Word) dan SVG (untuk laporan PDF/vektor)
di `rendered/`.

---

## 1. Isi folder

| File | Isi |
| --- | --- |
| `usecase-lokuak.puml` | Diagram gabungan: User, Kasir, Owner |
| `use-case-skenario.md` | Tabel narasi 8 use case inti |
| `rendered/usecase-lokuak.png`, `.svg` | Hasil render diagram gabungan |

Daftar lengkap use case ada di diagram; `use-case-skenario.md` memuat narasi
8 use case inti.

---

## 2. Konvensi diagram

- Nama use case di diagram sama dengan judul di tabel skenario; tanpa kode UC.
- Aktor manusia: **User** (pelanggan, role `user`), **Kasir**, **Owner**. Tidak
  ada aktor Pengunjung/anon karena login wajib di awal aplikasi; RLS `anon`
  untuk baca katalog tetap ada di backend.
- Dashboard Supabase bukan aktor di diagram; pekerjaan owner lewat Dashboard
  Supabase tetap digambarkan sebagai use case milik Owner.
- `<<belum aktif>>`: sudah dirancang atau disiapkan di skema, belum dapat
  dipakai pengguna. Tanpa penanda berarti sudah berjalan di aplikasi.
- Tata letak: judul di atas boundary, dua kolom elips di dalam boundary, User
  di kiri, Kasir (atas) dan Owner (bawah) di kanan, garis asosiasi tanpa panah.
  Kolom kanan diatur lewat hidden link di file `.puml`.
- Panah putus-putus `<<include>>`/`<<extend>>` digambar dari use case sumber ke
  target; target dan use case Kasir/Owner berada di kolom kanan, sumber panah
  User di kolom kiri. User hanya punya garis asosiasi ke use case kolom kiri.
- Tidak ada `legend` di gambar; penanda `<<belum aktif>>` dijelaskan di
  dokumen ini.
- `Masuk ke aplikasi` digambar terhubung ke User. Kasir dan Owner masuk
  lewat layar yang sama; garis ke dua aktor itu tidak digambar agar kolom tetap
  rapi.
- Warna hitam putih: garis, panah, dan teks `#000000`, latar `#FFFFFF`.

---

## 3. Render ulang

Prasyarat: Java (diuji Java 24) dan `plantuml.jar` (tidak di-commit; unduh dari
rilis PlantUML ke folder temp). Layout memakai Graphviz bawaan PlantUML; tidak
perlu memasang Graphviz terpisah.

```powershell
$jar = "$env:TEMP\plantuml.jar"
$src = "docs\diagrams"
java -jar $jar -tpng -o "$PWD\$src\rendered" "$src\*.puml"
java -jar $jar -tsvg -o "$PWD\$src\rendered" "$src\*.puml"
```

Catatan:

- Opsi `-o` dihitung relatif terhadap folder file input; pakai path absolut
  (seperti di atas) agar hasil tidak tersarang di `docs/diagrams/docs/...`.
- Nama file output mengikuti nama di `@startuml`, jadi samakan dengan nama
  file `.puml`.
- Setelah render, buka PNG untuk memeriksa keterbacaan (label, garis, legenda)
  sebelum dipakai di laporan.

---

## 4. Saat memperbarui

- Perubahan perilaku/fitur: ubah `.puml` yang terdampak, render ulang PNG dan
  SVG, lalu perbarui `use-case-skenario.md` bila use case intinya berubah.
- Fitur yang baru berjalan: lepas penanda `<<belum aktif>>` pada use case-nya.
- Jangan menampilkan fitur yang belum aktif sebagai aktif.
- Perubahan dokumen arsitektur tetap di [`../architecture/README.md`](../architecture/README.md)
  dan [`../architecture/data-model.md`](../architecture/data-model.md); folder
  ini hanya diagram dan skenario.
