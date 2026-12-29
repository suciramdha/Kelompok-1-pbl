# Registry Komponen Flutter — Seblak Lokuak

> Baca file ini sebelum membuat widget baru. Aturan reuse ada di
> `docs/rules/reuse.md`; aturan implementasi ada di `docs/rules/flutter.md`.
> Theme canonical ada di `docs/design/DESIGN.md`.

**Platform produk:** Android/iOS handphone only. Web hanya development lokal
berbingkai handphone; tidak ada desktop atau layout tablet khusus. Tidak ada
komponen hover/mouse/desktop navigation.

**Gambar:** remote URL (curated Unsplash/Picsum fallback, Pravatar, Placehold);
tidak ada asset lokal untuk gambar desain. Jangan memakai URL
`lh3.googleusercontent.com/aida-public/...`.

**Status:** `ada` = sudah dibuat, `rencana` = belum dibuat, `tidak dipakai` =
sengaja tidak digunakan.

---

## 1. Screen inventory

| Screen | Screen ID | Route usulan | Status |
| --- | --- | --- | --- |
| Beranda | `54c4f90aaeed4c4bb07def3ad1d3b0c5` | `/home` | active |
| Detail Menu - Mie Rawit Hijau | `4d0cd885dbc347b5ad311319c5315786` | `/menu/:id` | active |
| Kustomisasi Seblak Prasmanan | `680464cfe0ee49968995424276b050be` | `/menu/:id/customize` | active |
| Keranjang & Checkout Delivery | `bf1c60ee794b45788adcd987f8f81168` | `/cart` | active |
| Detail Pesanan (Status & Pelacakan) | `788bf895ca3b4ee6a023e64146d3e621` | `/orders/:id/tracking` | active |
| Riwayat Pesanan | `c60bf40707b647c783bdaf626116aa1f` | `/orders` | active |
| Profil Pengguna & Pengaturan Akun | `a72f939cff8c40baa006a93c868fe84b` | `/profile` | active |
| Edit Profil Pengguna | `9da500fabcac4eac9947a449383b3616` | `/profile/edit` | active |
| Kelola Alamat & Pilih Lokasi | — (referensi screenshot pengguna) | `/profile/addresses` | active |
| Login | `2be9f4282c89493fb5f8e8ed9a56a96c` | `/login` | active |
| Register | `c9cd2df561ef42a4bfd2f478c22d3a93` | `/register` | active |
| Setup konfigurasi Supabase | — (layar turunan) | app start | active |
| Owner lama | — (route lama) | `/staff` | redirect guard ke `/owner` |
| Dashboard Kasir POS (Papan Pesanan Kasir) | `0fa193bf69ca4a7190514f0bcadcd088` | `/kasir` | active |
| Pesanan Kasir | `484fe3f168234d94acfc9cb88338606a` | `/kasir/orders` | active |
| Riwayat Kasir | — (layar turunan) | `/kasir/history` | active |
| Detail Pesanan Kasir | — (layar turunan) | `/kasir/:id` | active |
| Ringkasan Owner | — (layar turunan) | `/owner` | active lokal; drawer dashboard |
| Menu Owner | — (layar turunan) | `/owner/menu` | active lokal; CRUD + habis/unggulan, urutan dalam kategori hanya naik/turun kartu |
| Kategori Owner | — (layar turunan) | `/owner/categories` | active lokal; CRUD, urutan hanya naik/turun kartu |
| Opsi & Topping Owner | — (layar turunan) | `/owner/options` | active lokal; grup + opsi, urutan hanya naik/turun kartu |
| Laporan Penjualan Owner | — (layar turunan) | `/owner/reports` | active lokal; detail baca-saja |
| Pengaturan Outlet Owner | — (layar turunan) | `/owner/outlet` | active lokal; jam operasional + koordinat + delivery/biaya |
| Warung Pedas Express Food Ordering | `a74e6a7b08804e1e933592c3e57e3e24` | — | hidden legacy |

Kelola Alamat adalah layar turunan non-Stitch; referensi layout berasal dari
screenshot pengguna dan diadaptasi ke token Seblak Lokuak. Dashboard Kasir POS
memiliki screen Stitch tersendiri dan memakai token Seblak Lokuak. Owner
adalah layar turunan: bentuknya wajib disetujui sebelum coding, memakai
token yang ada, dan tidak menambah kosakata visual baru. Owner memakai
drawer hamburger ala dashboard web tanpa bottom bar. **Jangan
implementasikan** screen hidden legacy.

