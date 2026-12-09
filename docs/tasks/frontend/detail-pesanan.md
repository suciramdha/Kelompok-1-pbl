# Detail Pesanan

> Dokumen kerja untuk halaman Detail Pesanan. Token ada di
> [`DESIGN.md`](../../design/DESIGN.md); registry komponen ada di
> [`components.md`](../../design/components.md).

| Field | Nilai |
| --- | --- |
| Halaman | `Detail Pesanan` |
| Route | `/orders/:id/tracking` |
| File utama | `lib/features/orders/presentation/pages/order_detail_page.dart` |
| Screen ID Stitch | `788bf895ca3b4ee6a023e64146d3e621` |
| Status | `in-progress` |
| Mock | `lib/features/orders/presentation/mock/orders_mock.dart` |
| Terakhir diperbarui | `2026-12-03` |
| Referensi | [`DESIGN.md`](../../design/DESIGN.md), [`components.md`](../../design/components.md), [`design-to-code.md`](../../rules/design-to-code.md) |

Status `in-progress`: implementasi selesai dan verifikasi statis lulus; e2e
di HP fisik diserahkan ke pengguna.

---

## 1. Tujuan

Menampilkan detail satu pesanan: status terkini, progres pickup/delivery,
seluruh item yang dibeli, rincian pembayaran, dan aksi lanjutan sesuai status.
Halaman ini juga menjadi tujuan `Detail Pesanan` dan `+N menu lainnya` dari
daftar Pesanan.

---

## 2. Scope

- App bar `Detail Pesanan` + nomor pesanan + aksi bantuan.
- Status card: ikon + label status, metode `Delivery`/`Pick Up`, waktu update,
  deskripsi status, dan timeline 4 langkah.
- Timeline pickup: `Dikonfirmasi → Dimasak → Siap Diambil → Selesai`.
- Timeline delivery: `Dikonfirmasi → Dimasak → Diantar → Selesai`.
- Semua item pesanan ditampilkan tanpa batas 3 + N.
- Item memakai `OrderItemRow` yang sama dengan kartu riwayat: tile
  `surface-container-low`, thumbnail 56 di kanan + tag pedas overlay, nama +
  qty sejajar di kanan, baris opsi, catatan italic, dan harga baris rata bawah
  kolom teks; tanpa Edit/stepper/garis footer.
- Rincian belanja: subtotal, biaya ongkir/layanan (jika ada), catatan biaya,
  dan total pembayaran.
- Status `Dibatalkan`: tanpa timeline, alasan batal ditampilkan.
- Aksi: `Perbarui Status` + `Butuh Bantuan? Hubungi CS` untuk pesanan aktif;
  `Pesan Lagi` + `Butuh Bantuan? Hubungi CS` untuk selesai/batal.
- `Pesan Lagi` menambahkan seluruh item ke keranjang lalu membuka `/cart`.
- State `Pesanan tidak ditemukan` untuk ID yang tidak ada.
- Responsive handphone 320–430 dp, text scale 1.0–2.0, landscape phone.

---

## 3. Di luar scope

- Live tracking GPS, peta, ETA, progress real-time, kurir, dan notifikasi push.
- Pembatalan dari halaman detail; aksi `Batalkan` tetap di daftar Pesanan.
- Ulasan/rating dan bukti foto.
- Refund/pembayaran nyata; label pembayaran hanya snapshot mock.
- Backend, database, API, auth, repository, dan persistence.
- Edit item dari detail; snapshot pesanan read-only.

---

## 4. Inventory (Gate 3)

