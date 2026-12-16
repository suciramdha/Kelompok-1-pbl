/// Status pesanan yang ditampilkan ke pengguna.
enum OrderStatus { confirmed, cooking, ready, delivering, completed, cancelled }

extension OrderStatusX on OrderStatus {
  bool get isActive => switch (this) {
    OrderStatus.confirmed ||
    OrderStatus.cooking ||
    OrderStatus.ready ||
    OrderStatus.delivering => true,
    OrderStatus.completed || OrderStatus.cancelled => false,
  };

  /// Pembatalan langsung hanya untuk pesanan yang belum mulai dimasak.
  bool get canCancel => this == OrderStatus.confirmed;

  String get label => switch (this) {
    OrderStatus.confirmed => 'Dikonfirmasi',
    OrderStatus.cooking => 'Sedang Dimasak',
    OrderStatus.ready => 'Siap Diambil',
    OrderStatus.delivering => 'Dalam Pengiriman',
    OrderStatus.completed => 'Pesanan Selesai',
    OrderStatus.cancelled => 'Dibatalkan',
  };
}

enum OrderFulfillment { delivery, pickup }

extension OrderFulfillmentX on OrderFulfillment {
  String get label => switch (this) {
    OrderFulfillment.delivery => 'Delivery',
    OrderFulfillment.pickup => 'Pick Up',
  };
}

/// Satu baris pilihan pada item pesanan, mis. `Tingkat Kepedasan: Lvl 2`.
class OrderOptionLine {
  const OrderOptionLine({required this.label, required this.values});

  final String label;
  final List<String> values;

  String get valueText => values.join(' + ');
}

/// Snapshot satu menu pada pesanan. Tidak bisa diedit dari riwayat.
class OrderItem {
  const OrderItem({
    required this.menuId,
    required this.name,
    required this.imageSeed,
    required this.unitPrice,
    this.quantity = 1,
    this.optionLines = const <OrderOptionLine>[],
    this.note,
    this.spiceLevel,
    this.isCustomize = false,
    this.snapshotLineTotal,
  });

  final String menuId;
  final String name;
  final String imageSeed;
  final int unitPrice;
  final int quantity;
  final List<OrderOptionLine> optionLines;
  final String? note;
  final int? spiceLevel;
  final bool isCustomize;

  /// Total baris dari snapshot DB (termasuk delta opsi); null berarti hitung lokal.
  final int? snapshotLineTotal;

  int get lineTotal => snapshotLineTotal ?? unitPrice * quantity;
}

/// Snapshot alamat pengantaran saat checkout, bukan alamat tersimpan kini.
class OrderDeliveryAddress {
  const OrderDeliveryAddress({
    required this.recipientName,
    required this.addressLine,
    this.phone,
    this.detail,
    this.note,
  });

  final String recipientName;
  final String addressLine;
  final String? phone;
  final String? detail;
  final String? note;
}

/// Satu pesanan = satu snapshot keranjang saat checkout.
class OrderRecord {
  const OrderRecord({
    required this.id,
    required this.createdAt,
    required this.dateLabel,
    required this.status,
    required this.fulfillment,
    required this.items,
    required this.total,
    required this.paymentLabel,
    this.statusUpdatedLabel,
    this.note,
    this.cancelReason,
    this.isPaid = false,
    this.backendId = '',
    this.paymentStatus = '',
    this.subtotalSnapshot,
    this.deliveryFee = 0,
    this.serviceFee = 0,
    this.deliveryAddress,
  });

  final String id;
  final DateTime createdAt;

  /// Label tanggal siap tampil; menghindari dependency `intl` di prototype.
  final String dateLabel;
  final OrderStatus status;
  final OrderFulfillment fulfillment;
  final List<OrderItem> items;
  final int total;
  final String paymentLabel;

  /// Label jam update status siap tampil (mock), mis. `13:12`.
  final String? statusUpdatedLabel;
  final String? note;
  final String? cancelReason;
  final bool isPaid;

  /// UUID baris `orders` untuk RPC; kosong pada data mock/test lama.
  final String backendId;

  /// `unpaid`, `waiting_confirmation`, `paid`, atau `refunded`; kosong pada mock lama.
  final String paymentStatus;

  /// Nominal server saat checkout; `null` atau nol pada fixture lama.
  final int? subtotalSnapshot;
  final int deliveryFee;
  final int serviceFee;
  final OrderDeliveryAddress? deliveryAddress;

  bool get isActive => status.isActive;
  bool get canCancel => status.canCancel;

  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);

  /// Subtotal server, atau jumlah snapshot item pada fixture lama.
  int get subtotal =>
      subtotalSnapshot ?? items.fold(0, (sum, item) => sum + item.lineTotal);

  /// Selisih total terhadap subtotal (ongkir/layanan) pada mock.
  int get fee {
    final value = total - subtotal;
    return value < 0 ? 0 : value;
  }

  /// Maksimal tiga baris tampil di card; sisanya lewat Detail Pesanan.
  List<OrderItem> get visibleItems =>
      items.length <= 3 ? items : items.take(3).toList(growable: false);

  int get hiddenItemCount => items.length <= 3 ? 0 : items.length - 3;

  OrderRecord copyWith({
    OrderStatus? status,
    String? cancelReason,
    String? paymentLabel,
    String? statusUpdatedLabel,
  }) {
    return OrderRecord(
      id: id,
      createdAt: createdAt,
      dateLabel: dateLabel,
      status: status ?? this.status,
      fulfillment: fulfillment,
      items: items,
      total: total,
      paymentLabel: paymentLabel ?? this.paymentLabel,
      statusUpdatedLabel: statusUpdatedLabel ?? this.statusUpdatedLabel,
      note: note,
      cancelReason: cancelReason ?? this.cancelReason,
      isPaid: isPaid,
      backendId: backendId,
      paymentStatus: paymentStatus,
      subtotalSnapshot: subtotalSnapshot,
      deliveryFee: deliveryFee,
      serviceFee: serviceFee,
      deliveryAddress: deliveryAddress,
    );
  }
}