---

## 2. Komponen inti

| Komponen desain | Sumber | Widget Flutter | Path | Varian | Status | Catatan |
| --- | --- | --- | --- | --- | --- | --- |
| Button / Primary | Stitch | `AppButton` | `lib/core/ui/app_button.dart` | primary, secondary, neutral, onBrand, ghost, danger, dangerTonal | ada | content-sized + padding; hit target 48; icon leading/trailing; `labelMaxLines` untuk CTA 2 baris; `dangerTonal` = `error-container`/`on-error-container` |
| Text field | Stitch | `AppTextField` | `lib/core/ui/app_text_field.dart` | default, error, read-only, disabled, multiline | ada | Label + trailing slot, leading + suffix icon (toggle kata sandi), validator, helper, focus/error; counter tersembunyi saat `maxLength`; `minLines`/`maxLines` untuk alamat dan catatan |
| Card/container | Stitch | `AppCard` | `lib/core/ui/app_card.dart` | elevated, outlined, filled | rencana | Radius/elevation theme |
| Badge/chip | Stitch | `AppBadge` | `lib/core/ui/app_badge.dart` | neutral, brand, success, secondary, danger | ada | Pill; `label-small`; ikon opsional 14; tanpa putih di `secondary-container` |
| App scaffold | Stitch | `AppScaffold` | `lib/core/layout/app_scaffold.dart` | default, with-bottom-nav | rencana | SafeArea, app bar, bottom nav |
| Phone frame web dev | Turunan layout handphone | `AppPhoneFrame` | `lib/core/layout/app_phone_frame.dart` | web aktif, non-web passthrough | ada | Maksimal 480 dp, tengah browser, dialog/sheet ikut terbingkai |
| Empty state | Stitch | `AppEmptyState` | `lib/shared/widgets/app_empty_state.dart` | default | ada | Icon, judul, pesan, CTA; dipakai Keranjang + Pesanan |
| Spice tag | Stitch | `AppSpiceTag` | `lib/shared/widgets/app_spice_tag.dart` | thumbnail overlay | ada | Pill `primary` + `Lv n`; dipakai `CartItemTile` + `OrderItemRow` |
| Error state | Stitch | `AppErrorState` | `lib/shared/widgets/app_error_state.dart` | inline, full-screen | rencana | Pesan + retry |
| Loading state | Stitch | `AppLoadingState` | `lib/shared/widgets/app_loading_state.dart` | spinner, skeleton | rencana | Tanpa delay palsu |
| Bottom navigation | Stitch | `AppBottomNav` | `lib/core/layout/app_bottom_nav.dart` | Beranda/Pesanan/Profil | ada | 3 item; hit target 48; badge Pesanan dinamis dari jumlah aktif |
| Add button | Stitch | `AppAddButton` | `lib/core/ui/app_add_button.dart` | circle 48 | ada | Default visual/hit 48; di Kustomisasi dipakai 32/32 untuk tombol + collapsed |
| Remote image | RemoteImages | `AppNetworkImage` | `lib/core/ui/app_network_image.dart` | thumbnail, hero, avatar | ada | loading/error/fallback + semanticLabel |
| Section header | Stitch | `AppSectionHeader` | `lib/core/ui/app_section_header.dart` | required, optional | ada | Aksen bar 8×20, judul, pill, deskripsi; badge turun di text scale >1.5 |
| Option card | Stitch | `AppOptionCard` | `lib/core/ui/app_option_card.dart` | selected, unselected | ada | Radio ring + dot; tag; trailing label; dipakai Kuah |

---

## 3. Komponen khas Seblak Lokuak