| Screen | Section | Komponen desain | Token | Gambar | State | Interaksi |
| --- | --- | --- | --- | --- | --- | --- |
| `/orders/:id/tracking` | App bar | Back, judul, nomor, bantuan | `surface`, `on-surface`, `on-surface-variant`, `outline-variant` | icon | default; large text | Back; bantuan SnackBar |
| `/orders/:id/tracking` | Status card | Ikon status, label, pill fulfillment, waktu update, deskripsi | `surface-container-lowest`, `outline-variant`, `secondary-fixed`, `on-secondary-fixed`, `secondary`, `error-container`, `on-error-container` | icon | confirmed; cooking; delivering; completed; cancelled; large text | Scroll |
| `/orders/:id/tracking` | Timeline | `AppOrderStatusTimeline` | `primary`, `primary-container`, `on-primary-container`, `primary-fixed`, `surface-container-highest`, `on-surface-variant`, `outline-variant` | icon | pickup; delivery; done; active; upcoming; vertical fallback | Scroll |
| `/orders/:id/tracking` | Rincian belanja | Header, payment badge, tanggal | `surface-container-lowest`, `outline-variant`, `secondary-fixed`, `on-secondary-fixed`, `surface-container` | icon | paid; unpaid; cancelled; large text | Scroll |
| `/orders/:id/tracking` | Item | `OrderItemRow` sama dengan riwayat: thumbnail 56 kanan + spice overlay, nama + qty, opsi, catatan, harga rata bawah | `surface-container-low`, `primary`, `on-surface-variant` | remote 56 | 1–n item; cancelled; large text | Scroll |
| `/orders/:id/tracking` | Biaya | Subtotal, ongkir/layanan, catatan, total | `surface-container-low`, `primary`, `on-surface-variant` | none | fee 0; fee > 0; cancelled; large text | Scroll |
| `/orders/:id/tracking` | Aksi | `AppButton` primary + neutral | `primary`, `on-primary`, `surface-container-low`, `on-surface` | icon | aktif; selesai; batal; pressed; disabled tidak dipakai | Refresh; bantuan; pesan lagi |
| `/orders/:id/tracking` | Not found | `AppEmptyState` | `surface-container`, `primary` | icon | ID tidak ditemukan | Kembali ke Pesanan |

Tidak ada state loading/error async karena data mock in-memory.

---

## 5. Component map (Gate 4)

| Komponen desain | Widget existing | Aksi | Path | Alasan |
| --- | --- | --- | --- | --- |
| Halaman Detail Pesanan | — | `create` | `lib/features/orders/presentation/pages/order_detail_page.dart` | Route sebelumnya placeholder |
| Status card | — | `create` | `lib/features/orders/presentation/widgets/order_detail_status_card.dart` | Menggabungkan status, fulfillment, waktu, deskripsi, timeline |
| Timeline status | — | `create` | `lib/shared/widgets/app_order_status_timeline.dart` | Komponen desain bernama; dipakai Detail Pesanan; tercatat di registry |
| Rincian belanja | — | `create` | `lib/features/orders/presentation/widgets/order_detail_summary_card.dart` | Header, semua item, dan bill dalam satu card |
| Item detail | `OrderItemRow` | `reuse` + `extend` | `lib/features/orders/presentation/widgets/order_item_row.dart` | Layout sama dengan kartu riwayat; harga rata bawah; `dimmedPrice` untuk pesanan batal |
| Aksi status | — | `create` | `lib/features/orders/presentation/widgets/order_detail_actions.dart` | Aksi berbeda per status |
| CTA | `AppButton` | `reuse` | `lib/core/ui/app_button.dart` | Primary/neutral, hit target 48 |
| Badge pembayaran/metode | `AppBadge` | `reuse` | `lib/core/ui/app_badge.dart` | Pill tone + ikon |
| Tag pedas | `AppSpiceTag` | `reuse` | `lib/shared/widgets/app_spice_tag.dart` | Konsisten dengan cart/orders |
| Thumbnail | `AppNetworkImage` | `reuse` | `lib/core/ui/app_network_image.dart` | Loading/error/fallback + semantics |
| Empty state | `AppEmptyState` | `reuse` | `lib/shared/widgets/app_empty_state.dart` | Not found |
| Harga | `formatRupiah` | `reuse` | `lib/core/utils/rupiah.dart` | Format konsisten |
| Relasi pesanan | `ordersProvider` | `extend` | `lib/features/orders/presentation/providers/orders_provider.dart` | Tambah `orderByIdProvider` |
| Data pesanan | `OrderRecord` | `extend` | `lib/features/orders/presentation/models/order_record.dart` | Tambah `statusUpdatedLabel`, `subtotal`, `fee` |
| Aksi keranjang | `CartController.addItem` | `compose` | `lib/features/orders/presentation/order_actions.dart` | Helper `addOrderItemsToCart` dipakai daftar + detail |
| Route | `PlaceholderScreen` | `edit` | `lib/app/router/app_router.dart` | `/orders/:id/tracking` memakai `OrderDetailPage` |

Tidak ada dependency baru.

---

## 6. State & interaksi

