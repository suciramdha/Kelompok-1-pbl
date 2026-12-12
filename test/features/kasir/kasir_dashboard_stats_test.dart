import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/features/kasir/presentation/models/kasir_dashboard_data.dart';
import 'package:lokuak/features/orders/domain/entities/placed_order.dart';

void main() {
  final now = DateTime(2026, 12, 10, 15);

  PlacedOrder order(
    String id, {
    required String status,
    required String paymentStatus,
    required int total,
    required DateTime createdAt,
  }) {
    return PlacedOrder(
      id: id,
      orderNumber: 'SLK-$id',
      status: status,
      paymentStatus: paymentStatus,
      paymentMethod: 'qris',
      fulfillment: 'pickup',
      subtotal: total,
      deliveryFee: 0,
      serviceFee: 0,
      total: total,
      createdAt: createdAt,
      updatedAt: createdAt,
    );
  }

  DateTime todayAt(int hour) => DateTime(2026, 12, 10, hour);
  DateTime yesterdayAt(int hour) => DateTime(2026, 12, 9, hour);

  group('KasirDashboardStats.fromOrders', () {
    test('omzet hanya dari pesanan paid non-cancelled hari ini', () {
      final stats = KasirDashboardStats.fromOrders([
        order(
          'a',
          status: 'completed',
          paymentStatus: 'paid',
          total: 50000,
          createdAt: todayAt(9),
        ),
        order(
          'b',
          status: 'cooking',
          paymentStatus: 'paid',
          total: 25000,
          createdAt: todayAt(10),
        ),
        order(
          'c',
          status: 'confirmed',
          paymentStatus: 'unpaid',
          total: 30000,
          createdAt: todayAt(11),
        ),
        order(
          'd',
          status: 'cancelled',
          paymentStatus: 'paid',
          total: 99999,
          createdAt: todayAt(12),
        ),
        order(
          'e',
          status: 'completed',
          paymentStatus: 'paid',
          total: 40000,
          createdAt: yesterdayAt(9),
        ),
      ], now: now);

      expect(stats.omzetToday, 75000);
      expect(stats.successfulNotes, 2);
      expect(stats.averageNote, 37500);
    });

    test('averageNote 0 dan trend null saat tidak ada data kemarin', () {
      final stats = KasirDashboardStats.fromOrders([
        order(
          'a',
          status: 'confirmed',
          paymentStatus: 'unpaid',
          total: 20000,
          createdAt: todayAt(9),
        ),
      ], now: now);

      expect(stats.successfulNotes, 0);
      expect(stats.averageNote, 0);
      expect(stats.trendPercent, isNull);
    });

    test('trend benar saat ada omzet paid kemarin', () {
      final stats = KasirDashboardStats.fromOrders([
        order(
          'a',
          status: 'completed',
          paymentStatus: 'paid',
          total: 50000,
          createdAt: todayAt(9),
        ),
        order(
          'b',
          status: 'completed',
          paymentStatus: 'paid',
          total: 40000,
          createdAt: yesterdayAt(9),
        ),
        order(
          'c',
          status: 'confirmed',
          paymentStatus: 'unpaid',
          total: 70000,
          createdAt: yesterdayAt(10),
        ),
        order(
          'd',
          status: 'cancelled',
          paymentStatus: 'paid',
          total: 60000,
          createdAt: yesterdayAt(11),
        ),
      ], now: now);

      expect(stats.trendPercent, closeTo(25.0, 0.001));
    });

    test('hitungan status mengikuti definisi dashboard', () {
      final stats = KasirDashboardStats.fromOrders([
        order(
          'a',
          status: 'confirmed',
          paymentStatus: 'unpaid',
          total: 10000,
          createdAt: todayAt(9),
        ),
        order(
          'b',
          status: 'confirmed',
          paymentStatus: 'waiting_confirmation',
          total: 10000,
          createdAt: todayAt(10),
        ),
        order(
          'c',
          status: 'cooking',
          paymentStatus: 'paid',
          total: 10000,
          createdAt: todayAt(11),
        ),
        order(
          'd',
          status: 'ready',
          paymentStatus: 'paid',
          total: 10000,
          createdAt: todayAt(12),
        ),
        order(
          'e',
          status: 'completed',
          paymentStatus: 'paid',
          total: 10000,
          createdAt: todayAt(13),
        ),
        order(
          'i',
          status: 'delivering',
          paymentStatus: 'paid',
          total: 10000,
          createdAt: todayAt(14),
        ),
        order(
          'f',
          status: 'cancelled',
          paymentStatus: 'paid',
          total: 10000,
          createdAt: todayAt(14),
        ),
        order(
          'g',
          status: 'cooking',
          paymentStatus: 'paid',
          total: 10000,
          createdAt: yesterdayAt(9),
        ),
        order(
          'h',
          status: 'completed',
          paymentStatus: 'paid',
          total: 10000,
          createdAt: yesterdayAt(10),
        ),
      ], now: now);

      expect(stats.newOrders, 2);
      expect(stats.unpaidNotes, 2);
      expect(stats.cookingOrders, 2);
      expect(stats.readyOrders, 1);
      expect(stats.completedOrders, 1);
      expect(stats.todayOrderCount, 6);
      expect(stats.successfulNotes, 4);
      expect(stats.omzetToday, 40000);
    });
    test('completed kemarin tidak terhitung, cooking & ready kemarin tetap terhitung', () {
      final stats = KasirDashboardStats.fromOrders([
        order(
          'a',
          status: 'completed',
          paymentStatus: 'paid',
          total: 10000,
          createdAt: yesterdayAt(9),
        ),
        order(
          'b',
          status: 'completed',
          paymentStatus: 'paid',
          total: 10000,
          createdAt: todayAt(9),
        ),
        order(
          'c',
          status: 'cooking',
          paymentStatus: 'paid',
          total: 10000,
          createdAt: yesterdayAt(10),
        ),
        order(
          'd',
          status: 'ready',
          paymentStatus: 'paid',
          total: 10000,
          createdAt: yesterdayAt(11),
        ),
        order(
          'e',
          status: 'delivering',
          paymentStatus: 'paid',
          total: 10000,
          createdAt: yesterdayAt(12),
        ),
      ], now: now);

      expect(stats.completedOrders, 1);
      expect(stats.cookingOrders, 1);
      expect(stats.readyOrders, 1);
    });
  });

  group('KasirDashboardData.fromOrders', () {
    test(
      'todayOrders mengabaikan cancelled dan hari lain, urut terbaru dulu',
      () {
        final data = KasirDashboardData.fromOrders([
          order(
            'a',
            status: 'confirmed',
            paymentStatus: 'unpaid',
            total: 10000,
            createdAt: todayAt(9),
          ),
          order(
            'b',
            status: 'completed',
            paymentStatus: 'paid',
            total: 10000,
            createdAt: todayAt(13),
          ),
          order(
            'c',
            status: 'cancelled',
            paymentStatus: 'paid',
            total: 10000,
            createdAt: todayAt(14),
          ),
          order(
            'd',
            status: 'completed',
            paymentStatus: 'paid',
            total: 10000,
            createdAt: yesterdayAt(14),
          ),
          order(
            'e',
            status: 'cooking',
            paymentStatus: 'paid',
            total: 10000,
            createdAt: todayAt(11),
          ),
        ], now: now);

        expect([for (final o in data.todayOrders) o.id], ['b', 'e', 'a']);
        expect(data.stats.todayOrderCount, data.todayOrders.length);
      },
    );
  });
}
