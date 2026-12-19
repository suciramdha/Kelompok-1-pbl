import '../../domain/entities/order_address_snapshot.dart';
import '../../domain/entities/order_status_change.dart';
import '../../domain/entities/payment_attempt.dart';
import '../../domain/entities/placed_order.dart';
import '../../domain/entities/placed_order_item.dart';

class PlacedOrderDto {
  const PlacedOrderDto(this._row);

  final Map<String, dynamic> _row;

  PlacedOrder toEntity() {
    final items = [
      for (final row in _rows(_row['order_items']))
        PlacedOrderItemDto(row).toEntity(),
    ]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final payments = [
      for (final row in _rows(_row['payments']))
        PaymentAttemptDto(row).toEntity(),
    ]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final history = [
      for (final row in _rows(_row['order_status_history']))
        OrderStatusChangeDto(row).toEntity(),
    ]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final customerProfile = _row['profiles'] is Map
        ? (_row['profiles'] as Map).cast<String, dynamic>()
        : null;

    return PlacedOrder(
      id: _row['id'] as String,
      orderNumber: _row['order_number'] as String,
      status: _row['status'] as String,
      paymentStatus: _row['payment_status'] as String,
      paymentMethod: _row['payment_method'] as String,
      fulfillment: _row['fulfillment'] as String,
      note: _row['note'] as String?,
      customerName: customerProfile?['full_name'] as String?,
      customerPhone: customerProfile?['phone'] as String?,
      subtotal: _row['subtotal'] as int,
      deliveryFee: _row['delivery_fee'] as int,
      serviceFee: _row['service_fee'] as int,
      total: _row['total'] as int,
      createdAt: DateTime.parse(_row['created_at'] as String),
      updatedAt: DateTime.parse(_row['updated_at'] as String),
      items: items,
      address: _address(_row['order_addresses']),
      payments: payments,
      statusHistory: history,
    );
  }

  OrderAddressSnapshot? _address(Object? value) {
    if (value is! Map) return null;
    final row = value.cast<String, dynamic>();
    return OrderAddressSnapshot(
      recipientName: row['recipient_name'] as String,
      phone: row['phone'] as String?,
      addressLine: row['address_line'] as String,
      detail: row['detail'] as String?,
      note: row['note'] as String?,
      latitude: (row['latitude'] as num?)?.toDouble(),
      longitude: (row['longitude'] as num?)?.toDouble(),
    );
  }
}

class PlacedOrderItemDto {
  const PlacedOrderItemDto(this._row);

  final Map<String, dynamic> _row;

  PlacedOrderItem toEntity() {
    final menu = _row['menus'] is Map
        ? (_row['menus'] as Map).cast<String, dynamic>()
        : null;
    return PlacedOrderItem(
      id: _row['id'] as String,
      menuId: _row['menu_id'] as String?,
      nameSnapshot: _row['name_snapshot'] as String,
      unitPriceSnapshot: _row['unit_price_snapshot'] as int,
      quantity: _row['quantity'] as int,
      note: _row['note'] as String?,
      isCustomize: _row['is_customize'] as bool? ?? false,
      lineTotal: _row['line_total'] as int,
      createdAt: DateTime.parse(_row['created_at'] as String),
      menuSlug: menu?['slug'] as String?,
      menuImageUrl: menu?['image_url'] as String?,
      options: [
        for (final row in _rows(_row['order_item_options']))
          PlacedOrderItemOptionDto(row).toEntity(),
      ],
    );
  }
}

class PlacedOrderItemOptionDto {
  const PlacedOrderItemOptionDto(this._row);

  final Map<String, dynamic> _row;

  PlacedOrderItemOption toEntity() {
    return PlacedOrderItemOption(
      id: _row['id'] as String,
      groupLabelSnapshot: _row['group_label_snapshot'] as String,
      optionLabelSnapshot: _row['option_label_snapshot'] as String,
      priceDeltaSnapshot: _row['price_delta_snapshot'] as int,
      quantity: _row['quantity'] as int,
    );
  }
}

class PaymentAttemptDto {
  const PaymentAttemptDto(this._row);

  final Map<String, dynamic> _row;

  PaymentAttempt toEntity() {
    return PaymentAttempt(
      id: _row['id'] as String,
      method: _row['method'] as String,
      status: _row['status'] as String,
      amount: _row['amount'] as int,
      confirmedBy: _row['confirmed_by'] as String?,
      confirmedAt: _row['confirmed_at'] == null
          ? null
          : DateTime.parse(_row['confirmed_at'] as String),
      createdAt: DateTime.parse(_row['created_at'] as String),
      cashTendered: _row['cash_tendered'] as int?,
      cashChange: _row['cash_change'] as int?,
    );
  }
}

class OrderStatusChangeDto {
  const OrderStatusChangeDto(this._row);

  final Map<String, dynamic> _row;

  OrderStatusChange toEntity() {
    return OrderStatusChange(
      id: _row['id'] as String,
      fromStatus: _row['from_status'] as String?,
      toStatus: _row['to_status'] as String,
      changedBy: _row['changed_by'] as String?,
      createdAt: DateTime.parse(_row['created_at'] as String),
    );
  }
}

List<Map<String, dynamic>> _rows(Object? value) {
  if (value is! List) return const [];
  return [
    for (final entry in value)
      if (entry is Map) entry.cast<String, dynamic>(),
  ];
}
