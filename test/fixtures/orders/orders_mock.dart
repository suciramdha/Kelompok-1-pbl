// MOCK ONLY — fixture test; bukan sumber data aplikasi.
import 'package:lokuak/features/orders/presentation/models/order_record.dart';

/// Contoh pesanan aktif + riwayat. Nama menu mengikuti data Beranda.
final ordersMock = <OrderRecord>[
  OrderRecord(
    id: 'SLK-20241028-092',
    createdAt: DateTime(2024, 10, 28, 13, 12),
    dateLabel: '28 Okt 2024 • 13:12 WIB',
    status: OrderStatus.confirmed,
    fulfillment: OrderFulfillment.pickup,
    items: const [
      OrderItem(
        menuId: 'mie-rawit-hijau',
        name: 'Mie Rawit Hijau',
        imageSeed: 'mie-rawit-hijau',
        unitPrice: 15000,
        optionLines: [
          OrderOptionLine(label: 'Tingkat Kepedasan', values: ['Lvl 2']),
          OrderOptionLine(label: 'Topping', values: ['Pangsit Goreng Renyah']),
        ],
        spiceLevel: 2,
      ),
      OrderItem(
        menuId: 'nuget-crispy',
        name: 'Nuget Goreng',
        imageSeed: 'nuget-crispy',
        unitPrice: 10000,
      ),
      OrderItem(
        menuId: 'teh-es-jumbo',
        name: 'Teh Es',
        imageSeed: 'teh-es-jumbo',
        unitPrice: 5000,
      ),
      OrderItem(
        menuId: 'es-kosong',
        name: 'Es Kosong',
        imageSeed: 'es-kosong',
        unitPrice: 2000,
      ),
      OrderItem(
        menuId: 'teh-telur-padang',
        name: 'Teh Telur',
        imageSeed: 'teh-telur-padang',
        unitPrice: 10000,
      ),
    ],
    total: 42000,
    paymentLabel: 'Tunai / COD',
    statusUpdatedLabel: '13:12',
  ),
  OrderRecord(
    id: 'SLK-20241028-091',
    createdAt: DateTime(2024, 10, 28, 13, 5),
    dateLabel: '28 Okt 2024 • 13:05 WIB',
    status: OrderStatus.cooking,
    fulfillment: OrderFulfillment.delivery,
    items: const [
      OrderItem(
        menuId: 'seblak-prasmanan-komplit',
        name: 'Seblak Prasmanan',
        imageSeed: 'seblak-prasmanan',
        unitPrice: 28000,
        optionLines: [
          OrderOptionLine(label: 'Kuah', values: ['Kuah Nyemek Gurih']),
          OrderOptionLine(label: 'Tingkat Kepedasan', values: ['Lvl 2']),
          OrderOptionLine(label: 'Topping', values: ['9 topping pilihan']),
        ],
        spiceLevel: 2,
        isCustomize: true,
      ),
      OrderItem(
        menuId: 'nuget-crispy',
        name: 'Nuget Goreng',
        imageSeed: 'nuget-crispy',
        unitPrice: 10000,
      ),
      OrderItem(
        menuId: 'teh-es-jumbo',
        name: 'Teh Es',
        imageSeed: 'teh-es-jumbo',
        unitPrice: 5000,
      ),
    ],
    total: 48000,
    paymentLabel: 'QRIS • Lunas',
    statusUpdatedLabel: '13:18',
    note: 'Termasuk ongkir & layanan',
    isPaid: true,
  ),
  OrderRecord(
    id: 'SLK-20241026-044',
    createdAt: DateTime(2024, 10, 26, 19, 20),
    dateLabel: '26 Okt 2024 • 19:20 WIB',
    status: OrderStatus.completed,
    fulfillment: OrderFulfillment.pickup,
    items: const [
      OrderItem(
        menuId: 'mie-rawit-hijau',
        name: 'Mie Rawit Hijau',
        imageSeed: 'mie-rawit-hijau',
        unitPrice: 15000,
        optionLines: [
          OrderOptionLine(label: 'Tingkat Kepedasan', values: ['Lvl 2']),
          OrderOptionLine(label: 'Topping', values: ['Pangsit Goreng Renyah']),
        ],
        spiceLevel: 2,
      ),
      OrderItem(
        menuId: 'es-kosong',
        name: 'Es Kosong',
        imageSeed: 'es-kosong',
        unitPrice: 2000,
      ),
    ],
    total: 17000,
    paymentLabel: 'Tunai / COD',
    statusUpdatedLabel: '19:45',
  ),
  OrderRecord(
    id: 'SLK-20241022-108',
    createdAt: DateTime(2024, 10, 22, 12, 15),
    dateLabel: '22 Okt 2024 • 12:15 WIB',
    status: OrderStatus.completed,
    fulfillment: OrderFulfillment.delivery,
    items: const [
      OrderItem(
        menuId: 'nasi-ayam-penyet-korek',
        name: 'Nasi Ayam Penyet',
        imageSeed: 'nasi-ayam-penyet-korek',
        unitPrice: 18000,
      ),
      OrderItem(
        menuId: 'teh-telur-padang',
        name: 'Teh Telur',
        imageSeed: 'teh-telur-padang',
        unitPrice: 10000,
      ),
    ],
    total: 28000,
    paymentLabel: 'QRIS • Lunas',
    statusUpdatedLabel: '12:42',
    isPaid: true,
  ),
  OrderRecord(
    id: 'SLK-20241018-012',
    createdAt: DateTime(2024, 10, 18, 21, 5),
    dateLabel: '18 Okt 2024 • 21:05 WIB',
    status: OrderStatus.cancelled,
    fulfillment: OrderFulfillment.delivery,
    items: const [
      OrderItem(
        menuId: 'mie-jontor',
        name: 'Mie Jontor',
        imageSeed: 'mie-jontor',
        unitPrice: 12000,
        optionLines: [
          OrderOptionLine(label: 'Tingkat Kepedasan', values: ['Pedas Pol']),
        ],
      ),
    ],
    total: 12000,
    paymentLabel: 'DANA • Dikembalikan',
    statusUpdatedLabel: '21:10',
    cancelReason: 'Bahan topping habis',
    isPaid: true,
  ),
];
