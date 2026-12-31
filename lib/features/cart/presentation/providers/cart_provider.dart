import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/repositories/supabase_cart_repository.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/entities/cart_option.dart';
import '../../domain/entities/cart_snapshot.dart';
import '../../domain/entities/checkout_quote.dart';
import '../../domain/repositories/cart_repository.dart';
import '../../../orders/domain/entities/checkout_idempotency.dart';
import '../../../orders/domain/entities/order_item_selection.dart';
import '../../../outlet/domain/entities/outlet_hours.dart';
import '../../../orders/presentation/providers/orders_provider.dart';
import '../models/cart_line_item.dart';
import '../models/cart_payment_option.dart';

/// Opsi pengambilan; `none` berarti belum dipilih.
enum FulfillmentMode { none, delivery, pickup }

class CartState {
  const CartState({
    required this.items,
    this.paymentMethodId = cartDefaultPaymentMethodId,
    this.fulfillment = FulfillmentMode.none,
    this.addressId,
    this.note = '',
    this.outletName = '',
    this.deliveryEnabled = false,
    this.outletStatus,
    this.qrisStaticPayload,
    this.quote,
    this.quoteLoading = false,
    this.quoteError,
  });

  final List<CartLineItem> items;
  final String paymentMethodId;
  final FulfillmentMode fulfillment;

  /// Alamat terpilih dari `carts.address_id`; hanya dipakai delivery.
  final String? addressId;
  final String note;
  final String outletName;
  final bool deliveryEnabled;

  /// Status outlet dari server; null sebelum snapshot keranjang dimuat.
  final OutletStatus? outletStatus;

  /// Payload QRIS statis dari `outlets`; null bila belum diisi owner.
  final String? qrisStaticPayload;

  /// Quote server untuk kombinasi keranjang, cara pengambilan, dan alamat
  /// terakhir. Dikosongkan setiap kombinasi itu berubah, jadi quote yang
  /// ada di sini tidak pernah quote basi.
  final CheckoutQuote? quote;
  final bool quoteLoading;

  /// Pesan kegagalan quote siap tampil; tidak ditelan ke total perkiraan.
  final String? quoteError;

  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);

  int get lineCount => items.length;

  int get _itemsSubtotal => items.fold(0, (sum, item) => sum + item.lineTotal);

  int get subtotal => quote?.subtotal ?? _itemsSubtotal;

  int get serviceFee => quote?.serviceFee ?? 0;

  bool get isDelivery => fulfillment == FulfillmentMode.delivery;

  int get appliedDeliveryFee => isDelivery ? (quote?.deliveryFee ?? 0) : 0;

  /// Total quote bila sudah sah. Sebelum itu hanya subtotal item, untuk
  /// bilah ringkas di beranda; layar checkout menampilkan `quote?.total`
  /// supaya subtotal tidak pernah menyamar sebagai total akhir.
  int get total => isEmpty ? 0 : (quote?.total ?? _itemsSubtotal);

  bool get isEmpty => items.isEmpty;

  bool get canCheckout =>
      !isEmpty &&
      (outletStatus?.isOpen ?? false) &&
      quote != null &&
      !quoteLoading &&
      quoteError == null &&
      (!isDelivery || addressId != null);

  CartState copyWith({
    CheckoutQuote? quote,
    bool clearQuote = false,
    bool? quoteLoading,
    String? quoteError,
    bool clearQuoteError = false,
  }) {
    return CartState(
      items: items,
      paymentMethodId: paymentMethodId,
      fulfillment: fulfillment,
      addressId: addressId,
      note: note,
      outletName: outletName,
      deliveryEnabled: deliveryEnabled,
      outletStatus: outletStatus,
      qrisStaticPayload: qrisStaticPayload,
      quote: clearQuote ? null : (quote ?? this.quote),
      quoteLoading: quoteLoading ?? this.quoteLoading,
      quoteError: clearQuoteError ? null : (quoteError ?? this.quoteError),
    );
  }
}