| Komponen desain | Widget Flutter | Path | Status | Catatan |
| --- | --- | --- | --- | --- |
| Sticky order bar | `AppStickyOrderBar` | `lib/core/layout/app_sticky_order_bar.dart` | ada | Total, harga, CTA `Lihat Pesanan`; translusen + blur |
| Dish card | `AppDishCard` | `lib/shared/widgets/app_dish_card.dart` | ada | Thumbnail 96×96; tap seluruh kartu ke Detail Menu; tanpa `+`; fallback full-width saat text scale >1.5; `isAvailable=false` → badge `Habis` + tap nonaktif |
| Dish grid card | `AppDishGridCard` | `lib/shared/widgets/app_dish_grid_card.dart` | ada | Grid 2 kolom; gambar atas; tap seluruh kartu ke Detail Menu; tanpa `+`; `isAvailable=false` → badge `Habis` di gambar + tap nonaktif |
| Warung card | `AppWarungCard` | `lib/shared/widgets/app_warung_card.dart` | rencana | Hero 16:9; rating, jarak, minimum order |
| Spice level badge | `AppSpiceLevelBadge` | `lib/core/ui/app_spice_level_badge.dart` | ada | Level 0–5; gradient token |
| Category chip | `AppCategoryChip` | `lib/core/ui/app_category_chip.dart` | ada | Pill; selected `secondary-container`/`primary` via `tone`; `count` opsional untuk filter status |
| UMKM badge | `AppUmkmBadge` | `lib/core/ui/app_umkm_badge.dart` | ada | `secondary-fixed`; catatan drift |
| Quantity stepper | `AppQuantityStepper` | `lib/core/ui/app_quantity_stepper.dart` | ada | Tanpa background; tombol 32/ikon 16; hit target 32 (Flutter, disetujui); `min`/`max`; `collapseAtMin`; `emphasizeIncrease`; `onDecrementAtMin` + label a11y; dipakai konfirmasi hapus Keranjang |
| Topping tile | `AppToppingTile` | `lib/core/ui/app_topping_tile.dart` | ada | Checkbox 24 + harga; check `on-secondary-container`; row >48 |
| Spice selector | `AppSpiceSelector` | `lib/core/ui/app_spice_selector.dart` | ada | Kartu radio 3 level; tag; tanpa default |
| Temperature selector | `AppTemperatureSelector` | `lib/core/ui/app_temperature_selector.dart` | ada | Radio card Dingin/Panas; tanpa default; hanya Jus Jeruk |
| Note field | `AppNoteField` | `lib/core/ui/app_note_field.dart` | ada | Textarea 120 + counter; focus `secondary-container`; opsi `minLines`/`maxLines`/`showCounter` untuk catatan driver satu baris |
| Order status timeline | `AppOrderStatusTimeline` | `lib/shared/widgets/app_order_status_timeline.dart` | ada | Horizontal normal, vertikal saat lebar <360/text scale >1.3; langkah + state; dipakai Detail Pesanan |
| Order history card | `AppOrderHistoryCard` | `lib/shared/widgets/app_order_history_card.dart` | tidak dipakai | Diganti `OrderCard` di fitur orders; hanya satu fitur memakai |

Catatan: tabel ini adalah **rencana**, bukan instruksi membuat semua file
sekarang. Buat komponen saat screen pertama membutuhkannya.

---

## 4. Komponen per fitur

