# Kelola Alamat

> Dokumen kerja untuk halaman Kelola Alamat dan pemilih lokasi. Token ada di
> [`DESIGN.md`](../../design/DESIGN.md); registry komponen ada di
> [`components.md`](../../design/components.md).

| Field | Nilai |
| --- | --- |
| Halaman | `Kelola Alamat` + `Pilih Lokasi` |
| Route | `/profile/addresses`, `/profile/addresses/new`, `/profile/addresses/:id/edit`, `/profile/addresses/picker` |
| File utama | `lib/features/address/presentation/pages/` |
| Screen ID Stitch | — (referensi screenshot pengguna) |
| Status | `in-progress` |
| Data | `AddressRepository` + tabel `addresses`; mock hanya fixture test |
| Terakhir diperbarui | `2026-12-09` |
| Referensi | [`DESIGN.md`](../../design/DESIGN.md), [`components.md`](../../design/components.md), [`design-to-code.md`](../../rules/design-to-code.md) |

Status `in-progress`: implementasi dan verifikasi statis; verifikasi visual di
HP fisik diserahkan ke pengguna.

---

## 1. Tujuan

Menyimpan beberapa alamat pengantaran, memilih alamat utama, dan memilih titik
lokasi lewat peta. Pengguna dapat memakai lokasi saat ini atau mencari alamat,
lalu melengkapi label, penerima, nomor HP, dan patokan.

---

## 2. Scope

- Daftar alamat: kartu alamat, badge `Utama`, tambah, ubah, hapus, jadikan
  utama.
- Form alamat: lokasi peta, label `Rumah`/`Kantor`/`Lainnya`, nama penerima,
  nomor HP, alamat lengkap, patokan, catatan kurir, toggle alamat utama.
- Pemilih lokasi full-screen: peta OSM, pin tetap di tengah, geser peta,
  tombol lokasi saat ini, tombol `Cari`, bottom sheet alamat, `Konfirmasi`.
- Pencarian alamat memakai forward geocoding native (`geocoding`), bukan
  autocomplete per ketikan.
- Reverse geocoding native setelah peta berhenti bergeser atau setelah
  lokasi saat ini didapat.
- State izin lokasi: diizinkan, ditolak, ditolak permanen, layanan lokasi mati,
  timeout.
- Alamat tersimpan di tabel `addresses`; invariant satu alamat utama dijaga
  trigger database.
- Entry point dari Profil dan Edit Profil.
- Keranjang membaca alamat utama; `Ubah` membuka daftar alamat; jika belum ada
  alamat, kartu Keranjang menampilkan CTA `Tambah Alamat`.

---

## 3. Di luar scope

- Backend, database, API, auth, repository, dan schema.
- Persistence alamat setelah app ditutup; menunggu backend.
- Autocomplete per ketikan dan penyedia geocoding berbayar.
- Routing, jarak tempuh, ETA, dan live tracking.
- Peta vektor/kustom berbayar; memakai tile raster OSM.
- Pemilihan alamat langsung dari Keranjang/Checkout; saat ini `Ubah` membuka
  halaman pengelolaan, bukan picker khusus checkout.
- Unggah foto alamat dan pin ganda.
- Dark mode.

---

## 4. Inventory (Gate 3)