/// Pesan pengguna untuk kegagalan quote atau checkout.
String cartFailureMessage(Object error) {
  return switch (error) {
    CheckoutFailed(:final message) => message,
    AuthRequired() => 'Sesi berakhir. Masuk kembali untuk melanjutkan.',
    NetworkFailure() =>
      'Tidak dapat terhubung. Periksa internet lalu coba lagi.',
    PermissionDenied() => 'Akun ini tidak memiliki izin untuk aksi tersebut.',
    NotFound() => 'Data keranjang tidak ditemukan. Muat ulang halaman.',
    _ => 'Terjadi kesalahan. Coba lagi.',
  };
}

final cartRepositoryProvider = Provider<CartRepository>(
  (ref) => SupabaseCartRepository(),
);

/// Pembuat kunci idempotency checkout; diganti di test agar deterministik.
final checkoutRequestIdGeneratorProvider = Provider<String Function()>(
  (ref) => newCheckoutRequestId,
);

class _PendingCheckout {
  const _PendingCheckout({
    required this.clientRequestId,
    required this.signature,
    required this.items,
    required this.fulfillment,
    required this.paymentMethod,
    required this.addressId,
    required this.note,
    required this.phone,
    required this.userId,
  });

  final String clientRequestId;
  final String signature;
  final List<OrderItemSelection> items;
  final String fulfillment;
  final String paymentMethod;
  final String? addressId;
  final String? note;
  final String? phone;
  final String? userId;
}

class CartController extends AsyncNotifier<CartState> {
  CartRepository get _repository => ref.read(cartRepositoryProvider);

  /// Naik setiap quote dibatalkan atau diminta lagi, supaya respons quote
  /// lama yang datang terlambat tidak menimpa quote yang lebih baru.
  int _quoteSequence = 0;

  /// Kombinasi keranjang yang dibuktikan quote saat ini.
  String? _quotedSignature;

  /// Checkout yang sedang berjalan di provider. Pemanggil bersamaan
  /// bergabung ke future yang sama, bukan mengirim request kedua.
  Future<String>? _checkoutInFlight;

  /// Satu niat checkout terakhir yang hasilnya belum pasti, misalnya
  /// timeout sesudah request mungkin sampai server. Kunci dan payload-nya
  /// dipertahankan untuk retry isi yang sama.
  _PendingCheckout? _pendingCheckout;

  bool? _lastCheckoutIdempotencyApplied;

  /// Apakah checkout sukses terakhir benar-benar memakai idempotency
  /// server. `false` berarti RPC lama dipakai sebelum migrasi diterapkan.
  bool? get lastCheckoutIdempotencyApplied => _lastCheckoutIdempotencyApplied;

  @override
  Future<CartState> build() async {
    _quotedSignature = null;
    _lastCheckoutIdempotencyApplied = null;
    final session = ref.watch(sessionProvider);
    // Pending hanya milik sesi yang membuatnya. Sesi kosong sesaat tidak
    // membuangnya; login sebagai user berbeda membuangnya.
    if (session != null && _pendingCheckout?.userId != session.id) {
      _pendingCheckout = null;
    }
    if (session == null) return const CartState(items: <CartLineItem>[]);
    final snapshot = await ref.watch(cartRepositoryProvider).fetchCart();
    final sequence = ++_quoteSequence;
    final quoted = await _quotedState(snapshot);
    if (sequence == _quoteSequence && quoted.quote != null) {
      _quotedSignature = _signature(snapshot);
    }
    return quoted;
  }

  /// Muat ulang isi cart dari server, lalu minta quote untuk isi itu.
  Future<void> refresh() async {
    _invalidateQuote();
    try {
      await _publishSnapshot(await _repository.fetchCart());
    } catch (error) {
      final current = state.value;
      if (current != null) {
        state = AsyncData(
          current.copyWith(
            clearQuote: true,
            quoteLoading: false,
            quoteError: cartFailureMessage(error),
          ),
        );
      }
      rethrow;
    }
  }

