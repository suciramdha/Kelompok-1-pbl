import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/repositories/supabase_cart_repository.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/entities/cart_option.dart';
import '../../domain/entities/cart_snapshot.dart';
import '../../domain/entities/checkout_quote.dart';
import '../../domain/repositories/cart_repository.dart';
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

class CartController extends AsyncNotifier<CartState> {
  CartRepository get _repository => ref.read(cartRepositoryProvider);

  /// Naik setiap quote dibatalkan atau diminta lagi, supaya respons quote
  /// lama yang datang terlambat tidak menimpa quote yang lebih baru.
  int _quoteSequence = 0;

  /// Kombinasi keranjang yang dibuktikan quote saat ini.
  String? _quotedSignature;

  @override
  Future<CartState> build() async {
    _quotedSignature = null;
    final session = ref.watch(sessionProvider);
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
  Future<String> checkout() async {
    final current = state.value;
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

    final orderNumber = await ref
        .read(orderRepositoryProvider)
        .createOrder(
          items: [
            for (final item in snapshot.items)
              OrderItemSelection(
                menuId: item.menuId,
                quantity: item.quantity,
                note: item.note,
                options: [
                  for (final option in item.options)
                    OrderOptionSelection(
                      optionId: option.optionId,
                      quantity: option.quantity,
                    ),
                ],
              ),
          ],
          fulfillment: current.isDelivery ? 'delivery' : 'pickup',
          paymentMethod: snapshot.paymentMethod ?? cartDefaultPaymentMethodId,
          addressId: current.isDelivery ? snapshot.addressId : null,
          note: snapshot.note,
        );

    // Order sudah dibuat; gagal refresh cart tidak boleh menggagalkan checkout.
    try {
      await _publishSnapshot(await cartRepository.fetchCart());
    } catch (_) {}
    return orderNumber;
  }

  Future<void> clear() async {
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