| Screen | Section | Komponen desain | Token | Gambar | State | Interaksi |
| --- | --- | --- | --- | --- | --- | --- |
| `/profile/addresses` | App bar | Back 48, judul, tambah 48 | `surface`, `on-surface`, `outline-variant` | icon | default; large text | Back; tambah |
| `/profile/addresses` | Daftar | `SavedAddressCard` | `surface-container-lowest`, `outline-variant`, `primary`, `secondary-fixed` | icon | default; pressed; primary; large text | Tap kartu = ubah; menu utama/hapus |
| `/profile/addresses` | Kosong | `AppEmptyState` | `surface-container`, `primary`, `on-surface-variant` | icon | empty | CTA tambah |
| `/profile/addresses` | Hapus | `AlertDialog` | `surface-container-high`, `error` | none | konfirmasi | Batal/hapus |
| `/profile/addresses/new` | App bar | Back 48, judul | `surface`, `on-surface`, `outline-variant` | icon | default; large text | Back |
| `/profile/addresses/new` | Lokasi | `AddressLocationCard` | `surface-container-lowest`, `outline-variant`, `surface-container-low`, `primary` | icon | belum dipilih; terpilih; loading | Pilih/ubah lokasi |
| `/profile/addresses/new` | Detail | `AddressFormSection`, `AppTextField`, `AppCategoryChip` | `surface-container-low`, `outline-variant`, `secondary-container`, `error` | icon | default; focused; error validasi; large text | Input; pilih label |
| `/profile/addresses/new` | Utama | Switch + deskripsi | `primary`, `on-surface-variant` | none | on; off; disabled saat satu-satunya | Toggle |
| `/profile/addresses/new` | Aksi | `AppButton` primary + danger | `primary`, `on-primary`, `error` | icon | default; pressed; loading; large text | Simpan; hapus |
| `/profile/addresses/:id/edit` | Semua | Sama dengan form tambah | sama | icon | terisi; validasi; large text | Simpan; hapus |
| `/profile/addresses/picker` | Peta | `FlutterMap`, tile OSM, filter desaturasi | `surface-container` | tile remote | default; loading tile; error tile | Geser; zoom |
| `/profile/addresses/picker` | Pin | `AddressMapPin` | `primary`, `on-primary`, `shadow` | icon | tetap di tengah | Tidak interaktif |
| `/profile/addresses/picker` | Back | Tombol bulat 48 | `surface-container-lowest`, `on-surface`, `outline-variant` | icon | default; pressed | Kembali |
| `/profile/addresses/picker` | Lokasi saya | Tombol bulat 48 | `surface-container-lowest`, `primary`, `outline-variant` | icon | default; loading; disabled | Ambil lokasi saat ini |
| `/profile/addresses/picker` | Bottom sheet | Sheet radius `xl`, handle, judul, `Cari`, alamat, CTA | `surface-container-lowest`, `outline-variant`, `primary` | icon | loading alamat; alamat ada; gagal | Cari; konfirmasi |
| `/profile/addresses/picker` | Cari | `AddressSearchSheet` | `surface-container-lowest`, `surface-container-low`, `primary` | icon | default; loading; kosong; error | Submit; pilih hasil |
| `/profile/addresses/picker` | Izin | `AlertDialog` | `surface-container-high`, `primary`, `error` | icon | ditolak; ditolak permanen; layanan mati | Buka pengaturan; coba lagi |
| `/profile/addresses/picker` | Atribusi | `SimpleAttributionLayer` | `surface-container`, `on-surface-variant` | none | default | Teks `© OpenStreetMap contributors` |

Catatan: screenshot pengguna adalah referensi layout pemilih lokasi. Warna
hijau pada referensi **tidak** dipakai; seluruh aksen memakai token Seblak
Lokuak. Tile OSM tidak identik dengan Google Maps; filter desaturasi hanya
mendekati nuansa abu-abu.

---

## 5. Component map (Gate 4)