  /// Coba lagi setelah quote gagal, dari keranjang server terbaru.
  Future<void> retryQuote() => refresh();

  Future<void> addItem({
    required String menuId,
    required int quantity,
    String? note,
    List<CartOptionSelection> options = const [],
  }) {
    return _apply(
      (repository) => repository.addItem(
        menuId: menuId,
        quantity: quantity,
        note: note,
        options: options,
      ),
    );
  }

  Future<void> updateItem({
    required String cartItemId,
    required String? note,
    int? quantity,
    List<CartOptionSelection> options = const [],
  }) {
    return _apply(
      (repository) => repository.updateItem(
        cartItemId: cartItemId,
        note: note,
        quantity: quantity,
        options: options,
      ),
    );
  }

  Future<void> setQuantity(String cartItemId, int quantity) {
    return _apply(
      (repository) => repository.setItemQuantity(cartItemId, quantity),
    );
  }

  Future<void> setItemNote(String cartItemId, String? note) {
    return _apply((repository) => repository.setItemNote(cartItemId, note));
  }

  Future<void> removeItem(String cartItemId) {
    return _apply((repository) => repository.removeItem(cartItemId));
  }

  Future<void> selectPaymentMethod(String id) {
    if (!cartPaymentOptions.any((option) => option.id == id)) {
      return Future.value();
    }
    return _apply((repository) => repository.setPaymentMethod(id));
  }

  /// Memilih cara pengambilan. Delivery tanpa alamat tersimpan di
  /// keranjang langsung memakai [defaultAddressId] (alamat utama) dan
  /// menuliskannya ke `carts.address_id`, bukan hanya menampilkannya.
  Future<void> selectFulfillment(
    FulfillmentMode mode, {
    String? defaultAddressId,
  }) {
    if (mode == FulfillmentMode.delivery &&
        !(state.value?.deliveryEnabled ?? false)) {
      return Future.value();
    }
    return _apply((repository) async {
      var snapshot = await repository.setFulfillment(switch (mode) {
        FulfillmentMode.none => null,
        FulfillmentMode.delivery => 'delivery',
        FulfillmentMode.pickup => 'pickup',
      });
      if (mode == FulfillmentMode.delivery &&
          snapshot.addressId == null &&
          defaultAddressId != null) {
        snapshot = await repository.setAddress(defaultAddressId);
      }
      return snapshot;
    });
  }

  Future<void> setAddress(String? addressId) {
    return _apply((repository) => repository.setAddress(addressId));
  }

  Future<void> setNote(String? note) {
    return _apply((repository) => repository.setNote(note));
  }

  /// Membuat pesanan dari snapshot server terbaru; server mengosongkan cart.
  ///
  /// Hanya jalan bila quote sah untuk kombinasi terakhir. Cara pengambilan
  /// yang belum dipilih tetap berarti `pickup`, seperti sebelumnya, dan
  /// alamat tidak pernah ikut untuk pick up. Mengembalikan `order_number`
  /// dari respons RPC.
  ///
  /// Provider adalah penjaga klik dobel, bukan hanya tombol di halaman:
  /// pemanggil bersamaan menerima future checkout yang sama. Satu kunci
  /// idempotency mewakili satu niat checkout dan dipertahankan saat retry
  /// isi yang sama sesudah hasil tidak pasti; isi berubah berarti kunci
  /// baru. Kegagalan bisnis server membuang kunci agar percobaan sah
  /// berikutnya tidak terkunci.
  Future<String> checkout({String? phone}) {
    final inFlight = _checkoutInFlight;
    if (inFlight != null) return inFlight;

    late final Future<String> future;
    future = () async {
      try {
        return await _checkoutOnce(phone: phone);
      } finally {
        if (identical(_checkoutInFlight, future)) {
          _checkoutInFlight = null;
        }
      }
    }();
    _checkoutInFlight = future;
    return future;
  }

