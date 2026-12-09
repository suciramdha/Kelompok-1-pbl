# Tasks Frontend — Seblak Lokuak

> Lembar kerja per halaman. Dokumen ini bukan design system dan bukan aturan
> global. Index dan changelog proyek ada di
> [`../README.md`](../README.md).

**Scope:** lapisan UI dari aplikasi full-stack. Data halaman dibaca lewat
repository Supabase; halaman yang belum dimigrasikan masih memakai mock.
**Platform:** Android/iOS handphone saja.

---

## Dokumen acuan

| Dokumen | Isi |
| --- | --- |
| [`AGENTS.md`](../../../AGENTS.md) | Kontrak kerja, aturan non-negosiabel, DoD |
| [`docs/architecture/README.md`](../../architecture/README.md) | Role, alur, environment, batasan |
| [`docs/architecture/data-model.md`](../../architecture/data-model.md) | Tabel, RLS, RPC |
| [`docs/rules/backend.md`](../../rules/backend.md) | Migrasi, RLS, trigger, secrets |
| [`docs/rules/design-to-code.md`](../../rules/design-to-code.md) | Gate 1–7 dan verifikasi |
| [`docs/rules/flutter.md`](../../rules/flutter.md) | Aturan implementasi Flutter |
| [`docs/rules/reuse.md`](../../rules/reuse.md) | Reuse/compose/extend/create |
| [`docs/design/DESIGN.md`](../../design/DESIGN.md) | Token dan spesifikasi visual |
| [`docs/design/components.md`](../../design/components.md) | Registry komponen + screen inventory |
| [`docs/tasks/backend/README.md`](../backend/README.md) | Milestone M0–M6 |

Screen ID dan status desain Stitch ada di `docs/design/components.md` §1.
Jangan menduplikasi daftar itu di sini.

---

## Isi folder

| File | Isi |
| --- | --- |
| [`_template.md`](_template.md) | Template kerja untuk satu halaman |
| [`beranda.md`](beranda.md) | Beranda (`/home`) |
| [`detail-menu.md`](detail-menu.md) | Detail Menu (`/menu/:id`) |
| [`kustomisasi-menu.md`](kustomisasi-menu.md) | Kustomisasi Menu (`/menu/:id/customize`) |
| [`keranjang.md`](keranjang.md) | Keranjang & Checkout (`/cart`) |
| [`pembayaran-qris.md`](pembayaran-qris.md) | Pembayaran QRIS (`/cart/payment`) |
| [`pesanan.md`](pesanan.md) | Pesanan (`/orders`) |
| [`detail-pesanan.md`](detail-pesanan.md) | Detail Pesanan (`/orders/:id/tracking`) |
| [`profil.md`](profil.md) | Profil (`/profile`) |
| [`edit-profil.md`](edit-profil.md) | Edit Profil (`/profile/edit`) |
| [`kelola-alamat.md`](kelola-alamat.md) | Kelola Alamat & Pilih Lokasi (`/profile/addresses`) |

Halaman lain dibuat saat halaman tersebut mulai dikerjakan, bukan sebagai file
kosong.

---

## Daftar halaman

| Halaman | Route | Status | Dokumen |
| --- | --- | --- | --- |
| Beranda | `/home` | `done` | [`beranda.md`](beranda.md) |
| Detail Menu | `/menu/:id` | `done` | [`detail-menu.md`](detail-menu.md) |
| Kustomisasi Menu | `/menu/:id/customize` | `done` | [`kustomisasi-menu.md`](kustomisasi-menu.md) |
| Keranjang & Checkout | `/cart` | `done` | [`keranjang.md`](keranjang.md) |
| Pembayaran QRIS | `/cart/payment` | `done` | [`pembayaran-qris.md`](pembayaran-qris.md) |
| Detail Pesanan | `/orders/:id/tracking` | `in-progress` | [`detail-pesanan.md`](detail-pesanan.md) |
| Pesanan | `/orders` | `done` | [`pesanan.md`](pesanan.md) |
| Profil | `/profile` | `done` | [`profil.md`](profil.md) |
| Edit Profil | `/profile/edit` | `in-progress` | [`edit-profil.md`](edit-profil.md) |
| Kelola Alamat & Pilih Lokasi | `/profile/addresses` | `in-progress` | [`kelola-alamat.md`](kelola-alamat.md) |

`in-progress` di sini berarti implementasi dan verifikasi statis lulus, tetapi
verifikasi visual/e2e di HP fisik belum dijalankan. Halaman tersebut tetap
memakai mock sampai dimigrasikan pada M3–M5.

Nama file di atas adalah rencana. File baru dibuat saat halaman mulai
dikerjakan, bukan sebagai dokumen kosong.

Screen hidden legacy **tidak** masuk daftar kerja.

### Arti status

| Status | Arti |
| --- | --- |
| `todo` | Belum dikerjakan; masih placeholder atau belum ada |
| `in-progress` | Sedang diimplementasikan atau menunggu verifikasi visual |
| `blocked` | Menunggu keputusan, desain, atau dependency |
| `done` | Implementasi dan verifikasi utama lulus; follow-up dicatat |

---

## Kapan dokumen halaman dibuat

1. Selesaikan Gate 1–2 untuk halaman tersebut.
2. Isi inventory Gate 3 dan component map Gate 4 dari Stitch + kode aktual.
3. Salin `_template.md` menjadi `{nama-halaman}.md`.
4. Implementasikan halaman (Gate 5).
5. Perbarui status, acceptance, dan verifikasi di perubahan yang sama.

Untuk halaman yang sudah selesai seperti Beranda, isi dokumen dari kode aktual,
bukan dari ingatan atau asumsi.

---

## Aturan isi

- Satu halaman satu file; nama file kebab-case Indonesia.
- Taut ke `DESIGN.md` dan `components.md`; **jangan menyalin** nilai token.
- Taut ke `AGENTS.md` dan `docs/rules/*`; **jangan menyalin** aturan.
- Jangan mengarang section, state, copy, atau gambar. Tulis `TBD` dan tanyakan.
- Mock wajib ditandai `// MOCK ONLY` di kode dan dicatat di dokumen.
- Halaman yang memakai mock menyebutkan milestone migrasinya (M3–M5), bukan
  mengklaim backend sudah ada.
- Dokumen ini tidak menggantikan laporan Gate 7.

---

## Urutan pengerjaan yang disarankan

1. Beranda — selesai.
2. Detail Menu — selesai.
3. Kustomisasi Menu.
4. Keranjang & Checkout.
5. Detail Pesanan.
6. Pesanan — selesai.
7. Profil.

Urutan 3–5 mengikuti alur pemesanan. Migrasi data halaman mengikuti milestone
backend (M3–M5), bukan urutan ini.

---

## Verifikasi minimum per halaman

```bash
dart format .
flutter analyze
flutter test
flutter run -d <device-id>
```

`flutter run` dijalankan di HP fisik pengguna via USB debugging. **JANGAN**
menyalakan emulator Android tanpa izin eksplisit pengguna. Jangan memakai
`flutter build apk` untuk verifikasi rutin.

Matriks layout dan checklist lengkap ada di
[`docs/rules/design-to-code.md`](../../rules/design-to-code.md) Gate 6.
Layout 320–430 dan text scale 2.0 dicek lewat widget test; visual akhir di HP
fisik. Pastikan gambar remote dan fallback tampil.