| State | Trigger | Perilaku | Widget |
| --- | --- | --- | --- |
| Confirmed/pickup | Buka pesanan `SLK-20241028-092` | Timeline langkah 1 aktif; `Siap Diambil` sebagai langkah 3 | `OrderDetailStatusCard` |
| Cooking/delivery | Buka `SLK-20241028-091` | Timeline langkah 1–2 selesai/aktif; `Diantar` langkah 3 | `OrderDetailStatusCard` |
| Completed | Buka riwayat selesai | Semua langkah selesai; aksi `Pesan Lagi` | `OrderDetailStatusCard`, `OrderDetailActions` |
| Cancelled | Buka riwayat batal | Tanpa timeline; blok alasan batal; total `on-surface-variant` | `OrderDetailStatusCard`, `OrderDetailSummaryCard` |
| Fee 0 | Subtotal = total | Baris biaya disembunyikan | `OrderDetailSummaryCard` |
| Fee > 0 | Total > subtotal | Baris `Ongkir & Biaya Layanan`/`Biaya Layanan & Kemasan` tampil | `OrderDetailSummaryCard` |
| Refresh | Tap `Perbarui Status` | SnackBar `Status pesanan sudah diperbarui.`; state tidak diubah | `OrderDetailActions` |
| Pesan Lagi | Tap pada selesai/batal | Seluruh item masuk cart lalu buka `/cart` | `OrderDetailActions`, `addOrderItemsToCart` |
| Bantuan | Tap ikon/tombol bantuan | SnackBar `Pusat bantuan belum tersedia di prototype.` | App bar, aksi |
| Not found | ID tidak ada | `AppEmptyState` + `Kembali ke Pesanan` | `OrderDetailPage` |
| Back | Tap back | `pop`; fallback `go('/orders')` | App bar |
| Large text | Scale >1.3 | Timeline vertikal; header/metadata menumpuk | timeline, cards |
| Landscape | Lebar besar | Konten maksimal 600 dan center; tetap scroll | `OrderDetailPage` |
| Image loading/error | Gambar remote | Placeholder/fallback `AppNetworkImage` | `OrderItemRow` |

---

## 7. Data & mock

- Sumber: `orders_mock.dart` (`// MOCK ONLY — hapus saat backend tersedia.`).
- `OrderRecord` snapshot: `id`, `createdAt`, `dateLabel`, `status`,
  `fulfillment`, `items`, `total`, `paymentLabel`, `statusUpdatedLabel`,
  `note`, `cancelReason`, `isPaid`.
- `statusUpdatedLabel` hanya label jam siap tampil (mis. `13:12`), bukan
  timestamp backend.
- `subtotal` dihitung dari `OrderItem.lineTotal`; `fee` = `total - subtotal`
  dan tidak pernah negatif. Tidak ada perubahan nominal mock.
- Label biaya: `Ongkir & Biaya Layanan` untuk delivery, `Biaya Layanan &
  Kemasan` untuk pickup.
- UI state: `orderByIdProvider` (`Provider.autoDispose.family`) membaca
  `ordersProvider`; `null` memicu state not found.
- `Pesan Lagi` memakai `CatalogRepository` + `CartRepository.addItem`; tidak membuat
  pesanan baru.
- Data saat ini: mock in-memory; migrasi pesanan ke Supabase pada M5
  (`docs/tasks/backend/README.md`).
- Gambar: `RemoteImages.dish(imageSeed, width: 200, height: 200)` via
  `AppNetworkImage`; tidak memakai URL Stitch/Figma.

---

## 8. Copy

| Lokasi | Copy |
| --- | --- |
| App bar | `Detail Pesanan`, `#${order.id}`, tooltip `Kembali`, `Bantuan pesanan` |
| Status | `Dikonfirmasi`, `Sedang Dimasak`, `Dalam Pengiriman`, `Pesanan Selesai`, `Dibatalkan` |
| Metode | `Delivery`, `Pick Up` |
| Waktu | `Diperbarui {statusUpdatedLabel}` |
| Deskripsi | `Pesanan dikonfirmasi warung & masuk antrean dapur.`, `Warung sedang memasak pesananmu. Mohon tunggu sebentar.`, `Pesanan sedang diantar kurir ke alamatmu.`, `Pesanan sudah selesai diambil. Terima kasih!`, `Pesanan sudah selesai diantar. Terima kasih!` |
| Timeline | `Dikonfirmasi`, `Dimasak`, `Siap Diambil`/`Diantar`, `Selesai` |
| Batal | `Alasan: {cancelReason}` |
| Ringkasan | `Rincian Belanja (${items.length} Menu)`, `#${order.id}` |
| Item | `${quantity}x`, `Tingkat Kepedasan: {nilai}`, `Topping: {nilai}`, `Suhu: {nilai}`, `Kuah: {nilai}` |
| Biaya | `Subtotal Menu (${items.length} item)`, `Ongkir & Biaya Layanan`, `Biaya Layanan & Kemasan`, `Total Pembayaran` |
| Aksi | `Perbarui Status`, `Pesan Lagi`, `Butuh Bantuan? Hubungi CS` |
| SnackBar | `Status pesanan sudah diperbarui.`, `Pusat bantuan belum tersedia di prototype.` |
| Not found | `Pesanan tidak ditemukan`, `Pesanan ini tidak tersedia atau sudah dihapus.`, `Kembali ke Pesanan` |

