# Lokuak

Aplikasi delivery UMKM **Seblak Lokuak**: pelanggan memesan, kasir memproses,
owner mengelola menu. Flutter di sisi klien, Supabase di sisi data.

**Platform:** Android/iOS handphone saja. **Tema:** light-only.
**Status:** pilot teknis — pickup-only, pembayaran dikonfirmasi manual kasir.

---

## Stack

| Bagian | Teknologi |
| --- | --- |
| Klien | Flutter, Dart `^3.13.2`, Material 3 |
| State | `flutter_riverpod` + repository |
| Routing | `go_router` |
| Data | Supabase (Postgres, Auth, Realtime, RLS) |
| Peta | `flutter_map` + tile OpenStreetMap |
| Font | Plus Jakarta Sans (bundled) |

Tanpa Docker: pengembangan memakai project Supabase `dev`, bukan stack lokal.

---

## Role

| Role | Kemampuan |
| --- | --- |
| `user` | Lihat katalog tanpa login, pesan setelah login, kelola alamat, lihat status pesanan |
| `kasir` | Lihat pesanan masuk, ubah status, konfirmasi pembayaran |
| `owner` | Semua akses kasir + kelola menu/opsi/kategori + ringkasan harian |

Selama pilot, layar kasir/owner belum ada; pesanan diproses lewat dashboard
Supabase dengan pengaman trigger di database.

---

## Prasyarat

- Flutter SDK dengan Dart `^3.13.2`
- Android device dengan USB debugging (verifikasi visual) atau iOS device
- Supabase CLI (`supabase --version`)
- Project Supabase `dev` dan `prod` (dibuat manual di dashboard)

---

## Setup

```bash
flutter pub get
supabase link --project-ref <dev-ref>
supabase db push --remote
```

Typegen Dart belum tersedia di Supabase CLI 3.5.0; DTO Supabase ditulis manual
di `data/models/` dengan `fromRow`/`toMap` tanpa dependency codegen.

Untuk dev, salin `assets/config/supabase_dev.example.json` menjadi
`assets/config/supabase_dev.json`, lalu isi `SUPABASE_URL` dan
`SUPABASE_ANON_KEY` dari project dev. Kalau kamu menerima `.env` dari pemilik
project, salin kedua nilai itu dari `.env` ke file JSON tersebut. Setelah itu
cukup:

```bash
flutter run -d <device-id>
```

File `assets/config/supabase_dev.json` di-gitignore dan hanya dibaca di debug.
Build release/CI tetap memakai `--dart-define` atau `--dart-define-from-file`.
File itu tetap ikut ter-bundle di build yang dibuat dari mesin ini, jadi jangan
pernah menaruh `service_role` di dalamnya.

`service_role` tidak pernah dipakai di aplikasi. Keamanan data bergantung pada
RLS, bukan pada kerahasiaan `anon key`.

---

## Perintah

```bash
flutter pub get
dart format .
flutter analyze
flutter test
flutter run -d <device-id>
```

Verifikasi visual memakai HP fisik via USB debugging. Jangan menyalakan emulator
tanpa izin, dan jangan memakai `flutter build apk` untuk verifikasi rutin.

---

## Struktur

```text
lib/
  main.dart
  app/          # app, router, theme
  core/         # ui, layout, constants, utils, supabase client
  features/
    <fitur>/
      data/         # DTO + repository Supabase
      domain/       # entity + interface repository
      presentation/ # pages, widgets, providers
  shared/       # widget lintas fitur
supabase/
  migrations/   # satu file per perubahan skema
  seed.sql      # data awal untuk dev
```

Detail arsitektur: `docs/architecture/README.md`.
Bentuk tabel dan RLS: `docs/architecture/data-model.md`.

---

## Dokumentasi

| Dokumen | Isi |
| --- | --- |
| `AGENTS.md` | Kontrak kerja agent, aturan non-negosiabel, DoD |
| `docs/architecture/README.md` | Role, alur, environment, batasan pilot |
| `docs/architecture/data-model.md` | Tabel, kolom, RLS, RPC, snapshot |
| `docs/rules/backend.md` | Migrasi, RLS, trigger, secrets |
| `docs/rules/flutter.md` | Struktur, theme, Riverpod, layout, testing |
| `docs/rules/reuse.md` | Reuse dan ekstraksi komponen |
| `docs/rules/design-to-code.md` | Gate 1–7, MCP, verifikasi |
| `docs/design/DESIGN.md` | Token dan spesifikasi visual |
| `docs/design/components.md` | Registry komponen |
| `docs/tasks/README.md` | Index task + changelog |

---

## Batasan pilot

- Pickup-only; opsi delivery tampil tapi belum bisa dipilih.
- Pembayaran dikonfirmasi manual oleh kasir; belum ada payment gateway.
- Tanpa alur lupa password; reset dilakukan manual oleh owner.
- Tanpa backup otomatis (Free tier); upgrade ke Pro sebelum rilis publik.
- Upload foto menu belum ada; gambar memakai remote URL.
