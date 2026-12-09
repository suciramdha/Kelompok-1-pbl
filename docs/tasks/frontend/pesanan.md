# Pesanan

> Dokumen kerja untuk halaman Pesanan. Token ada di
> [`DESIGN.md`](../../design/DESIGN.md); registry komponen ada di
> [`components.md`](../../design/components.md).

| Field | Nilai |
| --- | --- |
| Halaman | `Pesanan` |
| Route | `/orders` |
| File utama | `lib/features/orders/presentation/pages/orders_page.dart` |
| Screen ID Stitch | `c60bf40707b647c783bdaf626116aa1f` |
| Status | `done` |
| Mock | `lib/features/orders/presentation/mock/orders_mock.dart` |
| Terakhir diperbarui | 2026-12-03 |
| Referensi | [`DESIGN.md`](../../design/DESIGN.md), [`components.md`](../../design/components.md), [`design-to-code.md`](../../rules/design-to-code.md) |

Status `done`: implementasi selesai, `flutter analyze` bersih, dan 18 test
orders lulus. Visual di HP fisik diserahkan ke pengguna.

---

## 1. Tujuan

Menampilkan pesanan aktif dan riwayat dalam satu layar. Pengguna bisa
mencari pesanan, melihat isi keranjang per transaksi, membatalkan pesanan
yang masih `Dikonfirmasi`, memesan ulang, dan membuka `Detail Pesanan`.

---

## 2. Scope

- Header ringkas `Pesanan` + search; tanpa brand header, alamat, ETA, atau tabs.
- Section `Pesanan Sedang Diproses` dan `Riwayat Sebelumnya`; count dinamis.
- Filter di bawah search: `Semua / Dalam Proses / Selesai / Dibatalkan`;
  count hanya di `Dalam Proses`; filter berlaku ke seluruh daftar.
- Card order-level: satu card = satu pesanan/checkout berisi 1..n item.
- Metode `Delivery`/`Pick Up` tampil sebagai teks + ikon di bawah badge status
  hanya di card aktif; card selesai/batal tanpa metode; metode lengkap ada di
  Detail Pesanan.
- Item row mengikuti pola `CartItemTile`: nama, opsi `Label: nilai`, qty,
  harga baris rata bawah kolom teks, thumbnail 56 di kanan, tag level pedas.
- Maksimal 3 item tampil; `+N menu lainnya` membuka `Detail Pesanan`.
- `Total Pesanan` + metode bayar + catatan biaya (jika ada).
- Aksi per status:
  - `Dikonfirmasi`: `Batalkan` + `Detail Pesanan`.
  - `Sedang Dimasak` / `Dalam Pengiriman`: `Hubungi Warung` + `Detail Pesanan`.
  - `Pesanan Selesai`: `Pesan Lagi` + `Detail Pesanan`.
  - `Dibatalkan`: `Detail Pesanan` saja.
- Dialog konfirmasi pembatalan; state berubah in-memory dan pindah ke riwayat.
- `Pesan Lagi` menambahkan seluruh line item ke keranjang lalu membuka `/cart`.
- Search berdasarkan ID, tanggal, dan nama menu; hasil kosong punya state sendiri.
- `Detail Pesanan` membuka route `/orders/:id/tracking` (halaman detail penuh).
- Bottom nav badge mengikuti jumlah pesanan aktif.

---

## 3. Di luar scope

- Live tracking, peta, ETA, progress bar, dan notifikasi real-time.
- Ulasan/rating.
- Backend, database, API, auth, repository, dan persistence.
- Pembayaran/refund nyata; pembatalan hanya state mock.
- WhatsApp/`url_launcher`; `Hubungi Warung` masih SnackBar prototype.
- Edit item dari riwayat; `Pesan Lagi` menambahkan item read-only.

---

## 4. Inventory (Gate 3)

| Screen | Section | Komponen desain | Token | Gambar | State | Interaksi |
| --- | --- | --- | --- | --- | --- | --- |
| `/orders` | Header | Judul, subtitle, bantuan | `on-surface`, `on-surface-variant` | icon | default; large text | Bantuan SnackBar |
| `/orders` | Search | Field pencarian | `surface-container-lowest`, `outline-variant`, `secondary-container` | icon | empty; filled; focused; clear | Cari lokal; clear |
| `/orders` | Filter | `AppCategoryChip` horizontal | `primary`, `on-primary`, `secondary-fixed` | none | semua; dalam proses; selesai; dibatalkan; large text | Filter seluruh daftar; count aktif |
| `/orders` | Aktif | `AppSectionHeader` + `OrderCard` | `secondary-container`, `secondary-fixed` | remote 56 | default; 1–3 item; >3 item; large text | Detail; batalkan; hubungi |
| `/orders` | Riwayat | `AppSectionHeader` + `OrderCard` | `outline-variant`, `surface-container` | remote 56 | selesai; dibatalkan; detail; pesan lagi | Detail; pesan lagi |
| `/orders` | Card | Meta, item row, total, aksi | lihat `DESIGN.md` §Pesanan | remote | default; pressed; disabled; large text | Tap aksi |
| `/orders` | Batalkan | `AlertDialog` | `error`, `surface` | none | default; confirm; cancel | `Ya, Batalkan` mengubah status |
| `/orders` | Empty/no results | `AppEmptyState` / inline | `surface-container`, `primary` | icon | empty; no results | Mulai pesan / reset |

