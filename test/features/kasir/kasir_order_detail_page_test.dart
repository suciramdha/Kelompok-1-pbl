import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/app/theme/app_theme.dart';
import 'package:lokuak/core/errors/app_failure.dart';
import 'package:lokuak/features/kasir/domain/entities/kasir_pickup_payment.dart';
import 'package:lokuak/features/kasir/domain/repositories/kasir_repository.dart';
import 'package:lokuak/features/kasir/presentation/models/kasir_dashboard_data.dart';
import 'package:lokuak/features/kasir/presentation/pages/kasir_order_detail_page.dart';
import 'package:lokuak/features/kasir/presentation/widgets/kasir_order_detail_sections.dart';
import 'package:lokuak/features/kasir/presentation/providers/kasir_providers.dart';
import 'package:lokuak/features/orders/domain/entities/order_address_snapshot.dart';
import 'package:lokuak/features/orders/domain/entities/placed_order.dart';
import 'package:lokuak/features/orders/domain/entities/placed_order_item.dart';

import '../../helpers/test_fonts.dart';

class _FakeKasirRepository implements KasirRepository {
  String? confirmedPaymentOrderId;
  ({String orderId, String status})? updatedOrder;
  bool failConfirmPayment = false;

  @override
  Stream<List<PlacedOrder>> watchOrders() => Stream.value(const []);

  @override
  Future<void> confirmPayment(String orderId) async {
    if (failConfirmPayment) throw const NetworkFailure();
    confirmedPaymentOrderId = orderId;
  }

  @override
  Future<void> confirmPickupPayment(
    String orderId, {
    required KasirPickupPaymentMethod method,
    int? cashTendered,
  }) async {}

  @override
  Future<void> updateOrderStatus(String orderId, String status) async {
    updatedOrder = (orderId: orderId, status: status);
  }
}

PlacedOrder _order({
  String status = 'confirmed',
  String paymentStatus = 'waiting_confirmation',
  String paymentMethod = 'qris',
  String fulfillment = 'pickup',
  String? customerName = 'Bu Sari',
  String? customerPhone,
  String? note = 'Tolong dipisah sambalnya',
  OrderAddressSnapshot? address,
  List<PlacedOrderItem>? items,
  int? minutesAgo = 12,
  int? deliveryFee,
}) {
  final now = DateTime.now();
  var createdAt = now.subtract(Duration(minutes: minutesAgo ?? 12));
  if (createdAt.day != now.day) {
    // Sesaat setelah tengah malam, waktu relatif bisa jatuh di hari
    // sebelumnya dan pesanan tersaring dari daftar hari ini.
    createdAt = DateTime(now.year, now.month, now.day);
  }
  return PlacedOrder(
    id: 'order-1',
    orderNumber: 'SLK-1',
    status: status,
    paymentStatus: paymentStatus,
    paymentMethod: paymentMethod,
    fulfillment: fulfillment,
    note: note,
    customerName: customerName,
    customerPhone: customerPhone,
    subtotal: 36000,
    deliveryFee: deliveryFee ?? (fulfillment == 'delivery' ? 5000 : 0),
    serviceFee: 2000,
    total: 38000 + (deliveryFee ?? (fulfillment == 'delivery' ? 5000 : 0)),
    createdAt: createdAt,
    updatedAt: createdAt,
    address: address,
    items:
        items ??
        [
          PlacedOrderItem(
            id: 'item-1',
            menuId: 'menu-1',
            nameSnapshot: 'Seblak Original',
            unitPriceSnapshot: 15000,
            quantity: 2,
            isCustomize: true,
            lineTotal: 36000,
            createdAt: createdAt,
            note: 'Jangan pakai daun bawang',
            options: const [
              PlacedOrderItemOption(
                id: 'opt-1',
                groupLabelSnapshot: 'Topping',
                optionLabelSnapshot: 'Kerupuk',
                priceDeltaSnapshot: 3000,
                quantity: 1,
              ),
              PlacedOrderItemOption(
                id: 'opt-2',
                groupLabelSnapshot: 'Tingkat Kepedasan',
                optionLabelSnapshot: 'Level 3',
                priceDeltaSnapshot: 0,
                quantity: 1,
              ),
            ],
          ),
        ],
  );
}