| Komponen desain | Widget existing | Aksi | Path | Alasan |
| --- | --- | --- | --- | --- |
| Tombol | `AppButton` | `reuse` | `lib/core/ui/app_button.dart` | Primary, secondary, danger, loading |
| Field form | `AppTextField` | `reuse` | `lib/core/ui/app_text_field.dart` | Label, validator, helper, keyboard |
| Badge | `AppBadge` | `reuse` | `lib/core/ui/app_badge.dart` | Badge `Utama` |
| Chip label | `AppCategoryChip` | `reuse` | `lib/core/ui/app_category_chip.dart` | Rumah/Kantor/Lainnya |
| Empty state | `AppEmptyState` | `reuse` | `lib/shared/widgets/app_empty_state.dart` | Daftar alamat kosong |
| Section header | `AppSectionHeader` | `reuse` | `lib/core/ui/app_section_header.dart` | Header form bila diperlukan |
| Kartu alamat | — | `create` | `lib/features/address/presentation/widgets/saved_address_card.dart` | Belum ada kartu alamat dengan aksi |
| Kartu lokasi | — | `create` | `lib/features/address/presentation/widgets/address_location_card.dart` | Preview lokasi + buka peta |
| Section form | — | `create` | `lib/features/address/presentation/widgets/address_form_section.dart` | Kartu form berjudul |
| Pin peta | — | `create` | `lib/features/address/presentation/widgets/address_map_pin.dart` | Pin tetap di tengah |
| Sheet pilih lokasi | — | `compose` | `lib/features/address/presentation/widgets/address_picker_sheet.dart` | Judul, alamat, CTA |
| Sheet cari | — | `create` | `lib/features/address/presentation/widgets/address_search_sheet.dart` | Hasil pencarian alamat |
| Dialog izin | — | `compose` | `lib/features/address/presentation/pages/address_map_picker_page.dart` | AlertDialog kontekstual |
| Halaman daftar | — | `create` | `lib/features/address/presentation/pages/address_list_page.dart` | Route baru |
| Halaman form | — | `create` | `lib/features/address/presentation/pages/address_form_page.dart` | Route baru |
| Halaman peta | — | `create` | `lib/features/address/presentation/pages/address_map_picker_page.dart` | Route baru |

---

## 6. State & interaksi

| State | Trigger | Perilaku | Widget |
| --- | --- | --- | --- |
| Default list | Buka `/profile/addresses` | Menampilkan alamat seed; badge `Utama` | `AddressListPage` |
| Empty list | Semua alamat dihapus | Empty state + CTA tambah | `AppEmptyState` |
| Menu alamat | Tap menu kartu | `Jadikan utama`, `Ubah`, `Hapus` | `PopupMenuButton` |
| Hapus | Pilih `Hapus` | Dialog konfirmasi; jika primary, alamat pertama berikutnya jadi utama | `AlertDialog` |
| Form default | Tambah/ubah | Field kosong/terisi; lokasi wajib | `AddressFormPage` |
| Validasi | Simpan dengan field kosong | Pesan error per field; fokus ke field pertama | `Form` |
| Lokasi belum ada | Simpan tanpa lokasi | Error `Pilih lokasi di peta.` | `AddressLocationCard` |
| Simpan sukses | Valid | SnackBar; kembali ke daftar | `AddressFormPage` |
| Peta idle | Buka picker | Reverse geocode titik awal | `AddressMapPickerPage` |
| Geser peta | Gesture berhenti | Debounce 700 ms lalu reverse geocode | `FlutterMap` |
| Reverse loading | Request berjalan | Indikator + `liveRegion` | `AddressPickerSheet` |
| Reverse gagal | Placemark kosong/error | `Alamat tidak terdeteksi`; konfirmasi tetap bisa | `AddressPickerSheet` |
| Lokasi saya | Tap tombol | Cek layanan + izin; ambil posisi; geser peta | `AddressMapPickerPage` |
| Izin ditolak | Request ditolak | Dialog penjelasan; coba lagi | `AlertDialog` |
| Izin permanen | `deniedForever` | Dialog + `Buka Pengaturan` | `AlertDialog` |
| Layanan mati | GPS off | Dialog + `Buka Pengaturan Lokasi` | `AlertDialog` |
| Cari | Tap `Cari` | Sheet pencarian; submit minimal 3 karakter | `AddressSearchSheet` |
| Cari kosong | Tidak ada hasil | Pesan `Alamat tidak ditemukan` | `AddressSearchSheet` |
| Konfirmasi | Tap `Konfirmasi` | Kembali ke form dengan koordinat + alamat | `context.pop` |
| Text scale | >1.5 | Bottom sheet tumbuh; tombol tetap 48; tidak overflow | Semua |
| Landscape | Layar melebar | Peta tetap; sheet maksimal 60% tinggi + scroll | Semua |

---

## 7. Data & repository

- `AddressRepository` (`domain`) + `SupabaseAddressRepository` (`data`):
  `fetchAddresses`, `createAddress`, `updateAddress`, `deleteAddress`,
  `setPrimary`.