---

## 5. Component map (Gate 4)

| Komponen desain | Widget existing | Aksi | Path | Alasan |
| --- | --- | --- | --- | --- |
| Halaman Pesanan | — | `create` | `lib/features/orders/presentation/pages/orders_page.dart` | Route `/orders` sebelumnya placeholder |
| Kartu pesanan | — | `create` | `lib/features/orders/presentation/widgets/order_card.dart` | Order-level; satu-satunya pemakaian |
| Item pesanan | `CartItemTile` (pola) | `create` | `lib/features/orders/presentation/widgets/order_item_row.dart` | Versi read-only; tanpa stepper/Edit |
| Badge status | `AppBadge` | `compose` | `lib/features/orders/presentation/widgets/order_status_badge.dart` | Tone/ikon per status; label ringkas saat text besar |
| Tag pedas | `_SpiceTag` cart | `create` + promote | `lib/shared/widgets/app_spice_tag.dart` | Dipakai cart + orders; pindah ke shared |
| CTA | `AppButton` | `extend` | `lib/core/ui/app_button.dart` | Tambah varian `dangerTonal` untuk `Batalkan` |
| Section header | `AppSectionHeader` | `reuse` | `lib/core/ui/app_section_header.dart` | Judul + count |
| Filter chip | `AppCategoryChip` | `extend` | `lib/core/ui/app_category_chip.dart` | Tambah `count` + `tone` primary + semantics |
| Empty state | `AppEmptyState` | `reuse` | `lib/shared/widgets/app_empty_state.dart` | Tidak ada pesanan |
| Gambar item | `AppNetworkImage` | `reuse` | `lib/core/ui/app_network_image.dart` | Loading/error/fallback |
| Harga | `formatRupiah` | `reuse` | `lib/core/utils/rupiah.dart` | Format konsisten |
| Data + state | — | `create` | `lib/features/orders/presentation/models/order_record.dart`, `mock/orders_mock.dart`, `providers/orders_provider.dart` | Mock in-memory; tanpa repository |
| Route | — | `edit` | `lib/app/router/app_router.dart` | `/orders` memakai `OrdersPage`; detail memakai `OrderDetailPage` |
| Badge nav | `AppBottomNav` | `extend` | `lib/core/layout/app_bottom_nav.dart` | Badge dinamis; default 0/hidden |
| Shell | `_AppShell` | `edit` | `lib/app/router/app_router.dart` | `ConsumerWidget` membaca jumlah aktif |

Tidak ada dependency baru.

---

## 6. State & interaksi

| State | Trigger | Perilaku | Widget |
| --- | --- | --- | --- |
| Default | Buka `/orders` | Header, search, 2 pesanan aktif, 3 riwayat | `OrdersPage` |
| Search | Ketik di field | Filter ID/tanggal/nama menu; section kosong disembunyikan; item >3 dibuka semua | `OrderCard(expandItems: true)` |
| Filter | Tap `Semua`/`Dalam Proses`/`Selesai`/`Dibatalkan` | Filter seluruh daftar; `Dalam Proses` hanya aktif; `Selesai`/`Dibatalkan` hanya riwayat terkait; count aktif dari hasil search | `AppCategoryChip`, `OrdersPage` |
| Filter kosong | Filter terpilih tidak punya hasil | `Pesanan tidak ditemukan` + `Tampilkan Semua` (reset query + filter) | `_NoResults` |
| No results | Query tanpa hasil | `Pesanan tidak ditemukan` + `Tampilkan Semua` (reset query + filter) | `_NoResults` |
| Empty | Provider kosong | `Belum ada pesanan` + `Mulai Pesan` | `AppEmptyState` |
| Detail | Tap `Detail Pesanan` / `+N` | `context.push` ke `/orders/:id/tracking` | `OrdersPage` |
| Batalkan | Tap `Batalkan` | Dialog `Batalkan pesanan?`; `Ya, Batalkan` mengubah status, pindah riwayat, SnackBar | `OrderCard`, `AlertDialog` |
| Batalkan ditolak | Status bukan `Dikonfirmasi` | Tombol tidak tampil; provider juga menolak | `OrdersNotifier.cancelOrder` |
| Pesan Lagi | Tap `Pesan Lagi` | Semua line item ditambahkan ke cart (merge), buka `/cart` | `CartController.addItem` |
| Hubungi Warung | Tap | SnackBar prototype | `OrdersPage` |
| Large text | Scale >1.5 | Badge memakai label ringkas; meta/total/aksi menumpuk | `OrderCard` |
| Landscape / >600 | Lebar besar | Konten maksimal 600 dan center | `OrdersPage` |
| Image loading/error | Gambar remote | Placeholder/fallback `AppNetworkImage` | `AppNetworkImage` |