Future<void> _pumpDetail(
  WidgetTester tester,
  PlacedOrder order, {
  Size size = const Size(390, 844),
  double textScale = 1,
  _FakeKasirRepository? repository,
  List<PlacedOrder>? dashboardOrders,
  Object? dashboardError,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final fakeRepository = repository ?? _FakeKasirRepository();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        kasirRepositoryProvider.overrideWithValue(fakeRepository),
        kasirDashboardProvider.overrideWith((ref) {
          if (dashboardError != null) {
            return Stream<KasirDashboardData>.error(dashboardError);
          }
          return Stream.value(
            KasirDashboardData.fromOrders(dashboardOrders ?? [order]),
          );
        }),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: KasirOrderDetailPage(orderId: order.id),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(finder, 300);
  await tester.pump();
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets(
    'confirmed: status, pelanggan, catatan, item, pembayaran, aksi di aliran gulir',
    (tester) async {
      final repository = _FakeKasirRepository();
      final order = _order();
      await _pumpDetail(tester, order, repository: repository);

      expect(find.text('Menunggu Pembayaran'), findsOneWidget);
      expect(
        find.text(
          'Berikutnya: terima pembayaran pelanggan dulu, lalu masak '
          'pesanan ini.',
        ),
        findsOneWidget,
      );
      expect(
        find.text(kasirOrderWaitingLabel(order.createdAt)),
        findsOneWidget,
      );
      expect(find.text('Informasi Pelanggan'), findsOneWidget);
      expect(find.text('Untuk Siapa'), findsNothing);
      expect(find.text('Bu Sari'), findsOneWidget);
      expect(find.text('B'), findsOneWidget);
      expect(find.text('Ambil di Outlet'), findsOneWidget);
      expect(find.text('Ambil Sendiri di Outlet'), findsNothing);
      expect(find.text('HP Pemesan'), findsNothing);
      expect(find.text('Chat'), findsNothing);
      expect(find.textContaining('HP Penerima:'), findsNothing);
      expect(find.textContaining('Patokan:'), findsNothing);
      expect(find.text('Catatan Pesanan'), findsOneWidget);
      expect(find.text('Tolong dipisah sambalnya'), findsOneWidget);

      await _scrollTo(tester, find.text('Seblak Original'));
      expect(find.text('2x'), findsOneWidget);
      expect(find.text('Seblak Original'), findsOneWidget);
      expect(find.textContaining('Topping: Kerupuk'), findsOneWidget);
      expect(find.textContaining('Tingkat Kepedasan: Level 3'), findsOneWidget);
      expect(
        find.textContaining('Catatan: Jangan pakai daun bawang'),
        findsOneWidget,
      );
      expect(find.textContaining('"Jangan pakai daun bawang"'), findsNothing);
      expect(find.text('Rp 36.000'), findsWidgets);

      await _scrollTo(tester, find.text('Menunggu Konfirmasi Pembayaran'));
      expect(find.text('Menunggu Konfirmasi Pembayaran'), findsOneWidget);
      expect(find.textContaining('QRIS'), findsOneWidget);
      expect(
        find.textContaining('Pelanggan mengklaim sudah membayar'),
        findsOneWidget,
      );
      expect(find.text('Total Tagihan'), findsOneWidget);
      expect(find.text('Rp 38.000'), findsWidgets);

      await _scrollTo(tester, find.text('Tandai Dimasak'));
      expect(find.text('Tandai Dimasak'), findsOneWidget);
      expect(find.text('Bayar di Outlet'), findsOneWidget);

      await tester.tap(find.text('Tandai Dimasak'));
      await tester.pumpAndSettle();
      expect(repository.updatedOrder?.status, 'cooking');
      expect(find.text('Status pesanan diperbarui.'), findsOneWidget);
    },
  );

  testWidgets('nomor HP pemesan valid tampil sebagai pill Chat; '
      'ketukan yang gagal membuka menampilkan SnackBar', (tester) async {
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async => call.method == 'launch' ? false : null,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );

    final semantics = tester.ensureSemantics();
    await _pumpDetail(tester, _order(customerPhone: '083112345678'));

    expect(find.text('Chat'), findsOneWidget);
    expect(find.text('0831-1234-5678'), findsOneWidget);
    expect(find.byIcon(Icons.chat_bubble_outline_rounded), findsOneWidget);
    expect(find.byIcon(Icons.phone_outlined), findsOneWidget);
    expect(find.text('HP Pemesan'), findsNothing);
    expect(
      find.ancestor(of: find.text('Chat'), matching: find.byType(FilledButton)),
      findsOneWidget,
    );

    final chatButton = find.ancestor(
      of: find.text('Chat'),
      matching: find.byType(FilledButton),
    );
    // Lebar penuh kartu pada viewport 390: margin halaman 16 + border
    // kartu 1 + padding kartu 16 di tiap sisi menyisakan 324.
    expect(tester.getSize(chatButton).width, closeTo(324, 1));
    expect(tester.getSize(chatButton).height, greaterThanOrEqualTo(48));
    // Barisnya sendiri di bawah nomor HP, bukan di baris identitas.
    expect(
      tester.getTopLeft(chatButton).dy,
      greaterThan(tester.getBottomLeft(find.text('0831-1234-5678')).dy),
    );

    await _scrollTo(tester, find.text('Chat'));
    final buttonSemantics = tester.getSemantics(find.text('Chat'));
    expect(buttonSemantics.label, 'Chat WhatsApp ke 083112345678');
    semantics.dispose();

    expect(find.textContaining('HP Penerima:'), findsNothing);
    expect(find.textContaining('Patokan:'), findsNothing);
    expect(find.textContaining('Catatan alamat:'), findsNothing);

    await tester.tap(find.text('Chat'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(
      find.text(
        'WhatsApp tidak dapat dibuka. Coba hubungi pelanggan lewat telepon.',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('HP pemesan hanya spasi tidak ditampilkan', (tester) async {
    await _pumpDetail(tester, _order(customerPhone: '   '));

    expect(find.text('HP Pemesan'), findsNothing);
    expect(find.text('Chat'), findsNothing);
    expect(find.byIcon(Icons.phone_outlined), findsNothing);
    expect(find.byIcon(Icons.chat_bubble_outline_rounded), findsNothing);
  });

  testWidgets('avatar memakai inisial nama dan fallback Pelanggan', (
    tester,
  ) async {
    await _pumpDetail(tester, _order(customerName: null));

    expect(find.text('Pelanggan'), findsOneWidget);
    expect(find.text('P'), findsOneWidget);
    expect(find.text('Chat'), findsNothing);
  });

  testWidgets(
    'nomor HP pemesan tidak valid tetap nomor terformat tanpa tombol',
    (tester) async {
      await _pumpDetail(tester, _order(customerPhone: '0831123'));

      expect(find.text('HP Pemesan'), findsNothing);
      expect(find.text('0831-123'), findsOneWidget);
      expect(find.byIcon(Icons.phone_outlined), findsOneWidget);
      expect(find.text('Chat'), findsNothing);
      expect(
        find.ancestor(
          of: find.text('0831-123'),
          matching: find.byType(FilledButton),
        ),
        findsNothing,
      );
    },
  );

  testWidgets('HP penerima yang sama dengan HP pemesan tidak diduplikasi', (
    tester,
  ) async {
    await _pumpDetail(
      tester,
      _order(
        status: 'cooking',
        paymentStatus: 'paid',
        fulfillment: 'delivery',
        note: null,
        customerPhone: '+62 812-3456-7890',
        address: const OrderAddressSnapshot(
          recipientName: 'Pak Dedi',
          addressLine: 'Jl. Merdeka 10',
          phone: '081234567890',
        ),
      ),
    );

    expect(find.text('HP Pemesan'), findsNothing);
    expect(find.text('Chat'), findsOneWidget);
    expect(find.text('0812-3456-7890'), findsOneWidget);
    expect(find.text('+62 812-3456-7890'), findsNothing);
    expect(find.text('P'), findsOneWidget);
    expect(find.textContaining('HP Penerima:'), findsNothing);
    expect(find.text('081234567890'), findsNothing);
    expect(find.textContaining('Patokan:'), findsNothing);
    expect(find.textContaining('Catatan alamat:'), findsNothing);
    expect(find.text('Jl. Merdeka 10'), findsOneWidget);
  });

  testWidgets('konfirmasi bayar delivery memanggil aksi kasir yang sama', (
    tester,
  ) async {
    final repository = _FakeKasirRepository();
    await _pumpDetail(
      tester,
      _order(fulfillment: 'delivery', deliveryFee: 8000),
      repository: repository,
    );

    await _scrollTo(tester, find.text('Konfirmasi Bayar'));
    await tester.tap(find.text('Konfirmasi Bayar'));
    await tester.pumpAndSettle();

    expect(repository.confirmedPaymentOrderId, 'order-1');
    expect(find.text('Pembayaran pesanan SLK-1 dikonfirmasi.'), findsOneWidget);
  });

  testWidgets('delivery memakai nama penerima alamat dan label diantar', (
    tester,
  ) async {
    await _pumpDetail(
      tester,
      _order(
        status: 'cooking',
        paymentStatus: 'paid',
        paymentMethod: 'cash',
        fulfillment: 'delivery',
        note: null,
        customerPhone: '081298765432',
        address: const OrderAddressSnapshot(
          recipientName: 'Pak Dedi',
          addressLine: 'Jl. Merdeka 10',
          phone: '081234567890',
          detail: 'Rumah pagar hitam',
          note: 'Tolong telepon dulu',
        ),
      ),
    );

    // Pill dashboard dan kalimat status memakai kata yang sama.
    expect(find.text('Sedang Dimasak'), findsWidgets);
    expect(
      find.text('Berikutnya: antar pesanan ini ke pelanggan.'),
      findsOneWidget,
    );
    expect(find.text('Informasi Pelanggan'), findsOneWidget);
    expect(find.text('Untuk Siapa'), findsNothing);
    expect(find.text('Pak Dedi'), findsOneWidget);
    expect(find.text('P'), findsOneWidget);
    expect(find.text('Diantar ke Alamat'), findsOneWidget);
    expect(find.text('Chat'), findsOneWidget);
    expect(find.text('0812-9876-5432'), findsOneWidget);
    expect(find.text('Jl. Merdeka 10'), findsOneWidget);
    expect(find.textContaining('Patokan: Rumah pagar hitam'), findsOneWidget);
    expect(find.textContaining('HP Penerima: 081234567890'), findsOneWidget);
    expect(
      find.textContaining('Catatan alamat: Tolong telepon dulu'),
      findsOneWidget,
    );
    expect(find.textContaining('Telepon:'), findsNothing);

    double topOf(Finder finder) => tester.getTopLeft(finder).dy;
    expect(
      topOf(find.text('Chat')),
      lessThan(topOf(find.text('Jl. Merdeka 10'))),
    );
    expect(
      topOf(find.text('Jl. Merdeka 10')),
      lessThan(topOf(find.textContaining('Patokan:'))),
    );
    expect(
      topOf(find.textContaining('Patokan:')),
      lessThan(topOf(find.textContaining('HP Penerima:'))),
    );
    expect(
      topOf(find.textContaining('HP Penerima:')),
      lessThan(topOf(find.textContaining('Catatan alamat:'))),
    );

    await _scrollTo(tester, find.text('Tandai Diantar'));
    expect(find.text('Tandai Diantar'), findsOneWidget);
    expect(find.text('Konfirmasi Bayar'), findsNothing);

    await _scrollTo(tester, find.text('Sudah Bayar'));
    expect(find.text('Sudah Bayar'), findsOneWidget);
    expect(find.textContaining('Tunai'), findsOneWidget);
    expect(find.text('Ongkir'), findsOneWidget);
  });

  testWidgets('patokan yang sudah ada di alamat tidak tampil dua kali', (
    tester,
  ) async {
    await _pumpDetail(
      tester,
      _order(
        status: 'completed',
        paymentStatus: 'paid',
        paymentMethod: 'cash',
        fulfillment: 'delivery',
        note: null,
        address: const OrderAddressSnapshot(
          recipientName: 'Pak Dedi',
          addressLine: 'Jl. Merdeka 10, Rumah pagar hitam',
          phone: '081234567890',
          detail: 'Rumah pagar hitam',
        ),
      ),
      size: const Size(390, 2600),
    );

    expect(find.text('Jl. Merdeka 10, Rumah pagar hitam'), findsOneWidget);
    expect(find.textContaining('Patokan:'), findsNothing);
  });

  testWidgets('alamat yang sudah ada di patokan tidak tampil dua kali', (
    tester,
  ) async {
    await _pumpDetail(
      tester,
      _order(
        status: 'completed',
        paymentStatus: 'paid',
        paymentMethod: 'cash',
        fulfillment: 'delivery',
        note: null,
        address: const OrderAddressSnapshot(
          recipientName: 'Pak Dedi',
          addressLine: 'Jl. Merdeka 10',
          phone: '081234567890',
          detail: 'Jl. Merdeka 10, Rumah pagar hitam',
        ),
      ),
      size: const Size(390, 2600),
    );

    expect(find.text('Jl. Merdeka 10, Rumah pagar hitam'), findsOneWidget);
    expect(find.text('Jl. Merdeka 10'), findsNothing);
    expect(find.textContaining('Patokan:'), findsNothing);
  });

  testWidgets('completed: selesai tanpa tindakan', (tester) async {
    await _pumpDetail(
      tester,
      _order(status: 'completed', paymentStatus: 'paid', note: null),
    );

    expect(find.text('Pesanan Selesai'), findsOneWidget);
    expect(find.text('Selesai — tidak ada tindakan lagi.'), findsOneWidget);
    expect(find.text('Tandai Dimasak'), findsNothing);
    expect(find.text('Konfirmasi Bayar'), findsNothing);

    await _scrollTo(tester, find.text('Sudah Bayar'));
    expect(find.text('Sudah Bayar'), findsOneWidget);
  });

  testWidgets('unpaid: belum dibayar dan konfirmasi bayar tetap tersedia', (
    tester,
  ) async {
    await _pumpDetail(
      tester,
      _order(paymentStatus: 'unpaid', paymentMethod: 'cash', note: null),
    );

    expect(find.text('Menunggu Pembayaran'), findsOneWidget);

    await _scrollTo(tester, find.text('Belum Dibayar'));
    expect(find.text('Belum Dibayar'), findsOneWidget);
    expect(
      find.textContaining('Belum ada pembayaran yang diterima'),
      findsOneWidget,
    );

    await _scrollTo(tester, find.text('Bayar di Outlet'));
    expect(find.text('Bayar di Outlet'), findsOneWidget);
  });

  testWidgets('ready pickup belum lunas tidak bisa ditandai selesai', (
    tester,
  ) async {
    await _pumpDetail(
      tester,
      _order(status: 'ready', paymentStatus: 'unpaid', note: null),
    );

    await _scrollTo(tester, find.text('Tandai Selesai'));
    expect(
      find.textContaining('wajib lunas sebelum ditandai Selesai'),
      findsOneWidget,
    );
    final button = tester.widget<FilledButton>(
      find.ancestor(
        of: find.text('Tandai Selesai'),
        matching: find.byType(FilledButton),
      ),
    );
    expect(button.onPressed, isNull);
    expect(find.text('Bayar di Outlet'), findsOneWidget);
  });

  testWidgets('error aksi terlihat inline di atas tombol', (tester) async {
    final repository = _FakeKasirRepository()..failConfirmPayment = true;
    await _pumpDetail(
      tester,
      _order(fulfillment: 'delivery', deliveryFee: 8000),
      repository: repository,
    );

    await _scrollTo(tester, find.text('Konfirmasi Bayar'));
    await tester.tap(find.text('Konfirmasi Bayar'));
    await tester.pumpAndSettle();

    const message = 'Tidak dapat terhubung. Periksa internet lalu coba lagi.';
    final errorText = find.text(message);
    await _scrollTo(tester, errorText);
    expect(errorText, findsOneWidget);
    expect(
      tester.getTopLeft(errorText).dy,
      lessThan(tester.getTopLeft(find.text('Tandai Dimasak')).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('tidak ditemukan memberi jalan kembali yang jelas', (
    tester,
  ) async {
    await _pumpDetail(tester, _order(), dashboardOrders: const []);

    expect(find.text('Pesanan tidak ditemukan'), findsOneWidget);
    expect(find.text('Kembali ke Daftar Pesanan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('error muat memberi tombol coba lagi', (tester) async {
    await _pumpDetail(tester, _order(), dashboardError: const NetworkFailure());

    expect(find.text('Pesanan tidak bisa dimuat'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);
    expect(
      find.text('Tidak dapat terhubung. Periksa internet lalu coba lagi.'),
      findsOneWidget,
    );
  });

  testWidgets('320 dp + text scale 2.0 tanpa overflow', (tester) async {
    await _pumpDetail(
      tester,
      _order(
        fulfillment: 'delivery',
        customerPhone: '081298765432',
        address: const OrderAddressSnapshot(
          recipientName: 'Pak Dedi Santoso yang rumahnya dekat pasar',
          addressLine: 'Jl. Merdeka Nomor 10 RT 02 RW 03 dekat gang kecil sebelah warung',
          phone: '081234567890',
          detail: 'Rumah pagar hitam dekat pasar yang besar sekali',
          note: 'Tolong antar pelan-pelan karena jalan sedang diperbaiki',
        ),
        items: [
          PlacedOrderItem(
            id: 'item-panjang',
            menuId: 'menu-panjang',
            nameSnapshot: 'Seblak Original dengan topping lengkap dan kuah pedas level lima',
            unitPriceSnapshot: 20000,
            quantity: 12,
            isCustomize: true,
            lineTotal: 240000,
            createdAt: DateTime.now(),
            note:
                'Jangan pakai daun bawang dan pisahkan sambal untuk anak kecil',
            options: const [
              PlacedOrderItemOption(
                id: 'opt-panjang',
                groupLabelSnapshot: 'Topping',
                optionLabelSnapshot: 'Kerupuk dan siomay tambahan',
                priceDeltaSnapshot: 5000,
                quantity: 2,
              ),
            ],
          ),
        ],
      ),
      size: const Size(320, 844),
      textScale: 2,
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Menunggu Pembayaran'), findsWidgets);

    await tester.drag(find.byType(ListView), const Offset(0, -900));
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.drag(find.byType(ListView), const Offset(0, -900));
    await tester.pump();
    expect(tester.takeException(), isNull);

    await _scrollTo(tester, find.text('Total Tagihan'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('landscape phone tanpa overflow', (tester) async {
    await _pumpDetail(tester, _order(), size: const Size(844, 390));

    expect(find.text('Menunggu Pembayaran'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('kasirWhatsAppUrl', () {
    final expected = Uri.parse('https://wa.me/6281298765432');

    test('awalan 0 dinaikkan ke 62', () {
      expect(kasirWhatsAppUrl('081298765432'), expected);
    });

    test('awalan +62 menjadi 62', () {
      expect(kasirWhatsAppUrl('+6281298765432'), expected);
    });

    test('awalan 62 dipertahankan', () {
      expect(kasirWhatsAppUrl('6281298765432'), expected);
    });

    test('awalan 8 diberi awalan 62', () {
      expect(kasirWhatsAppUrl('81298765432'), expected);
    });

    test('format dengan strip, spasi, titik, dan kurung dibersihkan', () {
      expect(kasirWhatsAppUrl('0812-9876-5432'), expected);
      expect(kasirWhatsAppUrl('+62 812 9876 5432'), expected);
      expect(kasirWhatsAppUrl('(0812) 9876.5432'), expected);
    });

    test('batas panjang 11 digit lolos, 10 digit gagal', () {
      expect(
        kasirWhatsAppUrl('62812345678'),
        Uri.parse('https://wa.me/62812345678'),
      );
      expect(kasirWhatsAppUrl('081234567'), isNull);
    });

    test('nomor terlalu pendek atau kosong menghasilkan null', () {
      expect(kasirWhatsAppUrl('0812'), isNull);
      expect(kasirWhatsAppUrl('62812'), isNull);
      expect(kasirWhatsAppUrl(''), isNull);
      expect(kasirWhatsAppUrl('   '), isNull);
    });

    test('nomor berisi huruf atau awalan negara lain menghasilkan null', () {
      expect(kasirWhatsAppUrl('08abc1234567'), isNull);
      expect(kasirWhatsAppUrl('+1 202 555 0123'), isNull);
    });
  });

  group('kasirFormattedPhoneNumber', () {
    test('nomor lokal dikelompokkan empat digit', () {
      expect(kasirFormattedPhoneNumber('081298765432'), '0812-9876-5432');
      expect(kasirFormattedPhoneNumber('083112345678'), '0831-1234-5678');
      expect(kasirFormattedPhoneNumber('0812345678901'), '0812-3456-7890-1');
    });

    test('awalan +62 dan 62 dinormalkan ke lokal 0', () {
      expect(kasirFormattedPhoneNumber('+62 812-3456-7890'), '0812-3456-7890');
      expect(kasirFormattedPhoneNumber('6281234567890'), '0812-3456-7890');
    });

    test('awalan 8 diberi awalan 0', () {
      expect(kasirFormattedPhoneNumber('81234567890'), '0812-3456-7890');
    });

    test('nomor pendek dan masukan non-digit adalah fallback aman', () {
      expect(kasirFormattedPhoneNumber('0831123'), '0831-123');
      expect(kasirFormattedPhoneNumber(' 08abc1234567 '), '08abc1234567');
      expect(kasirFormattedPhoneNumber('+1 202 555 0123'), '+1 202 555 0123');
    });
  });

  testWidgets('delivery ongkir gratis tetap tampil untuk kasir', (
    tester,
  ) async {
    await _pumpDetail(
      tester,
      _order(
        status: 'delivering',
        fulfillment: 'delivery',
        deliveryFee: 0,
        address: const OrderAddressSnapshot(
          recipientName: 'Bu Sari',
          addressLine: 'Jl. Sukajadi Indah, Kota Bandung',
        ),
      ),
      size: const Size(390, 1600),
    );

    expect(find.text('Ongkir'), findsOneWidget);
    expect(find.text('Gratis'), findsOneWidget);
    expect(find.text('Biaya Layanan'), findsOneWidget);
  });
}