  Future<String> _checkoutOnce({String? phone}) async {
    final pending = _pendingCheckout;
    final current = state.value;

    // Hasil checkout sebelumnya tidak pasti dan keranjang server mungkin
    // sudah kosong karena pesanan sebenarnya tercipta. Kirim ulang payload
    // dan kunci yang sama; server mengembalikan pesanan lama tanpa
    // mengurangi stok lagi. Nomor berubah berarti niat berubah, jadi
    // pending lama dibuang dan alur normal menilai keranjang kini.
    if (pending != null &&
        (current == null || current.isEmpty) &&
        _normalizedPhone(phone) == pending.phone) {
      return _submitCheckout(pending);
    }
    if (pending != null &&
        (current == null || current.isEmpty) &&
        _normalizedPhone(phone) != pending.phone) {
      _pendingCheckout = null;
    }

    if (current == null || !current.canCheckout) {
      throw CheckoutFailed(
        current?.outletStatus?.isOpen == false
            ? 'Warung sedang tutup. Pesanan baru belum bisa dibuat, coba '
                  'lagi saat warung buka.'
            : 'Rincian pembayaran belum siap. Periksa keranjang lalu coba '
                  'lagi.',
      );
    }
    final cartRepository = _repository;
    final snapshot = await cartRepository.fetchCart();
    if (snapshot.items.isEmpty) {
      final retry = _pendingCheckout;
      if (retry != null && _normalizedPhone(phone) == retry.phone) {
        return _submitCheckout(retry);
      }
      if (retry != null) _pendingCheckout = null;
      throw const CheckoutFailed(
        'Keranjang masih kosong. Pilih menu terlebih dahulu.',
      );
    }
    if (_signature(snapshot) != _quotedSignature) {
      await _publishSnapshot(snapshot);
      throw const CheckoutFailed(
        'Keranjang berubah. Periksa rincian terbaru lalu coba lagi.',
      );
    }

    final items = [
      for (final item in snapshot.items)
        OrderItemSelection(
          menuId: item.menuId,
          quantity: item.quantity,
          note: _normalizedNote(item.note),
          options: [
            for (final option in item.options)
              OrderOptionSelection(
                optionId: option.optionId,
                quantity: option.quantity,
              ),
          ],
        ),
    ];
    final fulfillment = current.isDelivery ? 'delivery' : 'pickup';
    final paymentMethod = snapshot.paymentMethod ?? cartDefaultPaymentMethodId;
    final addressId = current.isDelivery ? snapshot.addressId : null;
    final note = _normalizedNote(snapshot.note);
    final normalizedPhone = _normalizedPhone(phone);
    final signature = checkoutRequestSignature(
      items: items,
      fulfillment: fulfillment,
      paymentMethod: paymentMethod,
      addressId: addressId,
      note: note,
      phone: normalizedPhone,
    );

    final previous = _pendingCheckout;
    final attempt = previous != null && previous.signature == signature
        ? previous
        : _PendingCheckout(
            clientRequestId: ref.read(checkoutRequestIdGeneratorProvider)(),
            signature: signature,
            items: items,
            fulfillment: fulfillment,
            paymentMethod: paymentMethod,
            addressId: addressId,
            note: note,
            phone: normalizedPhone,
            userId: ref.read(sessionProvider)?.id,
          );
    return _submitCheckout(attempt);
  }

