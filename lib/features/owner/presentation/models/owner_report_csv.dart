import 'dart:convert';
import 'dart:typed_data';

import '../../../../core/utils/wib_time.dart';
import '../../../orders/domain/entities/placed_order.dart';
import 'owner_stats.dart';

/// Generator CSV laporan owner untuk Excel Indonesia.
///
/// Satu baris per pesanan, pemisah titik koma, BOM UTF-8, dan angka uang
/// murni. Alamat, telepon, email, dan koordinat pelanggan sengaja tidak
/// pernah dimasukkan ke laporan penjualan ini.
class OwnerReportCsv {
  const OwnerReportCsv({required this.fileName, required this.bytes});

  final String fileName;
  final Uint8List bytes;
}

/// Hasil export yang bisa dibedakan UI: web benar-benar mengunduh file,
/// Android menyelesaikan share sheet, atau owner membatalkan share sheet.
enum OwnerReportCsvExportResult { downloaded, shared, dismissed }

const ownerReportCsvHeaders = <String>[
  'Tanggal',
  'Jam WIB',
  'Nomor Pesanan',
  'Nama Pelanggan',
  'Tipe',
  'Pembayaran',
  'Status Bayar',
  'Status Pesanan',
  'Subtotal',
  'Ongkir',
  'Biaya Layanan',
  'Total',
  'Ringkasan Item',
];

OwnerReportCsv buildOwnerReportCsv({
  required List<PlacedOrder> orders,
  required OwnerReportPeriod period,
  DateTime? now,
}) {
  final rows = <List<String>>[
    ownerReportCsvHeaders,
    for (final order in orders) _orderRow(order),
  ];
  final content = StringBuffer('\uFEFF');
  for (final row in rows) {
    content
      ..write(row.map(_escapeCsvField).join(';'))
      ..write('\r\n');
  }
  return OwnerReportCsv(
    fileName: ownerReportCsvFileName(period: period, now: now),
    bytes: Uint8List.fromList(utf8.encode(content.toString())),
  );
}

String ownerReportCsvFileName({
  required OwnerReportPeriod period,
  DateTime? now,
}) {
  final range = period.range(now ?? DateTime.now());
  final start = _dateOnly(range.start);
  final end = _dateOnly(range.end.subtract(const Duration(days: 1)));
  final suffix = start == end ? start : '$start-sampai-$end';
  return 'laporan-lokuak-$suffix.csv';
}

List<String> _orderRow(PlacedOrder order) {
  final wib = toWib(order.createdAt);
  return [
    _dateOnly(wib),
    '${_two(wib.hour)}:${_two(wib.minute)}:${_two(wib.second)}',
    order.orderNumber,
    order.customerName?.trim() ?? '',
    order.fulfillment == 'delivery' ? 'Delivery' : 'Pickup',
    switch (order.paymentMethod) {
      'qris' => 'QRIS',
      'cash' => 'Tunai',
      _ => order.paymentMethod,
    },
    switch (order.paymentStatus) {
      'paid' => 'Lunas',
      'waiting_confirmation' => 'Menunggu Konfirmasi',
      'unpaid' => 'Belum Bayar',
      'refunded' => 'Dikembalikan',
      _ => order.paymentStatus,
    },
    switch (order.status) {
      'pending' => 'Baru',
      'confirmed' => 'Menunggu Dimasak',
      'cooking' => 'Dimasak',
      'ready' => 'Siap Ambil',
      'delivering' => 'Diantar',
      'completed' => 'Selesai',
      'cancelled' => 'Dibatalkan',
      _ => order.status,
    },
    '${order.subtotal}',
    '${order.deliveryFee}',
    '${order.serviceFee}',
    '${order.total}',
    _itemSummary(order),
  ];
}

String _itemSummary(PlacedOrder order) {
  return order.items
      .map((item) {
        final options = item.options
            .map(
              (option) => option.quantity > 1
                  ? '${option.optionLabelSnapshot} x${option.quantity}'
                  : option.optionLabelSnapshot,
            )
            .join(', ');
        final base = '${item.nameSnapshot} x${item.quantity}';
        return options.isEmpty ? base : '$base ($options)';
      })
      .join('; ');
}

String _escapeCsvField(String value) {
  if (!value.contains(';') &&
      !value.contains('"') &&
      !value.contains('\n') &&
      !value.contains('\r')) {
    return value;
  }
  return '"${value.replaceAll('"', '""')}"';
}

String _dateOnly(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-${_two(value.month)}-${_two(value.day)}';

String _two(int value) => value.toString().padLeft(2, '0');
