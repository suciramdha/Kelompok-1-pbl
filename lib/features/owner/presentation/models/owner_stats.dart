import '../../../../core/utils/wib_time.dart';
import '../../../orders/domain/entities/placed_order.dart';

enum OwnerReportPeriod {
  today('Hari ini'),
  yesterday('Kemarin'),
  last7Days('7 hari'),
  last30Days('30 hari');

  const OwnerReportPeriod(this.label);

  final String label;

  ({DateTime start, DateTime end}) range(DateTime now) {
    // Batas hari laporan mengikuti WIB, sama dengan label transaksinya.
    // Nilai start/end adalah jam dinding WIB yang disimpan sebagai UTC
    // agar bisa dibandingkan langsung dengan hasil toWib().
    final wib = toWib(now);
    final today = DateTime.utc(wib.year, wib.month, wib.day);
    return switch (this) {
      OwnerReportPeriod.today => (
        start: today,
        end: today.add(const Duration(days: 1)),
      ),
      OwnerReportPeriod.yesterday => (
        start: today.subtract(const Duration(days: 1)),
        end: today,
      ),
      OwnerReportPeriod.last7Days => (
        start: today.subtract(const Duration(days: 6)),
        end: today.add(const Duration(days: 1)),
      ),
      OwnerReportPeriod.last30Days => (
        start: today.subtract(const Duration(days: 29)),
        end: today.add(const Duration(days: 1)),
      ),
    };
  }
}

class OwnerBestSeller {
  const OwnerBestSeller({
    required this.name,
    required this.quantity,
    required this.value,
  });

  final String name;
  final int quantity;
  final int value;
}

class OwnerDailySales {
  const OwnerDailySales({required this.day, required this.omzetLunas});

  final DateTime day;
  final int omzetLunas;
}

/// Angka laporan owner dengan definisi yang sengaja dipisah.
///
/// Omzet hanya dari pesanan `paid` yang dibuat pada periode terpilih.
/// Pesanan dibuat/selesai/dibatalkan dihitung dari statusnya masing-masing.
class OwnerReportStats {
  const OwnerReportStats({
    required this.orders,
    required this.paidOrders,
    required this.omzetLunas,
    required this.createdCount,
    required this.completedCount,
    required this.cancelledCount,
    required this.unpaidCount,
    required this.waitingConfirmationCount,
    required this.pickupPaidCount,
    required this.deliveryPaidCount,
    required this.qrisPaidCount,
    required this.cashPaidCount,
    required this.subtotalLunas,
    required this.deliveryFeeLunas,
    required this.serviceFeeLunas,
    required this.bestSellers,
    required this.dailySales,
  });

  final List<PlacedOrder> orders;
  final List<PlacedOrder> paidOrders;
  final int omzetLunas;
  final int createdCount;
  final int completedCount;
  final int cancelledCount;
  final int unpaidCount;
  final int waitingConfirmationCount;
  final int pickupPaidCount;
  final int deliveryPaidCount;
  final int qrisPaidCount;
  final int cashPaidCount;
  final int subtotalLunas;
  final int deliveryFeeLunas;
  final int serviceFeeLunas;
  final List<OwnerBestSeller> bestSellers;
  final List<OwnerDailySales> dailySales;

  int get paidCount => paidOrders.length;

  int get averagePaidNote => paidCount == 0 ? 0 : omzetLunas ~/ paidCount;

  int get pickupPaidValue => paidOrders
      .where((order) => order.fulfillment == 'pickup')
      .fold(0, (sum, order) => sum + order.total);

  int get deliveryPaidValue => paidOrders
      .where((order) => order.fulfillment == 'delivery')
      .fold(0, (sum, order) => sum + order.total);

  int get qrisPaidValue => paidOrders
      .where((order) => order.paymentMethod == 'qris')
      .fold(0, (sum, order) => sum + order.total);

  int get cashPaidValue => paidOrders
      .where((order) => order.paymentMethod == 'cash')
      .fold(0, (sum, order) => sum + order.total);