  Future<String> _submitCheckout(_PendingCheckout attempt) async {
    _pendingCheckout = attempt;
    final result = await () async {
      try {
        return await ref
            .read(orderRepositoryProvider)
            .createOrder(
              items: attempt.items,
              fulfillment: attempt.fulfillment,
              paymentMethod: attempt.paymentMethod,
              clientRequestId: attempt.clientRequestId,
              addressId: attempt.addressId,
              note: attempt.note,
            );
      } on CheckoutFailed {
        // Penolakan bisnis berarti server menilai request ini dan tidak
        // membuat pesanan: stok habis, outlet tutup, konflik kunci, dan
        // sejenisnya. Kunci dibuang supaya perbaikan isi atau percobaan
        // sah berikutnya memakai niat baru.
        if (identical(_pendingCheckout, attempt)) {
          _pendingCheckout = null;
        }
        rethrow;
      } on ValidationFailed {
        if (identical(_pendingCheckout, attempt)) {
          _pendingCheckout = null;
        }
        rethrow;
      } on PermissionDenied {
        if (identical(_pendingCheckout, attempt)) {
          _pendingCheckout = null;
        }
        rethrow;
      }
      // NetworkFailure/UnknownFailure/AuthRequired mempertahankan pending:
      // hasil request belum pasti atau sesi perlu dipulihkan, jadi retry
      // isi yang sama wajib memakai kunci yang sama.
    }();

    _pendingCheckout = null;
    _lastCheckoutIdempotencyApplied = result.idempotencyApplied;

    // Order sudah dibuat; gagal refresh cart tidak boleh menggagalkan checkout.
    try {
      await _publishSnapshot(await _repository.fetchCart());
    } catch (_) {}
    return result.orderNumber;
  }