| Fitur | Widget | Path | Status |
| --- | --- | --- | --- |
| home | `HomePage` | `lib/features/home/presentation/pages/home_page.dart` | ada |
| home | `HomeHeader` | `lib/features/home/presentation/widgets/home_header.dart` | ada |
| home | `HeroBanner` | `lib/features/home/presentation/widgets/hero_banner.dart` | ada |
| home | `CategoryFilterBar` | `lib/features/home/presentation/widgets/category_filter_bar.dart` | ada |
| home | `MenuSection` | `lib/features/home/presentation/widgets/menu_section.dart` | ada; `snackGrid` untuk Cemilan |
| home | `FeaturedCard` | `lib/features/home/presentation/widgets/featured_card.dart` | ada |
| menu | `MenuHero` | `lib/features/menu/presentation/widgets/menu_hero.dart` | ada; 4:3 + badge Terlaris kanan atas |
| menu | `MenuInfoSection` | `lib/features/menu/presentation/widgets/menu_info_section.dart` | ada; waktu masak, harga, deskripsi, badge `Habis` saat `isAvailable=false` |
| menu | `DetailBottomBar` | `lib/features/menu/presentation/widgets/detail_bottom_bar.dart` | ada; quantity, total, CTA; CTA nonaktif saat menu habis |
| menu | `MenuDetailPage` | `lib/features/menu/presentation/pages/menu_detail_page.dart` | ada; semua menu; item customizable dialihkan router ke Kustomisasi |
| menu | `MenuCustomizePage` | `lib/features/menu/presentation/pages/menu_customize_page.dart` | ada; Seblak Prasmanan |
| menu | `CustomizeInfoSection` | `lib/features/menu/presentation/widgets/customize_info_section.dart` | ada; info tanpa harga |
| menu | `CustomizeSpiceGrid` | `lib/features/menu/presentation/widgets/customize_spice_grid.dart` | ada; 6 level, grid 2 kolom, badge Rekomendasi |
| menu | `CustomizeToppingRow` | `lib/features/menu/presentation/widgets/customize_topping_row.dart` | ada; thumbnail 80×80, harga + stepper dalam satu parent; stacked <300 dp / text scale >1.5 |
| menu | `CustomizeBottomBar` | `lib/features/menu/presentation/widgets/customize_bottom_bar.dart` | ada; ringkasan racikan + total + CTA; CTA nonaktif saat menu habis |
| menu | `CustomizeToast` | `lib/features/menu/presentation/widgets/customize_toast.dart` | ada; feedback tambah racikan |
| cart | `CartPage` | `lib/features/cart/presentation/pages/cart_page.dart` | ada; `/cart`, app bar + 7 section + sticky checkout + empty state |
| cart | `CartCardSurface` | `lib/features/cart/presentation/widgets/cart_section_card.dart` | ada; permukaan kartu putih + border + radius |
| cart | `CartSectionCard` | `lib/features/cart/presentation/widgets/cart_section_card.dart` | ada; header ikon + judul + isi berjarak |
| cart | `CartAddressCard` | `lib/features/cart/presentation/widgets/cart_address_card.dart` | ada; alamat terpilih delivery, catatan kondisional, badge, `Ubah`; state kosong + CTA tambah |
| cart | `CartSavedAddressSheet` | `lib/features/cart/presentation/widgets/cart_saved_address_sheet.dart` | ada; bottom sheet alamat tersimpan single-select + tambah/kelola alamat |
| cart | `CartItemTile` | `lib/features/cart/presentation/widgets/cart_item_tile.dart` | ada; thumbnail 80 di kanan; nama + baris pilihan (`Tingkat Kepedasan`/`Topping`/`Suhu`/`Kuah`, maks. 2 baris + ellipsis) + harga di kiri; badge `Edit` pill border `primary` tinggi 32/hit = visual (jika `canEdit`) + stepper; tanpa deskripsi menu; `Edit` membuka Detail/Kustomisasi terisi lalu `updateItem`; tanpa icon hapus; `−` qty 1 memicu dialog konfirmasi; baris catatan membuka drawer |
| cart | `CartItemNoteSheet` | `lib/features/cart/presentation/widgets/cart_item_note_sheet.dart` | ada; bottom sheet edit catatan item, textarea borderless + `Simpan` |
| cart | `DriverNoteCard` | `lib/features/cart/presentation/widgets/driver_note_card.dart` | ada; input driver 120 tanpa quick tag |
| cart | `CartPhoneCard` | `lib/features/cart/presentation/widgets/cart_phone_card.dart` | ada; field nomor handphone/WhatsApp wajib via `AppTextField` + `validateIndonesianPhone`, helper untuk penjual, terisi awal dari nomor profil |
| cart | `PaymentMethodCard` | `lib/features/cart/presentation/widgets/payment_method_card.dart` | ada; QRIS/COD single-select |
| cart | `CartFulfillmentCard` | `lib/features/cart/presentation/widgets/cart_fulfillment_card.dart` | ada; Delivery/Pick Up 2 kolom/stacked, default belum dipilih, status pill; Delivery nonaktif dengan subtitle `Delivery belum tersedia` selama pilot |
| cart | `OrderSummary` | `lib/features/cart/presentation/widgets/order_summary.dart` | ada; quote server: subtotal, ongkir/jarak delivery, layanan, total; state memuat/gagal+coba lagi/menunggu alamat |
| cart | `CartCheckoutBar` | `lib/features/cart/presentation/widgets/cart_checkout_bar.dart` | ada; label total besar + CTA `Pesan Sekarang` |
| orders | `OrdersPage` | `lib/features/orders/presentation/pages/orders_page.dart` | ada; `/orders`, header + search + filter status, sections aktif/riwayat, empty/no results |
| orders | `OrderCard` | `lib/features/orders/presentation/widgets/order_card.dart` | ada; satu card = satu checkout; meta + status; metode aktif di bawah status; item 3+N; total; aksi per status; reason batal |
| shared | `OrderItemRow` | `lib/shared/widgets/order_item_row.dart` | ada; read-only `CartItemTile`; thumbnail 56 kanan; opsi label: nilai; catatan `Catatan: nilai` bila ada; qty; harga rata bawah; dipakai di Pesanan + Detail Pesanan + kartu kasir; `dimmedPrice` untuk pesanan batal |
| orders | `OrderStatusBadge` | `lib/features/orders/presentation/widgets/order_status_badge.dart` | ada; `AppBadge`; label ringkas saat text scale >1.5 |
| orders | `OrderDetailPage` | `lib/features/orders/presentation/pages/order_detail_page.dart` | ada; `/orders/:id/tracking`, status + timeline + rincian + aksi + not found |
| orders | `OrderDetailStatusCard` | `lib/features/orders/presentation/widgets/order_detail_status_card.dart` | ada; ikon/label status, fulfillment, waktu, deskripsi, timeline, alasan batal |
| orders | `OrderDetailSummaryCard` | `lib/features/orders/presentation/widgets/order_detail_summary_card.dart` | ada; semua item, subtotal, ongkir dan layanan terpisah, total |
| orders | `OrderDetailAddressCard` | `lib/features/orders/presentation/widgets/order_detail_address_card.dart` | ada; snapshot alamat delivery: penerima, HP, alamat, patokan, catatan |
| orders | `OrderDetailItemRow` | `lib/features/orders/presentation/widgets/order_detail_item_row.dart` | tidak dipakai; diganti `OrderItemRow` agar Detail Pesanan identik dengan kartu riwayat |
| orders | `OrderDetailActions` | `lib/features/orders/presentation/widgets/order_detail_actions.dart` | ada; refresh/bantuan atau pesan lagi/bantuan |
| tracking | `CourierCard` | `lib/features/orders/presentation/widgets/courier_card.dart` | tidak dipakai; live tracking/kurir di luar scope Detail Pesanan |
| profile | `ProfilePage` | `lib/features/profile/presentation/pages/profile_page.dart` | ada; shell branch 2; `profiles` + sesi, loading/error/empty state |
| profile | `ProfileHeader` | `lib/features/profile/presentation/widgets/profile_header.dart` | ada; brand mark + bell 48 + avatar 32 dari profil aktif |
| profile | `ProfileSummaryCard` | `lib/features/profile/presentation/widgets/profile_summary_card.dart` | ada; kontak 2 baris + banner dukungan |
| profile | `ProfileSectionCard` | `lib/features/profile/presentation/widgets/profile_section_card.dart` | ada; judul + kartu putih + divider inset |
| profile | `PreferenceTile` | `lib/features/profile/presentation/widgets/preference_tile.dart` | ada; ikon 24 tanpa background; tanpa subtitle |
| profile | `EditProfilePage` | `lib/features/profile/presentation/pages/edit_profile_page.dart` | ada; `/profile/edit`, top-level tanpa bottom nav |
| profile | `EditProfileAvatarSection` | `lib/features/profile/presentation/widgets/edit_profile_avatar_section.dart` | ada; avatar 96 + kamera 36/hit 48 + fallback inisial |
| profile | `EditProfileDataCard` | `lib/features/profile/presentation/widgets/edit_profile_data_card.dart` | ada; 5 field, badge status, validasi, ID read-only |
| profile | `EditProfileAddressCard` | `lib/features/profile/presentation/widgets/edit_profile_address_card.dart` | ada; alamat utama + aksi kelola |
| profile | `profileInitials` | `lib/features/profile/presentation/widgets/profile_initials.dart` | ada; helper inisial fallback avatar |
| auth | `LoginPage` | `lib/features/auth/presentation/pages/login_page.dart` | ada; `/login`, wajib sebelum masuk aplikasi, Google & Lupa Password nonaktif |
| auth | `RegisterPage` | `lib/features/auth/presentation/pages/register_page.dart` | ada; `/register`, password min. 8 + konfirmasi, Google nonaktif |
| auth | `AuthHeader`, `AuthPasswordField`, `AuthErrorBanner`, `AuthInfoBanner`, `AuthDivider`, `AuthGoogleButton`, `AuthBottomSwitch` | `lib/features/auth/presentation/widgets/auth_form_widgets.dart` | ada; widget form bersama Login/Register + validator/copy auth |
| setup | `SupabaseSetupPage` | `lib/features/setup/presentation/supabase_setup_page.dart` | ada; tampil saat konfigurasi Supabase kosong |
| owner | `OwnerShell` | `lib/features/owner/presentation/widgets/owner_widgets.dart` | ada lokal; app bar hamburger + drawer Operasional/Katalog/Bisnis/Akun, badge Mode Kasir/Menu, tanpa bottom bar |
| payment | `QrisPaymentPage` | `lib/features/payment/presentation/pages/qris_payment_page.dart` | ada; `/cart/payment`, QR dinamis dari total keranjang + state loading/siap/error/sukses |
| payment | `QrisSummaryCard` | `lib/features/payment/presentation/widgets/qris_summary_card.dart` | ada; `Total Pembayaran` + nominal primary + penanda nominal otomatis |
| payment | `QrisCard` | `lib/features/payment/presentation/widgets/qris_card.dart` | ada; QR hitam-putih di bidang putih, quiet zone, 248 dp turun saat text scale besar |
| payment | `QrisLoadingState` | `lib/features/payment/presentation/widgets/qris_loading_state.dart` | ada; status `liveRegion` saat menyiapkan QR |
| payment | `QrisErrorState` | `lib/features/payment/presentation/widgets/qris_error_state.dart` | ada; copy per `QrisFailure` + `Coba Lagi` |
| payment | `QrisSuccessCard` | `lib/features/payment/presentation/widgets/qris_success_card.dart` | ada; konfirmasi lokal (mock) setelah `Saya Sudah Bayar` |
| payment | `QrisActionBar` | `lib/features/payment/presentation/widgets/qris_action_bar.dart` | ada; CTA primary full width + safe area |
| address | `AddressListPage` | `lib/features/address/presentation/pages/address_list_page.dart` | ada; `/profile/addresses`, daftar kartu, empty state, tambah/ubah/hapus/utama |
| address | `AddressFormPage` | `lib/features/address/presentation/pages/address_form_page.dart` | ada; `/profile/addresses/new` dan `/:id/edit`, validasi, lokasi wajib, toggle utama, hapus |
| address | `AddressMapPickerPage` | `lib/features/address/presentation/pages/address_map_picker_page.dart` | ada; peta OSM full-screen, pin tengah, lokasi saat ini, cari, konfirmasi |
| address | `SavedAddressCard` | `lib/features/address/presentation/widgets/saved_address_card.dart` | ada; label + ikon, badge `Utama`, penerima, HP, alamat, patokan, menu aksi |
| address | `AddressFormSection` | `lib/features/address/presentation/widgets/address_form_section.dart` | ada; kartu putih berjudul + ikon untuk field form |
| address | `AddressLocationCard` | `lib/features/address/presentation/widgets/address_location_card.dart` | ada; preview lokasi statis 140 dp, error, tombol pilih/ubah |
| address | `AddressMapPin` | `lib/features/address/presentation/widgets/address_map_pin.dart` | ada; pin tengah 48 `primary` + border `on-primary` |
| address | `AddressPickerSheet` | `lib/features/address/presentation/widgets/address_picker_sheet.dart` | ada; handle, judul, `Cari`, blok alamat loading/error, `Konfirmasi` |
| address | `AddressSearchSheet` | `lib/features/address/presentation/widgets/address_search_sheet.dart` | ada; pencarian native, min. 3 karakter, hasil, empty state |
| address | `MapConfig` | `lib/core/constants/map_config.dart` | ada; tile OSM, UA `id.lokuak.app`, atribusi, zoom, debounce |
| kasir | `KasirOrderBoardPage` | `lib/features/kasir/presentation/pages/kasir_order_board_page.dart` | ada; `/kasir`, papan pesanan realtime dari Supabase via `KasirRepository` + `kasir_providers`; pesanan hari ini non-cancelled |
| kasir | `KasirOrdersPage` | `lib/features/kasir/presentation/pages/kasir_orders_page.dart` | ada; `/kasir/orders`, semua pesanan lintas tanggal dari stream yang sama: pencarian nomor/nama pelanggan/menu, chip Semua/Belum Bayar/Dimasak/Siap Ambil/Selesai/Dibatalkan, memakai `KasirOrderCard` |
| kasir | `KasirPaymentPage` | `lib/features/kasir/presentation/pages/kasir_payment_page.dart` | ada; `/kasir/payment`, khusus pickup belum lunas terlama dulu, pencarian/filter metode awal/status, meja poster QRIS statis resmi merchant utuh tanpa crop atau tunai dengan uang diterima/kembalian; migrasi RPC pickup sudah diterapkan ke dev |
| kasir | `KasirHistoryPage` | `lib/features/kasir/presentation/pages/kasir_history_page.dart` | ada; `/kasir/history`, pesanan selesai/dibatalkan terbaru dulu, pencarian nomor/nama pelanggan/menu, chip Semua/Selesai/Dibatalkan, ringkasan jumlah selesai dan total lunas dari hasil filter (pesanan batal tidak dihitung), kartu ledger berkolom khusus Riwayat dengan rel status, metadata Pengambilan/Pembayaran/Status bayar tanpa dot pemisah, dan tombol Detail Pesanan ramping ke detail yang sama |
| kasir | `KasirOrderAuditSection` | `lib/features/kasir/presentation/widgets/kasir_order_audit_section.dart` | ada; catatan waktu nyata `order_status_history` dan pembayaran terkonfirmasi pada detail selesai/dibatalkan, termasuk uang diterima/kembalian untuk tunai lunas yang nominalnya tercatat, tanpa pelaku |
| kasir | `KasirBottomNav` | `lib/features/kasir/presentation/widgets/kasir_bottom_nav.dart` | ada; navigasi bawah kasir terparameter tab aktif; Dashboard/Pesanan/Bayar/Riwayat membuka halaman, Status belum tersedia; label aktif hanya tab terpilih |
| kasir | `KasirOrderCard` | `lib/features/kasir/presentation/widgets/kasir_order_card.dart` | ada; kartu pesanan pada papan kasir dan halaman Pesanan kasir, badge status via `AppBadge`; waktu >= 1 hari tampil sebagai tanggal absolut |
| kasir | `KasirOrderDetailPage` | `lib/features/kasir/presentation/pages/kasir_order_detail_page.dart` | ada; `/kasir/:id`, detail pesanan kasir dari `kasirOrderDetailProvider` (mencari di seluruh daftar pesanan dari stream dashboard); kartu status + Informasi Pelanggan + catatan + kartu rincian, aksi di aliran gulir meniru Detail Pesanan pelanggan |
| kasir | `KasirOrderStatusSection` | `lib/features/kasir/presentation/widgets/kasir_order_detail_sections.dart` | ada; kartu status permukaan polos meniru `OrderDetailStatusCard`: `KasirOrderStatusPill`, kalimat status, teks "Berikutnya: ...", waktu masuk sekunder, timeline; helper `kasirOrderHeadlineLabel`/`kasirOrderNextStepText`/`kasirOrderWaitingLabel` |
| kasir | `KasirOrderCustomerSection` | `lib/features/kasir/presentation/widgets/kasir_order_detail_sections.dart` | ada; kartu `surfaceContainerLowest` + border `outlineVariant` + radius `lg`: baris atas judul `Informasi Pelanggan` + pill cara pengambilan kanan (`secondaryFixed`/`onSecondaryFixedVariant`, radius penuh, ikon toko/antar; pickup `Ambil di Outlet`, delivery `Diantar ke Alamat` — bentuk pendek pill lewat `kasirOrderFulfillmentPillLabel`, beda dari baris dashboard `Ambil Sendiri di Outlet`), baris identitas avatar lingkaran `errorContainer`/`onErrorContainer` inisial nama penerima (huruf pertama `kasirOrderRecipientName`, fallback `Pelanggan` → `P`, dekoratif/`ExcludeSemantics`) + nama `titleLarge` + nomor HP pemesan terformat berkelompok empat (`kasirFormattedPhoneNumber`, awalan +62/62 dinormalkan ke lokal 0, non-digit fallback teks apa adanya) dengan ikon telepon, baris tombol `Chat` selebar kartu di bawah baris identitas (radius penuh, token `whatsapp`/`onWhatsApp`, ikon `chat_bubble_outline_rounded` + `Chat` di tengah, tinggi sentuh 48) hanya bila nomor valid menurut `kasirWhatsAppUrl`, semantics persis `Chat WhatsApp ke <nomor>`, `url_launcher` (`externalApplication`, SnackBar bila gagal dibuka); nomor tidak valid hanya tampil sebagai nomor terformat tanpa baris tombol, blok alamat antar bila ada di bawah baris identitas/tombol (nama penerima bila beda dari judul, baris alamat utama, `Patokan:`, `HP Penerima:` teks biasa bila beda dari HP pemesan, `Catatan alamat:`); kepala kartu bertumpuk saat lebar <340 dp / text scale >1.3 |
| kasir | `KasirOrderSummarySection` | `lib/features/kasir/presentation/widgets/kasir_order_detail_sections.dart` | ada; kartu rincian meniru `OrderDetailSummaryCard`: kepala rincian + keadaan bayar kata polos (Sudah Bayar/Menunggu Konfirmasi Pembayaran/Belum Dibayar) + metode, item memakai `OrderItemRow` bersama, blok tagihan dengan panduan pembayaran, rincian biaya sekunder, total menonjol |
| kasir | `KasirOrderNoteSection` | `lib/features/kasir/presentation/widgets/kasir_order_detail_sections.dart` | ada; catatan seluruh pesanan sebagai strip `surfaceContainerLow` polos di atas kartu rincian |
| kasir | `KasirOrderDetailActions` | `lib/features/kasir/presentation/widgets/kasir_order_detail_sections.dart` | ada; aksi di aliran gulir meniru `OrderDetailActions`: langkah status primer, Bayar di Outlet untuk pickup/Konfirmasi Bayar delivery sekunder, Selesai pickup belum lunas nonaktif dengan penjelasan; error aksi inline di atas tombol |
| owner | `OwnerSummaryPage` | `lib/features/owner/presentation/pages/owner_summary_page.dart` | ada lokal; omzet lunas hari ini, operasional, katalog/outlet, terlaris, pesanan terbaru, aksi cepat |
| owner | `OwnerMenuPage`, `OwnerMenuFormPage` | `lib/features/owner/presentation/pages/owner_menu_pages.dart` | ada lokal; cari nama/filter/urutan menu, habis/unggulan, naik/turun dalam kategori, form tanpa input slug dan tanpa input/metadata urutan; menu baru/pindah kategori masuk paling bawah, upload foto galeri/kamera atau file web + grup/opsi; field URL manual dihapus, URL lama tetap tampil sampai diganti |
| owner | `OwnerCategoriesPage`, `OwnerCategoryFormPage` | `lib/features/owner/presentation/pages/owner_category_pages.dart` | ada lokal; cari nama, aktif/nonaktif, naik/turun, hapus hanya kosong, tanpa input/metadata slug dan tanpa input/metadata urutan; kategori baru masuk paling bawah |
| owner | `OwnerOptionsPage`, form grup/opsi | `lib/features/owner/presentation/pages/owner_option_pages.dart` | ada lokal; cari nama, dua bagian grup dan opsi, validasi min/max/tipe, tanpa input/metadata slug dan tanpa input/metadata urutan; grup/opsi baru masuk paling bawah dalam scope-nya |
| owner | `OwnerReportsPage`, `OwnerReportDetailPage` | `lib/features/owner/presentation/pages/owner_reports_page.dart` | ada lokal; periode, rincian lunas, terlaris, transaksi, detail baca-saja |
| owner | `OwnerOutletPage` | `lib/features/owner/presentation/pages/owner_outlet_page.dart` | ada lokal; identitas, jam operasional/tutup sementara, peta/koordinat, delivery dan biaya, konfirmasi simpan |
| kasir | `OwnerReturnBanner` | `lib/features/kasir/presentation/widgets/owner_return_banner.dart` | ada lokal; hanya akun owner di Mode Kasir, tombol Kembali ke Owner |

