import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/repositories/supabase_order_repository.dart';
import '../../domain/entities/placed_order.dart';
import '../../domain/entities/placed_order_item.dart';
import '../../domain/repositories/order_repository.dart';
import '../models/order_record.dart';

final orderRepositoryProvider = Provider<OrderRepository>(
  (ref) => SupabaseOrderRepository(),
);

class OrdersNotifier extends AsyncNotifier<List<OrderRecord>> {
  OrderRepository get _repository => ref.read(orderRepositoryProvider);

  @override
  Future<List<OrderRecord>> build() async {
    final session = ref.watch(sessionProvider);
    if (session == null) return const <OrderRecord>[];
    return _fetch();
  }

  Future<List<OrderRecord>> _fetch() async {
    final orders = await _repository.listOrders();
    return [for (final order in orders) _toRecord(order)];
  }

  /// Muat ulang daftar dari server (fallback bila stream tidak sampai).
  Future<void> refresh() async {
    try {
      state = AsyncData(await _fetch());
    } catch (_) {
      // Gagal memuat ulang tidak mengosongkan daftar yang sudah tampil.
    }
  }

  /// Membatalkan pesanan lewat RPC; hanya berlaku saat status `confirmed`.
  Future<void> cancelOrder(OrderRecord order) async {
    if (!order.canCancel) return;
    await _repository.cancelOrder(order.backendId);
    await refresh();
  }
}

final ordersProvider = AsyncNotifierProvider<OrdersNotifier, List<OrderRecord>>(
  OrdersNotifier.new,
);

/// Dipakai bottom nav agar badge mengikuti jumlah pesanan aktif.
final activeOrdersCountProvider = Provider<int>((ref) {
  final orders = ref.watch(ordersProvider).value ?? const <OrderRecord>[];
  return orders.where((order) => order.isActive).length;
});

Future<String> _resolveBackendId(
  OrderRepository repository,
  String orderNumber,
) async {
  final orders = await repository.listOrders();
  for (final order in orders) {
    if (order.orderNumber == orderNumber) return order.id;
  }
  throw const NotFound();
}

/// Detail domain live per nomor pesanan; dipakai layar pembayaran QRIS.
final placedOrderDetailProvider = StreamProvider.autoDispose
    .family<PlacedOrder, String>((ref, orderNumber) async* {
      final repository = ref.watch(orderRepositoryProvider);
      final backendId = await _resolveBackendId(repository, orderNumber);
      yield* repository.watchOrder(backendId);
    });

/// Detail pesanan live per nomor pesanan (`SLK-...`) untuk halaman Detail.
final orderDetailProvider = StreamProvider.autoDispose
    .family<OrderRecord, String>((ref, orderNumber) async* {
      final repository = ref.watch(orderRepositoryProvider);
      final backendId = await _resolveBackendId(repository, orderNumber);
      yield* repository.watchOrder(backendId).map(_toRecord);
    });

OrderRecord _toRecord(PlacedOrder order) {
  return OrderRecord(
    id: order.orderNumber,
    backendId: order.id,
    createdAt: order.createdAt,
    dateLabel: _dateLabel(order.createdAt),
    status: _statusOf(order.status),
    fulfillment: order.fulfillment == 'delivery'
        ? OrderFulfillment.delivery
        : OrderFulfillment.pickup,
    items: [for (final item in order.items) _toItem(item)],
    total: order.total,
    paymentLabel: _paymentLabel(order.paymentMethod, order.paymentStatus),
    paymentStatus: order.paymentStatus,
    statusUpdatedLabel: _timeLabel(
      order.statusHistory.isEmpty
          ? order.updatedAt
          : order.statusHistory.last.createdAt,
    ),
    note: order.note,
    cancelReason: _cancelReason(order),
    isPaid: order.isPaid || order.paymentStatus == 'refunded',
    subtotalSnapshot: order.subtotal,
    deliveryFee: order.deliveryFee,
    serviceFee: order.serviceFee,
    deliveryAddress: order.address == null
        ? null
        : OrderDeliveryAddress(
            recipientName: order.address!.recipientName,
            addressLine: order.address!.addressLine,
            phone: order.address!.phone,
            detail: order.address!.detail,
            note: order.address!.note,
          ),
  );
}

OrderItem _toItem(PlacedOrderItem item) {
  return OrderItem(
    menuId: item.menuSlug ?? item.menuId ?? '',
    name: item.nameSnapshot,
    imageSeed: item.menuSlug ?? item.menuId ?? item.nameSnapshot,
    unitPrice: item.unitPriceSnapshot,
    quantity: item.quantity,
    optionLines: _optionLines(item),
    note: item.note,
    spiceLevel: _spiceLevel(item),
    isCustomize: item.isCustomize,
    snapshotLineTotal: item.lineTotal,
  );
}

List<OrderOptionLine> _optionLines(PlacedOrderItem item) {
  final lines = <OrderOptionLine>[];
  for (final option in item.options) {
    final value = option.quantity > 1
        ? '${option.optionLabelSnapshot} (${option.quantity})'
        : option.optionLabelSnapshot;
    if (lines.isNotEmpty && lines.last.label == option.groupLabelSnapshot) {
      final previous = lines.removeLast();
      lines.add(
        OrderOptionLine(
          label: previous.label,
          values: [...previous.values, value],
        ),
      );
    } else {
      lines.add(
        OrderOptionLine(label: option.groupLabelSnapshot, values: [value]),
      );
    }
  }
  return lines;
}

int? _spiceLevel(PlacedOrderItem item) {
  for (final option in item.options) {
    if (option.groupLabelSnapshot != 'Tingkat Kepedasan') continue;
    final match = RegExp(r'\d+').firstMatch(option.optionLabelSnapshot);
    final level = match == null ? null : int.tryParse(match.group(0)!);
    if (level != null) return level;
  }
  return null;
}

OrderStatus _statusOf(String status) {
  return switch (status) {
    'cooking' => OrderStatus.cooking,
    'ready' => OrderStatus.ready,
    'delivering' => OrderStatus.delivering,
    'completed' => OrderStatus.completed,
    'cancelled' => OrderStatus.cancelled,
    _ => OrderStatus.confirmed,
  };
}

String _paymentLabel(String method, String paymentStatus) {
  final base = method == 'qris' ? 'QRIS' : 'Tunai / COD';
  return switch (paymentStatus) {
    'paid' => '$base • Lunas',
    'refunded' => '$base • Dikembalikan',
    'waiting_confirmation' =>
      method == 'qris' ? 'QRIS • Menunggu Konfirmasi' : base,
    _ => method == 'qris' ? 'QRIS • Belum Dibayar' : base,
  };
}

String? _cancelReason(PlacedOrder order) {
  if (order.status != 'cancelled' || order.statusHistory.isEmpty) return null;
  return order.statusHistory.last.changedBy == null
      ? null
      : 'Dibatalkan oleh pembeli';
}

const _monthLabels = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

DateTime _wib(DateTime value) => value.toUtc().add(const Duration(hours: 7));

String _dateLabel(DateTime value) {
  final wib = _wib(value);
  final day = wib.day.toString().padLeft(2, '0');
  final month = _monthLabels[wib.month - 1];
  final hour = wib.hour.toString().padLeft(2, '0');
  final minute = wib.minute.toString().padLeft(2, '0');
  return '$day $month ${wib.year} • $hour:$minute WIB';
}

String _timeLabel(DateTime value) {
  final wib = _wib(value);
  final hour = wib.hour.toString().padLeft(2, '0');
  final minute = wib.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}