- Entity: `SavedAddress` di `domain/entities/` (`id`, `label`,
  `recipientName`, `phone`, `addressLine`, `detail`, `note`, `latitude`,
  `longitude`, `isPrimary`).
- State: `addressProvider` (`AsyncNotifier<List<SavedAddress>>`);
  `primaryAddressProvider` tetap sync untuk header/kartu keranjang.
- Invariant tepat satu alamat utama dijaga trigger `addresses_*`; repository
  tidak membersihkan primary lain sendiri.
- Fixture test: `test/fixtures/address/address_fixture.dart`; tidak ada mock
  alamat di `lib/`.
- Keranjang memetakan `primaryAddressProvider` ke `CartAddress` untuk kartu
  alamat.
- Service: `locationServiceProvider` (geolocator), `geocodingServiceProvider`
  (geocoding native), dapat di-override di test.
- Tile: `https://tile.openstreetmap.org/{z}/{x}/{y}.png`, user agent
  `id.lokuak.app`, atribusi OSM. Tidak ada API key.
- Form memakai preview lokasi statis (bukan peta jaringan) agar ringan dan
  mudah diuji; peta interaktif ada di halaman pemilih lokasi.
- Tidak ada gambar lokal; peta memakai tile remote.

---

## 8. Copy

| Lokasi | Copy |
| --- | --- |
| Judul daftar | `Alamat Tersimpan` |
| Tambah | `Tambah Alamat` |
| Ubah | `Ubah Alamat` |
| Badge utama | `Utama` |
| Menu kartu | `Jadikan utama`, `Ubah`, `Hapus` |
| Empty title | `Belum ada alamat` |
| Empty message | `Tambahkan alamat pengantaran supaya pesananmu diantar ke tempat yang tepat.` |
| Empty CTA | `Tambah Alamat` |
| Section form | `Lokasi Pengantaran`, `Detail Alamat` |
| Label lokasi kosong | `Lokasi belum dipilih` |
| Helper lokasi | `Pilih lokasi di peta supaya alamat lebih akurat.` |
| Aksi lokasi | `Pilih di Peta`, `Ubah Lokasi` |
| Label field | `Label Alamat`, `Nama Penerima`, `Nomor HP`, `Alamat Lengkap`, `Patokan`, `Catatan untuk Kurir` |
| Hint patokan | `Contoh: pagar hitam, seberang warung kopi` |
| Hint catatan | `Contoh: titip ke resepsionis` |
| Toggle utama | `Jadikan alamat utama` |
| Helper utama | `Alamat ini dipakai sebagai alamat pengantaran default.` |
| CTA form | `Simpan Alamat` |
| Hapus alamat | `Hapus Alamat` |
| Dialog hapus | `Hapus alamat?` / `{label} akan dihapus dari daftar alamat.` / `Batal` / `Hapus` |
| Judul peta | `Pilih lokasi` |
| Cari | `Cari` |
| Konfirmasi | `Konfirmasi` |
| Alamat loading | `Mencari alamat...` |
| Alamat gagal | `Alamat tidak terdeteksi. Geser peta atau cari alamat lain.` |
| Tooltip lokasi | `Gunakan lokasi saat ini` |
| Judul cari | `Cari alamat` |
| Hint cari | `Ketik nama jalan, tempat, atau kota` |
| Cari kosong | `Alamat tidak ditemukan. Coba kata kunci lain.` |
| Cari terlalu pendek | `Ketik minimal 3 karakter.` |
| Izin ditolak biasa | `Izin lokasi ditolak. Kamu masih bisa menggeser peta manual.` |
| Lokasi tidak ditemukan | `Lokasi tidak ditemukan. Coba lagi.` |
| Gagal ambil lokasi | `Gagal mengambil lokasi. Coba lagi.` |
| Alamat not found | `Alamat ini mungkin sudah dihapus dari daftar.` |
| Izin ditolak | `Izin lokasi diperlukan` / `Lokuak membutuhkan akses lokasi hanya saat kamu menekan tombol lokasi saat ini.` |
| Layanan mati | `Aktifkan layanan lokasi` / `Layanan lokasi di perangkat sedang mati. Aktifkan untuk menggunakan lokasi saat ini.` |
| Aksi dialog | `Buka Pengaturan`, `Buka Pengaturan Lokasi`, `Coba Lagi`, `Batal` |
| SnackBar simpan | `Alamat berhasil disimpan.` / `Alamat berhasil diperbarui.` |
| SnackBar hapus | `Alamat dihapus.` |
| SnackBar utama | `Alamat utama diperbarui.` |
| Validasi | `Pilih lokasi di peta.`, `Label alamat wajib diisi.`, `Nama penerima wajib diisi.`, `Nomor HP wajib diisi.`, `Nomor HP tidak valid.`, `Alamat lengkap wajib diisi.` |

