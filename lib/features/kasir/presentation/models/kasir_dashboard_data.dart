import '../../../orders/domain/entities/placed_order.dart';

class KasirDashboardStats {
  const KasirDashboardStats({
    required this.omzetToday,
    required this.successfulNotes,
    required this.averageNote,
    required this.trendPercent,
    required this.newOrders,
    required this.unpaidNotes,
    required this.cookingOrders,
    required this.readyOrders,
    required this.completedOrders,
    required this.todayOrderCount,
  });

  final int omzetToday;
  final int successfulNotes;
  final int averageNote;
  final double? trendPercent;
  final int newOrders;
  final int unpaidNotes;
  final int cookingOrders;
  final int readyOrders;
  final int completedOrders;
  final int todayOrderCount;

  factory KasirDashboardStats.fromOrders(
    List<PlacedOrder> orders, {
    DateTime? now,
  }) {
    final reference = (now ?? DateTime.now()).toLocal();
    final today = _todayOrders(orders, reference);
    final successfulToday = [
      for (final order in today)
        if (order.paymentStatus == 'paid') order,
    ];
    final omzetToday = successfulToday.fold<int>(
      0,
      (sum, order) => sum + order.total,
    );
    final yesterday = DateTime(
      reference.year,
      reference.month,
      reference.day - 1,
    );
    final yesterdayOmzet = orders
        .where(
          (order) =>
              order.status != 'cancelled' &&
              order.paymentStatus == 'paid' &&
              _isSameDay(order.createdAt, yesterday),
        )
        .fold<int>(0, (sum, order) => sum + order.total);

    // completedOrders sejalan hero hari ini; cooking/ready tetap antrean aktif lintas hari.
    return KasirDashboardStats(
      omzetToday: omzetToday,
      successfulNotes: successfulToday.length,
      averageNote: successfulToday.isEmpty
          ? 0
          : omzetToday ~/ successfulToday.length,
      trendPercent: yesterdayOmzet == 0
          ? null
          : (omzetToday - yesterdayOmzet) / yesterdayOmzet * 100,
      newOrders: today.where((order) => order.status == 'confirmed').length,
      unpaidNotes: today
          .where(
            (order) =>
                order.paymentStatus == 'unpaid' ||
                order.paymentStatus == 'waiting_confirmation',
          )
          .length,
      cookingOrders: orders.where((order) => order.status == 'cooking').length,
      readyOrders: orders.where((order) => order.status == 'ready').length,
      completedOrders: today
          .where((order) => order.status == 'completed')
          .length,
      todayOrderCount: today.length,
    );
  }
}

class KasirDashboardData {
  const KasirDashboardData({
    required this.todayOrders,
    required this.stats,
    this.allOrders = const <PlacedOrder>[],
  });

  final List<PlacedOrder> todayOrders;
  final KasirDashboardStats stats;

  /// Seluruh pesanan terbaru dulu; papan hanya memakai [todayOrders].
  final List<PlacedOrder> allOrders;

  factory KasirDashboardData.fromOrders(
    List<PlacedOrder> orders, {
    DateTime? now,
  }) {
    final reference = (now ?? DateTime.now()).toLocal();
    final all = [...orders]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return KasirDashboardData(
      todayOrders: _todayOrders(orders, reference),
      allOrders: all,
      stats: KasirDashboardStats.fromOrders(orders, now: reference),
    );
  }
}

List<PlacedOrder> _todayOrders(List<PlacedOrder> orders, DateTime reference) {
  final today = [
    for (final order in orders)
      if (order.status != 'cancelled' && _isSameDay(order.createdAt, reference))
        order,
  ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return today;
}

bool _isSameDay(DateTime value, DateTime day) {
  final local = value.toLocal();
  return local.year == day.year &&
      local.month == day.month &&
      local.day == day.day;
}
