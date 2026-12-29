import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/core/utils/wib_time.dart';
import 'package:lokuak/features/kasir/presentation/widgets/kasir_order_card.dart';
import 'package:lokuak/features/orders/domain/entities/placed_order.dart';
import 'package:lokuak/features/owner/presentation/models/owner_stats.dart';

void main() {
  test('instant UTC diformat sebagai jam WIB', () {
    // Pesanan 16.06 WIB tersimpan sebagai 09.06 UTC.
    expect(
      formatWibDateTimeLabel(DateTime.utc(2026, 12, 29, 9, 6)),
      '29 Des 2026, 16.06',
    );
    expect(
      kasirAbsoluteTimeLabel(DateTime.utc(2026, 12, 29, 9, 6)),
      '29 Des 2026, 16.06',
    );
  });

  test('batas hari laporan owner mengikuti WIB', () {
    // 17.30 UTC = 00.30 WIB hari berikutnya.
    final order = PlacedOrder(
      id: 'o1',
      orderNumber: 'SLK-1',
      status: 'completed',
      paymentStatus: 'paid',
      paymentMethod: 'cash',
      fulfillment: 'pickup',
      subtotal: 5000,
      deliveryFee: 0,
      serviceFee: 2000,
      total: 7000,
      createdAt: DateTime.utc(2026, 12, 29, 17, 30),
      updatedAt: DateTime.utc(2026, 12, 29, 17, 30),
    );
    final stats = OwnerReportStats.fromOrders(
      [order],
      period: OwnerReportPeriod.today,
      now: DateTime.utc(2026, 12, 29, 18),
    );
    expect(stats.createdCount, 1);
    expect(stats.omzetLunas, 7000);
  });
}