---

## 9. A11y & responsive

- [ ] Semantics: peta `Peta pemilihan lokasi`, pin `Titik lokasi yang dipilih`,
      tombol punya tooltip/label, hasil cari `button`.
- [ ] Touch target minimal 48×48; pin tidak interaktif.
- [ ] Text scale 1.0–2.0 tanpa clipping; bottom sheet bisa scroll.
- [ ] Lebar 320–430 dp aman; landscape phone tidak overflow.
- [ ] Kontras aman; tidak ada putih di `secondary-container`.
- [ ] `SafeArea` untuk peta, sheet, dan CTA; keyboard tidak menutup field.
- [ ] `liveRegion` saat alamat sedang dicari.
- [ ] Atribusi OSM terlihat dan tidak tertutup sheet/tombol.

---

## 10. Acceptance

- [x] Daftar alamat menampilkan seed, badge utama, dan aksi.
- [x] Tambah/ubah alamat memvalidasi field dan menyimpan ke provider.
- [x] Set primary dan hapus menjaga invariant satu alamat utama.
- [ ] Peta menampilkan tile OSM, pin tengah, dan atribusi (perlu HP fisik).
- [ ] Tombol lokasi saat ini menangani izin, GPS mati, dan timeout (perlu HP).
- [ ] Reverse geocode mengisi alamat; gagal tidak memblokir konfirmasi (perlu HP).
- [ ] Pencarian alamat native menghasilkan hasil atau empty state (perlu HP).
- [x] Form menerima hasil peta dan menyimpan koordinat + alamat.
- [x] Entry point Profil, Edit Profil, Beranda, dan Keranjang terhubung.
- [x] Keranjang menampilkan alamat utama dan state tanpa alamat.
- [x] Tidak ada database/backend/API/auth/persistence.
- [x] `dart format .`, `flutter analyze`, `flutter test` bersih.
- [ ] Visual dicek di HP fisik (pengguna).

---

## 11. Verifikasi

- [x] `dart format .` — 141 files, 0 changed.
- [x] `flutter analyze` — No issues found.
- [x] `flutter test` — 110 tests passed.
- [ ] `flutter run -d <device-id>` di HP fisik
- [x] Layout 320×568 via widget test
- [x] Layout 390×844 via widget test
- [x] Text scale 2.0 via widget test
- [x] Landscape phone via widget test
- [ ] Visual akhir di HP fisik
- [ ] Tile OSM, atribusi, dan fallback tile di HP fisik
- [ ] Izin lokasi dan GPS mati di HP fisik

Matriks lengkap: [`docs/rules/design-to-code.md`](../../rules/design-to-code.md) Gate 6.

---

## 12. Catatan & pertanyaan

- Screenshot pengguna hanya mencakup pemilih lokasi; daftar dan form
  diturunkan dari design system existing dengan persetujuan pengguna.
- Referensi memakai Google Maps dan aksen hijau; implementasi memakai OSM dan
  primary Seblak Lokuak.
- `Cari` memakai forward geocoding native, bukan autocomplete. Jika hasil
  native kurang, opsi berikutnya adalah Photon/MapTiler dengan keputusan baru.
- Atribusi OSM saat ini berupa teks + URL; tautan yang bisa diklik membutuhkan
  `url_launcher` dan persetujuan dependency.
- Keranjang sudah memakai alamat utama; pemilihan alamat langsung dari checkout
  belum termasuk.
- Verifikasi visual dan izin lokasi di HP fisik diserahkan ke pengguna.