---

## 7. Data & mock

- `orders_mock.dart` (`// MOCK ONLY — hapus saat backend tersedia.`):
  - 2 aktif: `SLK-20241028-092` (`Dikonfirmasi`, Pick Up, 5 menu),
    `SLK-20241028-091` (`Sedang Dimasak`, Delivery, 3 menu).
  - 3 riwayat: `SLK-20241026-044` dan `SLK-20241022-108` (`Pesanan Selesai`),
    `SLK-20241018-012` (`Dibatalkan`, alasan `Bahan topping habis`).
- `OrderRecord`: `id`, `createdAt`, `dateLabel`, `status`, `fulfillment`,
  `items`, `total`, `paymentLabel`, `note`, `cancelReason`, `isPaid`.
- `OrderItem`: `menuId`, `name`, `imageSeed`, `unitPrice`, `quantity`,
  `optionLines`, `note`, `spiceLevel`, `isCustomize`.
- `OrderOptionLine`: `label` + `values`; ditampilkan `Label: nilai`.
- Harga mengikuti data Beranda/Detail Menu:
  - Mie Rawit + Pangsit = 15.000; Es Kosong 2.000; total 17.000.
  - Nasi Ayam Penyet 18.000 + Teh Telur 10.000 = 28.000.
  - Mie Jontor 12.000.
  - Seblak 28.000 + Nuget 10.000 + Teh Es 5.000 = 43.000; total 48.000
    termasuk ongkir & layanan.
  - Card 5 menu: Mie Rawit 15.000 + Nuget 10.000 + Teh Es 5.000 +
    Es Kosong 2.000 + Teh Telur 10.000 = 42.000.
- `Pangsit Goreng Renyah` adalah topping Mie Rawit, bukan menu terpisah.
- UI state: `ordersProvider`, `activeOrdersCountProvider`; pencarian lokal.
- Gambar: `RemoteImages.dish(imageSeed)`; tidak memakai URL Stitch.
- Data saat ini: mock in-memory; migrasi pesanan ke Supabase pada M5
  (`docs/tasks/backend/README.md`).

---

## 8. Copy

| Lokasi | Copy |
| --- | --- |
| Header | `Pesanan`, `Pantau pesanan aktif dan riwayatmu.` |
| Search | `Cari menu atau nomor pesanan` |
| Section aktif | `Pesanan Sedang Diproses`, `{n} Pesanan Aktif` |
| Section riwayat | `Riwayat Sebelumnya`, `{n} Pesanan` |
| Filter | `Semua`, `Dalam Proses` + count aktif, `Selesai`, `Dibatalkan` |
| Card | `Total Pesanan`, `+{n} menu lainnya`, `Detail Pesanan` |
| Aksi | `Batalkan`, `Hubungi Warung`, `Pesan Lagi` |
| Dialog | `Batalkan pesanan?`, `Pesanan #{id} akan dibatalkan. Tindakan ini tidak bisa diurungkan.`, `Kembali`, `Ya, Batalkan` |
| No results | `Pesanan tidak ditemukan`, `Coba kata kunci lain atau reset pencarian.`, `Tampilkan Semua` |
| Empty | `Belum ada pesanan`, `Yuk pesan menu favoritmu dulu.`, `Mulai Pesan` |
| SnackBar | `Pesanan dibatalkan.`, `Hubungi warung belum tersedia di prototype.`, `Pusat bantuan belum tersedia di prototype.` |

---

## 9. A11y & responsive

- [x] Semantics: tombol punya label; gambar punya `semanticLabel`; status
      dibawa teks + ikon, bukan warna saja.
- [x] Touch target minimal 48; `AppButton` memakai `MaterialTapTargetSize.padded`.
- [x] Text scale 1.0–2.0: badge memakai label ringkas saat >1.5; meta/total/
      aksi menumpuk.
- [x] Lebar 320–430 aman; 320 + scale 2.0 lulus widget test.
- [x] Landscape phone aman; konten maksimal 600 dan center.
- [x] Kontras aman; tidak ada putih di `secondary-container`.
- [x] `SafeArea`; daftar scroll; tanpa keyboard di halaman ini.
- [x] Gambar remote punya loading/error/fallback `AppNetworkImage`.
- [ ] Uji TalkBack/VoiceOver di perangkat.