  factory OwnerReportStats.fromOrders(
    List<PlacedOrder> allOrders, {
    required OwnerReportPeriod period,
    DateTime? now,
  }) {
    final range = period.range(now ?? DateTime.now());
    final orders = allOrders.where((order) {
      final created = toWib(order.createdAt);
      return !created.isBefore(range.start) && created.isBefore(range.end);
    }).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final paid = orders.where((order) => order.isPaid).toList(growable: false);

    final sellerQty = <String, int>{};
    final sellerValue = <String, int>{};
    for (final order in paid) {
      for (final item in order.items) {
        sellerQty.update(
          item.nameSnapshot,
          (value) => value + item.quantity,
          ifAbsent: () => item.quantity,
        );
        sellerValue.update(
          item.nameSnapshot,
          (value) => value + item.lineTotal,
          ifAbsent: () => item.lineTotal,
        );
      }
    }
    final bestSellers =
        [
          for (final entry in sellerQty.entries)
            OwnerBestSeller(
              name: entry.key,
              quantity: entry.value,
              value: sellerValue[entry.key] ?? 0,
            ),
        ]..sort((a, b) {
          final byQty = b.quantity.compareTo(a.quantity);
          return byQty != 0 ? byQty : b.value.compareTo(a.value);
        });

    final dayCount = range.end.difference(range.start).inDays;
    final daily = <OwnerDailySales>[];
    for (var index = 0; index < dayCount; index++) {
      final day = range.start.add(Duration(days: index));
      final next = day.add(const Duration(days: 1));
      final omzet = paid
          .where((order) {
            final created = toWib(order.createdAt);
            return !created.isBefore(day) && created.isBefore(next);
          })
          .fold<int>(0, (sum, order) => sum + order.total);
      daily.add(OwnerDailySales(day: day, omzetLunas: omzet));
    }

    int sumPaid(int Function(PlacedOrder order) value) =>
        paid.fold<int>(0, (sum, order) => sum + value(order));

    return OwnerReportStats(
      orders: orders,
      paidOrders: paid,
      omzetLunas: sumPaid((order) => order.total),
      createdCount: orders.length,
      completedCount: orders.where((o) => o.status == 'completed').length,
      cancelledCount: orders.where((o) => o.status == 'cancelled').length,
      unpaidCount: orders.where((o) => o.paymentStatus == 'unpaid').length,
      waitingConfirmationCount: orders
          .where((o) => o.paymentStatus == 'waiting_confirmation')
          .length,
      pickupPaidCount: paid.where((o) => o.fulfillment == 'pickup').length,
      deliveryPaidCount: paid.where((o) => o.fulfillment == 'delivery').length,
      qrisPaidCount: paid.where((o) => o.paymentMethod == 'qris').length,
      cashPaidCount: paid.where((o) => o.paymentMethod == 'cash').length,
      subtotalLunas: sumPaid((order) => order.subtotal),
      deliveryFeeLunas: sumPaid((order) => order.deliveryFee),
      serviceFeeLunas: sumPaid((order) => order.serviceFee),
      bestSellers: bestSellers,
      dailySales: daily,
    );
  }
}

class OwnerOperationalCounts {
  const OwnerOperationalCounts({
    required this.waitingCooking,
    required this.cooking,
    required this.ready,
    required this.delivering,
    required this.activeOrUnpaid,
  });

  final int waitingCooking;
  final int cooking;
  final int ready;
  final int delivering;
  final int activeOrUnpaid;

  factory OwnerOperationalCounts.fromOrders(List<PlacedOrder> orders) {
    int countStatus(String status) =>
        orders.where((order) => order.status == status).length;
    final activeOrUnpaid = orders.where((order) {
      if (order.status == 'cancelled') return false;
      final active = const {
        'confirmed',
        'cooking',
        'ready',
        'delivering',
      }.contains(order.status);
      final unpaid =
          order.paymentStatus == 'unpaid' ||
          order.paymentStatus == 'waiting_confirmation';
      return active || unpaid;
    }).length;
    return OwnerOperationalCounts(
      waitingCooking: countStatus('confirmed'),
      cooking: countStatus('cooking'),
      ready: countStatus('ready'),
      delivering: countStatus('delivering'),
      activeOrUnpaid: activeOrUnpaid,
    );
  }
}