Catatan: `AddressMapPickerPage` memakai tile raster OSM dengan filter
desaturasi; tidak ada Google Maps atau API key. Atribusi OSM wajib terlihat.

---

## 5. Cara update registry

1. Cek tabel dan cari komponen setara.
2. Tentukan layer: primitive, composite shared, feature widget, atau private.
3. Buat file + test/preview jika komponen baru.
4. Update baris: widget, path, varian, status, catatan.
5. Jika API berubah: update semua call site dan test.
6. Jika promosi ke shared: pindahkan file, update import, update tabel.
7. Jika dihapus: ubah status menjadi `tidak dipakai` dan jelaskan.

---

## 6. Aturan gambar

- URL gambar: `lib/core/constants/remote_images.dart`.
- Tile peta: `lib/core/constants/map_config.dart` (bukan `RemoteImages`).
- Foto makanan/hero: curated Unsplash direct URL; fallback Picsum seed.
- Avatar: Pravatar; placeholder: Placehold.co.
- `Image.network` hanya di `AppNetworkImage`.
- Wajib `fit`, `loadingBuilder`, `errorBuilder`, `semanticLabel`.
- URL deterministik; avatar punya fallback inisial.
- Jangan memakai URL Figma/Stitch, `source.unsplash.com`, atau `Image.asset`
  untuk gambar desain.
- Asset platform (launcher/splash) dikecualikan.

---

## 7. Dokumen terkait

- `docs/rules/reuse.md`
- `docs/rules/flutter.md`
- `docs/design/DESIGN.md`
- `docs/design/stitch-theme-audit.md`
- `docs/rules/design-to-code.md`

