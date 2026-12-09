/// Item yang dikirim ke RPC `create_order`; harga tidak pernah ikut.
class OrderItemSelection {
  const OrderItemSelection({
    required this.menuId,
    required this.quantity,
    this.note,
    this.options = const <OrderOptionSelection>[],
  });

  final String menuId;
  final int quantity;
  final String? note;
  final List<OrderOptionSelection> options;
}

class OrderOptionSelection {
  const OrderOptionSelection({required this.optionId, this.quantity = 1});

  final String optionId;
  final int quantity;

  @override
  bool operator ==(Object other) {
    return other is OrderOptionSelection &&
        other.optionId == optionId &&
        other.quantity == quantity;
  }

  @override
  int get hashCode => Object.hash(optionId, quantity);
}