---

## 9. A11y & responsive

- [x] Semantics: status dibawa ikon + teks, bukan warna saja; langkah timeline
      punya label state; gambar punya `semanticLabel`; ikon dekoratif
      `ExcludeSemantics`.
- [x] Touch target minimal 48; `AppButton` memakai tap target padded; ikon app
      bar 48.
- [ ] Text scale 1.0–2.0 tanpa clipping; timeline vertikal pada skala besar.
- [ ] Lebar 320–430 dp aman; konten maksimal 600 dan center.
- [ ] Landscape phone aman dan tetap scroll.
- [x] Kontras aman; tidak ada putih di `secondary-container`.
- [x] `SafeArea`; list scroll; tidak ada keyboard di halaman ini.
- [x] Gambar remote punya loading/error/fallback `AppNetworkImage`.
- [ ] Uji TalkBack/VoiceOver di perangkat.

---

## 10. Acceptance

- [x] App bar, status card, timeline, ringkasan, dan aksi tampil.
- [x] Semua item tampil; pesanan 5 menu tidak terpotong 3 + N.
- [x] Timeline pickup/delivery sesuai metode dan status.
- [x] Status selesai menampilkan semua langkah selesai; batal tanpa timeline.
- [x] Subtotal + biaya = total; biaya 0 tidak menampilkan baris kosong.
- [x] `Perbarui Status` memberi feedback; `Pesan Lagi` membuka keranjang.
- [x] ID tidak ditemukan menampilkan empty state + kembali.
- [x] Data masih mock; migrasi ke Supabase pada M5.
- [ ] Layout 320–430, text scale 2.0, dan landscape aman.
- [ ] Visual akhir dan e2e di HP fisik (pengguna).

---

## 11. Verifikasi

| Pemeriksaan | Hasil |
| --- | --- |
| `dart format` file berubah | Lulus (0 changed pada semua file yang disentuh) |
| `flutter analyze` | `No issues found!` |
| `flutter test` | Suite lulus (110 test); belum ada test khusus halaman (follow-up) |
| `flutter run -d <device-id>` | Diserahkan ke pengguna (e2e) |
| Layout 320/390/430 | Mengikuti pola existing; belum dijalankan |
| Text scale 2.0 / landscape | Mengikuti pola existing; belum dijalankan |
| Gambar remote / fallback | `AppNetworkImage`; visual pengguna |
| Not found | Implementasi empty state; belum dijalankan |

---

## 12. Catatan & keputusan

1. **Judul halaman** — screen Stitch berjudul `Status Pesanan & Pelacakan Live`,
   tetapi header dan entry point memakai `Detail Pesanan`; halaman mengikuti
   `Detail Pesanan`.
2. **Satu halaman** — detail dan tracking digabung; tidak ada layar tracking
   terpisah.
3. **Timeline per fulfillment** — pickup memakai `Siap Diambil`, delivery
   memakai `Diantar`.
4. **Batal tanpa timeline** — status batal menampilkan alasan, bukan progres.
5. **Biaya diturunkan** — mock tidak menyimpan rincian biaya; `fee` dihitung
   dari selisih total dan subtotal agar nominal lama tidak berubah.
6. **Semua item** — halaman detail menampilkan seluruh item; batas 3 + N hanya
   berlaku di card daftar. Layout item memakai `OrderItemRow` yang sama dengan
   kartu riwayat: thumbnail 56 kanan, qty sejajar nama, opsi, catatan italic,
   harga rata bawah kolom teks; `dimmedPrice` untuk pesanan batal.
   `OrderDetailItemRow` tidak dipakai lagi.
7. **Aksi inline** — tombol berada di akhir konten mengikuti Stitch, bukan
   sticky CTA bawah.
8. **Tanpa batalkan di detail** — aksi destruktif tetap di daftar Pesanan agar
   tidak duplikasi dialog/state.
9. **Pesan Lagi** — memakai helper yang sama dengan daftar Pesanan; item masuk
   cart dan halaman berpindah ke `/cart`.
10. **Not found** — route dapat dibuka langsung; ID yang tidak ada tidak
    dianggap error backend.
11. **Test shared widget** — `AppOrderStatusTimeline` belum punya test/preview
    karena pengguna meminta tanpa test code; dicatat sebagai follow-up.
12. **Follow-up** — live tracking/kurir, verifikasi TalkBack, dan e2e pengguna.