---

## 10. Acceptance

- [x] Header, search, section aktif/riwayat, dan card tampil.
- [x] Card 5 menu hanya menampilkan 3 item + `+2 menu lainnya`; total 42.000.
- [x] Nama menu mengikuti Beranda; `Pangsit` diperlakukan sebagai topping.
- [x] Harga per baris dan total konsisten.
- [x] `Batalkan` hanya untuk `Dikonfirmasi`; dialog dan perubahan state bekerja.
- [x] `Pesan Lagi` menambahkan item ke cart dan membuka `/cart`.
- [x] Search, no-results, dan empty state bekerja.
- [x] Filter `Semua/Dalam Proses/Selesai/Dibatalkan` bekerja; count aktif dinamis.
- [x] Badge bottom nav mengikuti jumlah pesanan aktif.
- [x] Tidak ada database/backend/repository/auth.
- [x] `flutter analyze` bersih; `flutter test` lulus.
- [ ] Visual akhir di HP fisik.

---

## 11. Verifikasi

| Pemeriksaan | Hasil |
| --- | --- |
| `dart format` file berubah | Lulus |
| `flutter analyze` | `No issues found!` |
| `flutter test` | Lulus (56 test; termasuk 18 test orders + 1 test `AppSpiceTag`) |
| Layout 390×844 | Widget test orders lulus |
| Layout 360×844 | Widget test orders lulus |
| Layout 320×844 + text scale 2.0 | Lulus tanpa overflow |
| Landscape phone 844×390 | Lulus; konten maksimal 600 |
| Empty / no results | Widget test lulus |
| Filter + count aktif | Widget test lulus |
| `flutter run -d <device-id>` | Diserahkan ke pengguna (HP fisik) |
| Gambar remote / fallback | Diverifikasi lewat `AppNetworkImage`; visual pengguna |

---

## 12. Catatan & keputusan

1. **Sections, bukan tabs** — keputusan diskusi; Stitch masih menampilkan tabs,
   implementasi memakai sections + search agar tidak duplikasi kontrol.
2. **Header ringkas** — brand/alamat/ETA dari header Beranda tidak dipakai di
   `/orders`; alamat hanya relevan di detail.
3. **Satu card = satu checkout** — semua item dari keranjang yang sama tampil
   dalam satu card, bukan satu card per menu.
4. **3 + N** — maksimal 3 item per card; sisanya lewat `Detail Pesanan`.
   Saat search aktif, semua item ditampilkan agar hasil tidak tersembunyi.
5. **Pangsit = topping** — `Pangsit Goreng Renyah` tidak lagi menjadi menu
   terpisah; harga Mie Rawit 15.000 sudah termasuk topping.
6. **Batalkan** — hanya status `Dikonfirmasi`; state berubah in-memory, pindah
   ke riwayat, badge nav ikut berubah. Untuk pembayaran lunas, dialog
   menampilkan info refund; mock yang dibatalkan memakai Tunai/COD.
7. **Pesan Lagi** — menambahkan seluruh line item ke `cartProvider` dengan
   `canEdit: false`; item digabung berdasarkan signature cart. Bukan membuat
   pesanan baru dan bukan persistence.
8. **Detail Pesanan** — route `/orders/:id/tracking` memakai `OrderDetailPage`;
   dokumen kerja ada di [`detail-pesanan.md`](detail-pesanan.md).
9. **Hubungi Warung** — SnackBar prototype karena belum ada `url_launcher`.
10. **Komponen** — `AppSpiceTag` dipromosikan dari cart ke shared;
    `AppOrderHistoryCard` yang sebelumnya direncanakan di shared tidak dipakai,
    diganti `OrderCard` fitur. `AppButton` mendapat varian `dangerTonal`;
    `AppCategoryChip` mendapat `count` opsional.
11. **Filter** — mengikuti Stitch: row `Semua`/`Dalam Proses`/`Selesai`/
    `Dibatalkan` di bawah search, selected `primary`. Count hanya di
    `Dalam Proses`; count dihitung dari hasil search. Filter berlaku ke seluruh
    daftar; `Tampilkan Semua` pada no-results mereset query + filter. Row
    memakai horizontal scroll agar aman di 320 dp/text scale 2.0.
12. **Badge besar** — pada text scale >1.5 label status dipendekkan
    (`Konfirmasi`, `Dimasak`, `Dikirim`, `Selesai`, `Batal`) agar tidak overflow;
    label penuh tetap dipakai pada skala normal.
13. **Tanggal** — `dateLabel` disimpan di mock untuk menghindari dependency
    `intl`; tidak ada formatter baru.
14. **Follow-up** — `Diskon Kupon` di detail dan verifikasi visual di HP fisik.