  String? _normalizedNote(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  String? _normalizedPhone(String? value) => _normalizedNote(value);

  Future<void> clear() async {
    _pendingCheckout = null;
    _invalidateQuote();
    await _repository.clear();
    if (!ref.mounted) return;
    await _publishSnapshot(await _repository.fetchCart());
  }

  /// Item aktif, dipakai halaman edit untuk mengisi pilihan awal.
  CartLineItem? itemById(String id) {
    for (final item in state.value?.items ?? const <CartLineItem>[]) {
      if (item.id == id) return item;
    }
    return null;
  }

  Future<void> _apply(
    Future<CartSnapshot> Function(CartRepository repository) action,
  ) async {
    // Quote lama gugur sejak perubahan dimulai, bukan setelah server menjawab.
    _invalidateQuote();
    final CartSnapshot snapshot;
    try {
      snapshot = await action(_repository);
    } catch (_) {
      // Perubahan gagal: pulihkan quote untuk isi server yang sebenarnya,
      // lalu teruskan kegagalan aslinya ke pemanggil.
      try {
        await _publishSnapshot(await _repository.fetchCart());
      } catch (_) {}
      rethrow;
    }
    if (!ref.mounted) return;
    await _publishSnapshot(snapshot);
  }

  void _invalidateQuote() {
    _quoteSequence++;
    _quotedSignature = null;
    final current = state.value;
    if (current == null || current.isEmpty) return;
    state = AsyncData(
      current.copyWith(
        clearQuote: true,
        quoteLoading: true,
        clearQuoteError: true,
      ),
    );
  }

  bool _needsQuote(CartState cart) =>
      !cart.isEmpty && (!cart.isDelivery || cart.addressId != null);

  /// Tampilkan snapshot, lalu quote-nya bila masih quote yang terakhir diminta.
  Future<void> _publishSnapshot(CartSnapshot snapshot) async {
    final sequence = ++_quoteSequence;
    _quotedSignature = null;
    final base = _toState(snapshot);
    state = AsyncData(base.copyWith(quoteLoading: _needsQuote(base)));
    if (!_needsQuote(base)) return;
    final quoted = await _quotedState(snapshot, base: base);
    if (!ref.mounted || sequence != _quoteSequence) return;
    if (quoted.quote != null) _quotedSignature = _signature(snapshot);
    state = AsyncData(quoted);
  }

  /// Quote tidak pernah menggagalkan mutasi keranjang yang sudah tersimpan;
  /// kegagalannya tinggal di state supaya tampil dan memblokir checkout.
  Future<CartState> _quotedState(
    CartSnapshot snapshot, {
    CartState? base,
  }) async {
    final cart = base ?? _toState(snapshot);
    if (!_needsQuote(cart)) return cart;
    try {
      final quote = await _repository.previewCheckout(
        fulfillment: cart.isDelivery ? 'delivery' : 'pickup',
        addressId: cart.isDelivery ? cart.addressId : null,
      );
      return cart.copyWith(
        quote: quote,
        quoteLoading: false,
        clearQuoteError: true,
      );
    } catch (error) {
      return cart.copyWith(
        clearQuote: true,
        quoteLoading: false,
        quoteError: cartFailureMessage(error),
      );
    }
  }

  String _signature(CartSnapshot snapshot) {
    final delivery =
        snapshot.fulfillment == 'delivery' && snapshot.outlet.deliveryEnabled;
    final items = [
      for (final item in snapshot.items)
        [
          item.id,
          item.menuId,
          item.quantity,
          item.unitPrice,
          item.note ?? '',
          for (final option in item.options)
            '${option.optionId}x${option.quantity}',
        ].join('|'),
    ]..sort();
    return [
      snapshot.outlet.status.isOpen ? 'outlet-open' : 'outlet-closed',
      delivery ? 'delivery' : 'pickup',
      if (delivery) snapshot.addressId ?? '',
      ...items,
    ].join(';');
  }

  CartState _toState(CartSnapshot snapshot) {
    final deliveryEnabled = snapshot.outlet.deliveryEnabled;
    return CartState(
      items: [for (final item in snapshot.items) _toLineItem(item)],
      paymentMethodId: snapshot.paymentMethod ?? cartDefaultPaymentMethodId,
      fulfillment: switch (snapshot.fulfillment) {
        'pickup' => FulfillmentMode.pickup,
        'delivery' when deliveryEnabled => FulfillmentMode.delivery,
        _ => FulfillmentMode.none,
      },
      addressId: snapshot.addressId,
      note: snapshot.note ?? '',
      outletName: snapshot.outlet.name,
      deliveryEnabled: deliveryEnabled,
      outletStatus: snapshot.outlet.status,
      qrisStaticPayload: snapshot.outlet.qrisStaticPayload,
    );
  }

  CartLineItem _toLineItem(CartItem item) {
    final options = item.options;
    return CartLineItem(
      id: item.id,
      menuId: item.menuId,
      name: item.name,
      imageSeed: item.slug,
      unitPrice: item.unitPrice,
      quantity: item.quantity,
      note: item.note,
      spiceLevel: _spiceLevel(options),
      temperature: _firstLabel(options, 'suhu'),
      toppingIds: [
        for (final option in options)
          if (option.groupSlug.startsWith('topping-')) option.optionSlug,
      ],
      kuahId: _firstSlug(options, 'kuah'),
      toppingQuantities: {
        for (final option in options)
          if (option.groupSlug.startsWith('topping-'))
            option.optionSlug: option.quantity,
      },
      optionLines: _optionLines(options),
      canEdit: options.isNotEmpty,
      isCustomize: options.any((option) => option.groupSlug == 'kuah'),
    );
  }

  int? _spiceLevel(List<CartOption> options) {
    for (final option in options) {
      if (!option.optionSlug.startsWith('level-')) continue;
      final level = int.tryParse(option.optionSlug.substring('level-'.length));
      if (level != null) return level;
    }
    return null;
  }

  String? _firstSlug(List<CartOption> options, String groupSlug) {
    for (final option in options) {
      if (option.groupSlug == groupSlug) return option.optionSlug;
    }
    return null;
  }

  String? _firstLabel(List<CartOption> options, String groupSlug) {
    for (final option in options) {
      if (option.groupSlug == groupSlug) return option.optionLabel;
    }
    return null;
  }

  List<CartItemOptionLine> _optionLines(List<CartOption> options) {
    final lines = <CartItemOptionLine>[];
    for (final option in options) {
      final value = option.quantity > 1
          ? '${option.optionLabel} (${option.quantity})'
          : option.optionLabel;
      if (lines.isNotEmpty && lines.last.label == option.groupLabel) {
        final previous = lines.removeLast();
        lines.add(
          CartItemOptionLine(
            label: previous.label,
            values: [...previous.values, value],
          ),
        );
      } else {
        lines.add(
          CartItemOptionLine(label: option.groupLabel, values: [value]),
        );
      }
    }
    return lines;
  }
}

final cartProvider = AsyncNotifierProvider<CartController, CartState>(
  CartController.new,
);
