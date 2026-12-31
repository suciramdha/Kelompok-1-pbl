import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'dart:async';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/theme_context.dart';
import '../../../../core/ui/app_button.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../address/domain/entities/saved_address.dart';
import '../../../address/presentation/providers/address_provider.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../orders/presentation/providers/orders_provider.dart';
import '../../../outlet/presentation/providers/outlet_providers.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../models/cart_address.dart';
import '../models/cart_line_item.dart';
import '../models/cart_payment_option.dart';
import '../providers/cart_provider.dart';
import '../widgets/cart_address_card.dart';
import '../widgets/cart_checkout_bar.dart';
import '../widgets/cart_fulfillment_card.dart';
import '../widgets/cart_item_tile.dart';
import '../widgets/cart_phone_card.dart';
import '../widgets/cart_saved_address_sheet.dart';
import '../widgets/cart_section_card.dart';
import '../widgets/driver_note_card.dart';
import '../widgets/cart_item_note_sheet.dart';
import '../widgets/order_summary.dart';
import '../widgets/payment_method_card.dart';

class CartPage extends ConsumerStatefulWidget {
  const CartPage({super.key});

  @override
  ConsumerState<CartPage> createState() => _CartPageState();
}

class _CartPageState extends ConsumerState<CartPage> {
  final TextEditingController _driverNoteController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final FocusNode _phoneFocusNode = FocusNode();
  final GlobalKey<FormState> _phoneFormKey = GlobalKey<FormState>();
  Timer? _driverNoteTimer;
  bool _hydratingNote = false;
  bool _noteHydrated = false;
  bool _phoneHydrated = false;
  bool _submitAttempted = false;

  /// Pasangan alamat lama ke utama yang sudah dicoba disinkronkan, supaya
  /// kegagalan tulis tidak diulang pada setiap build.
  String? _addressSyncKey;

  @override
  void initState() {
    super.initState();
    _driverNoteController.addListener(_scheduleNoteSave);
    // Checkout yang baru tampil tidak boleh memakai status outlet/quote
    // basi dari snapshot keranjang lama.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _refreshCartSilently();
    });
  }

  bool _refreshingCart = false;

  void _refreshCartSilently() {
    if (_refreshingCart) return;
    _refreshingCart = true;
    unawaited(
      ref
          .read(cartProvider.notifier)
          .refresh()
          .catchError((_) {})
          .whenComplete(() => _refreshingCart = false),
    );
  }

  @override
  void dispose() {
    _driverNoteTimer?.cancel();
    _driverNoteController.dispose();
    _phoneController.dispose();
    _phoneFocusNode.dispose();
    super.dispose();
  }

  void _hydrateNote(String note) {
    if (_noteHydrated) return;
    _noteHydrated = true;
    _hydratingNote = true;
    _driverNoteController.text = note;
    _hydratingNote = false;
  }

  void _hydratePhone(String phone) {
    if (_phoneHydrated) return;
    _phoneHydrated = true;
    if (_phoneController.text.isNotEmpty) return;
    _phoneController.text = phone;
  }

  void _scheduleNoteSave() {
    if (_hydratingNote) return;
    _driverNoteTimer?.cancel();
    _driverNoteTimer = Timer(const Duration(milliseconds: 600), () {
      if (!mounted) return;
      unawaited(
        ref
            .read(cartProvider.notifier)
            .setNote(_driverNoteController.text)
            .catchError((_) {}),
      );
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  Future<void> _confirmRemoveItem(CartLineItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          title: const Text('Hapus item?'),
          content: Text('${item.name} akan dihapus dari keranjang.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: scheme.error),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref.read(cartProvider.notifier).removeItem(item.id);
      if (!mounted) return;
      _showMessage('Item dihapus dari keranjang.');
    } catch (_) {
      if (!mounted) return;
      _showMessage('Gagal menghapus item. Coba lagi.');
    }
  }

  Future<void> _openItemNoteDrawer(CartLineItem item) async {
    final note = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(context.radius.xl),
        ),
      ),
      builder: (context) => CartItemNoteSheet(initialNote: item.note ?? ''),
    );
    if (note == null || !mounted) return;
    try {
      await ref.read(cartProvider.notifier).setItemNote(item.id, note);
    } catch (_) {
      if (!mounted) return;
      _showMessage('Gagal menyimpan catatan item. Coba lagi.');
    }
  }

  Future<void> _openItemEditor(CartLineItem item) async {
    final basePath = item.isCustomize
        ? AppRoutes.customizePath(item.menuId)
        : AppRoutes.menuPath(item.menuId);
    final location = Uri(
      path: basePath,
      queryParameters: {'edit': item.id},
    ).toString();
    final saved = await context.push<bool>(location);
    if (saved != true || !mounted) return;
    _showMessage('Perubahan ${item.name} disimpan.');
  }

  Future<void> _setQuantity(String id, int quantity) async {
    try {
      await ref.read(cartProvider.notifier).setQuantity(id, quantity);
    } catch (_) {
      if (!mounted) return;
      _showMessage('Gagal memperbarui jumlah. Coba lagi.');
    }
  }

  Future<void> _selectPayment(String id) async {
    try {
      await ref.read(cartProvider.notifier).selectPaymentMethod(id);
    } catch (_) {
      if (!mounted) return;
      _showMessage('Gagal memperbarui pembayaran. Coba lagi.');
    }
  }

  Future<void> _selectFulfillment(
    FulfillmentMode mode, {
    String? defaultAddressId,
  }) async {
    try {
      await ref
          .read(cartProvider.notifier)
          .selectFulfillment(mode, defaultAddressId: defaultAddressId);
    } catch (_) {
      if (!mounted) return;
      _showMessage('Gagal memperbarui opsi pengambilan. Coba lagi.');
    }
  }

  Future<void> _selectAddress(String addressId) async {
    try {
      await ref.read(cartProvider.notifier).setAddress(addressId);
    } catch (_) {
      if (!mounted) return;
      _showMessage('Gagal memperbarui alamat pengantaran. Coba lagi.');
    }
  }

  /// Delivery tanpa alamat terpilih yang masih ada memakai alamat utama,
  /// ditulis ke keranjang supaya quote dan checkout memakai alamat sama.
  void _ensureDeliveryAddress(CartState cart, List<SavedAddress> addresses) {
    if (!cart.isDelivery || _addressById(addresses, cart.addressId) != null) {
      return;
    }
    final primary = _primaryOf(addresses);
    if (primary == null) return;
    final key = '${cart.addressId}->${primary.id}';
    if (_addressSyncKey == key) return;
    _addressSyncKey = key;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_selectAddress(primary.id));
    });
  }

  Future<void> _chooseAddress(
    List<SavedAddress> addresses,
    String? selectedId,
  ) async {
    if (addresses.isEmpty) {
      await context.push(AppRoutes.profileAddressNew);
      return;
    }
    final choice = await showModalBottomSheet<CartAddressChoice>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(context.radius.xl),
        ),
      ),
      builder: (context) =>
          CartSavedAddressSheet(addresses: addresses, selectedId: selectedId),
    );
    if (choice == null || !mounted) return;
    if (choice.isAdd) {
      await context.push(AppRoutes.profileAddressNew);
    } else if (choice.isManage) {
      await context.push(AppRoutes.profileAddresses);
    } else if (choice.addressId != null) {
      await _selectAddress(choice.addressId!);
    }
  }

  void _retryQuote() {
    // Kegagalan terbaru tampil di rincian pembayaran, bukan snackbar kedua.
    unawaited(ref.read(cartProvider.notifier).retryQuote().catchError((_) {}));
  }

  void _addMoreMenu() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  bool _checkingOut = false;

  Future<void> _checkout() async {
    if (_checkingOut) return;
    // Kunci sejak ketukan pertama, sebelum await nomor handphone apa pun.
    setState(() {
      _checkingOut = true;
      _submitAttempted = true;
    });
    try {
      if (ref.read(sessionProvider) == null) return;
      if (!(ref.read(cartProvider).value?.canCheckout ?? false)) return;
      if (!(_phoneFormKey.currentState?.validate() ?? false)) return;

      final phone = _phoneController.text.trim();
      final currentPhone = ref.read(profileProvider).value?.phone ?? '';
      if (phone != currentPhone) {
        try {
          await ref.read(profileProvider.notifier).savePhone(phone);
        } catch (_) {
          if (!mounted) return;
          _showMessage('Gagal menyimpan nomor handphone. Coba lagi.');
          return;
        }
      }
      if (!mounted) return;

      final paymentMethodId =
          ref.read(cartProvider).value?.paymentMethodId ??
          cartDefaultPaymentMethodId;
      final orderNumber = await ref
          .read(cartProvider.notifier)
          .checkout(phone: phone);
      ref.invalidate(ordersProvider);
      if (!mounted) return;
      if (paymentMethodId == 'qris') {
        context.push(AppRoutes.qrisPaymentPath(orderNumber));
      } else {
        context.push(AppRoutes.trackingPath(orderNumber));
      }
    } catch (error) {
      if (!mounted) return;
      _showMessage(cartFailureMessage(error));
    } finally {
      if (mounted) setState(() => _checkingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Bila owner menutup/membuka outlet saat checkout sedang tampil,
    // segarkan snapshot keranjang agar banner dan tombol checkout ikut
    // berubah tanpa reload. Server tetap gerbang terakhir.
    ref.listen(outletStatusProvider, (previous, next) {
      final status = next.value;
      final cartStatus = ref.read(cartProvider).value?.outletStatus;
      if (status == null || cartStatus == null) return;
      if (status.isOpen == cartStatus.isOpen &&
          status.label == cartStatus.label) {
        return;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _refreshCartSilently();
      });
    });
    final cartAsync = ref.watch(cartProvider);
    final cart = cartAsync.value;
    if (cart != null) _hydrateNote(cart.note);
    final profileAsync = ref.watch(profileProvider);
    if (profileAsync.value != null) {
      _hydratePhone(profileAsync.value?.phone ?? '');
    }
    final addressesAsync = ref.watch(addressProvider);
    final addresses = addressesAsync.value;
    if (cart != null && addresses != null) {
      _ensureDeliveryAddress(cart, addresses);
    }
    final address = _cartAddressFrom(
      addresses == null ? null : _addressById(addresses, cart?.addressId),
    );
    final scheme = Theme.of(context).colorScheme;
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.5;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: largeText ? 72 : 64,
        titleSpacing: 0,
        shape: Border(
          bottom: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
        leading: IconButton(
          onPressed: _back,
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text(
          'Keranjang & Checkout',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            onPressed: () =>
                _showMessage('Pusat bantuan belum tersedia di prototype.'),
            tooltip: 'Bantuan',
            icon: Icon(
              Icons.help_outline_rounded,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      body: _buildBody(cartAsync, cart, address, addressesAsync),
      bottomNavigationBar: cart == null || cart.isEmpty
          ? null
          : CartCheckoutBar(
              total: cart.quote?.total,
              isLoading: _checkingOut || cart.quoteLoading,
              onCheckout: cart.canCheckout && !_checkingOut ? _checkout : null,
            ),
    );
  }

  Widget _buildBody(
    AsyncValue<CartState> cartAsync,
    CartState? cart,
    CartAddress? address,
    AsyncValue<List<SavedAddress>> addressesAsync,
  ) {
    if (cart == null) {
      if (cartAsync.hasError) {
        return AppEmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Keranjang gagal dimuat',
          message: 'Periksa koneksi internet lalu coba lagi.',
          actionLabel: 'Coba Lagi',
          onAction: () => ref.invalidate(cartProvider),
        );
      }
      return const Center(child: CircularProgressIndicator());
    }

    if (cart.isEmpty) {
      return AppEmptyState(
        icon: Icons.shopping_bag_outlined,
        title: 'Keranjang masih kosong',
        message: 'Yuk pilih menu favoritmu dulu.',
        actionLabel: 'Kembali ke Beranda',
        onAction: () => context.go(AppRoutes.home),
      );
    }

    return _CartContent(
      cart: cart,
      address: address,
      formKey: _phoneFormKey,
      submitAttempted: _submitAttempted,
      driverNoteController: _driverNoteController,
      phoneController: _phoneController,
      phoneFocusNode: _phoneFocusNode,
      onQuantityChanged: _setQuantity,
      onRemoveRequested: _confirmRemoveItem,
      onEditItemOptions: _openItemEditor,
      onEditItemNote: _openItemNoteDrawer,
      onAddMore: _addMoreMenu,
      addressLoading: addressesAsync.value == null && !addressesAsync.hasError,
      addressError: addressesAsync.value == null && addressesAsync.hasError,
      onRetryAddresses: () => ref.invalidate(addressProvider),
      onEditAddress: () =>
          _chooseAddress(addressesAsync.value ?? const [], cart.addressId),
      onRetryQuote: _retryQuote,
      onSelectPayment: _selectPayment,
      onSelectFulfillment: (mode) => _selectFulfillment(
        mode,
        defaultAddressId: _primaryOf(addressesAsync.value ?? const [])?.id,
      ),
    );
  }
}

SavedAddress? _addressById(List<SavedAddress> addresses, String? id) {
  for (final address in addresses) {
    if (address.id == id) return address;
  }
  return null;
}

SavedAddress? _primaryOf(List<SavedAddress> addresses) {
  for (final address in addresses) {
    if (address.isPrimary) return address;
  }
  return addresses.isEmpty ? null : addresses.first;
}

/// Petakan alamat terpilih ke model tampilan kartu alamat Cart.
CartAddress? _cartAddressFrom(SavedAddress? selected) {
  if (selected == null) return null;

  final detail = selected.detail.trim();
  final note = selected.note.trim();
  final combinedNote = [
    detail,
    note,
  ].where((value) => value.isNotEmpty).join(' • ');

  return CartAddress(
    label: selected.label,
    tag: selected.isPrimary ? 'Alamat Utama' : 'Alamat',
    address: selected.addressLine,
    note: combinedNote,
  );
}

class _CartContent extends StatelessWidget {
  const _CartContent({
    required this.cart,
    required this.address,
    required this.formKey,
    required this.submitAttempted,
    required this.driverNoteController,
    required this.phoneController,
    required this.phoneFocusNode,
    required this.onQuantityChanged,
    required this.onRemoveRequested,
    required this.onEditItemOptions,
    required this.onEditItemNote,
    required this.onAddMore,
    required this.addressLoading,
    required this.addressError,
    required this.onRetryAddresses,
    required this.onEditAddress,
    required this.onRetryQuote,
    required this.onSelectPayment,
    required this.onSelectFulfillment,
  });

  final CartState cart;
  final CartAddress? address;
  final GlobalKey<FormState> formKey;
  final bool submitAttempted;
  final TextEditingController driverNoteController;
  final TextEditingController phoneController;
  final FocusNode phoneFocusNode;
  final void Function(String id, int quantity) onQuantityChanged;
  final ValueChanged<CartLineItem> onRemoveRequested;
  final ValueChanged<CartLineItem> onEditItemOptions;
  final ValueChanged<CartLineItem> onEditItemNote;
  final VoidCallback onAddMore;
  final bool addressLoading;
  final bool addressError;
  final VoidCallback onRetryAddresses;
  final VoidCallback onEditAddress;
  final VoidCallback onRetryQuote;
  final ValueChanged<String> onSelectPayment;
  final ValueChanged<FulfillmentMode> onSelectFulfillment;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;

    return SafeArea(
      top: false,
      bottom: false,
      child: Form(
        key: formKey,
        autovalidateMode: submitAttempted
            ? AutovalidateMode.onUserInteraction
            : AutovalidateMode.disabled,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.symmetric(
            horizontal: spacing.margin,
            vertical: spacing.lg,
          ),
          children: [
            if (cart.outletStatus != null) ...[
              _OutletStatusCard(cart: cart),
              SizedBox(height: spacing.md),
            ],
            CartFulfillmentCard(
              mode: cart.fulfillment,
              deliveryEnabled: cart.deliveryEnabled,
              onChanged: onSelectFulfillment,
            ),
            if (cart.isDelivery) ...[
              SizedBox(height: spacing.md),
              if (addressLoading)
                const _AddressStatusCard.loading()
              else if (addressError)
                _AddressStatusCard.error(onRetry: onRetryAddresses)
              else
                CartAddressCard(address: address, onEdit: onEditAddress),
            ],
            SizedBox(height: spacing.md),
            CartSectionCard(
              icon: Icons.restaurant_menu_rounded,
              title: 'Pesanan Kamu (${cart.lineCount} Menu)',
              children: [
                for (final item in cart.items)
                  CartItemTile(
                    item: item,
                    onQuantityChanged: (quantity) =>
                        onQuantityChanged(item.id, quantity),
                    onRemoveRequested: () => onRemoveRequested(item),
                    onEditTap: item.canEdit
                        ? () => onEditItemOptions(item)
                        : null,
                    onNoteTap: () => onEditItemNote(item),
                  ),
                AppButton(
                  label: 'Tambah Menu Lainnya',
                  variant: AppButtonVariant.secondary,
                  icon: Icons.add_circle_outline_rounded,
                  expand: true,
                  onPressed: onAddMore,
                ),
              ],
            ),
            if (cart.isDelivery) ...[
              SizedBox(height: spacing.md),
              DriverNoteCard(controller: driverNoteController, maxLength: 120),
            ],
            SizedBox(height: spacing.md),
            CartPhoneCard(
              controller: phoneController,
              focusNode: phoneFocusNode,
            ),
            SizedBox(height: spacing.md),
            PaymentMethodCard(
              options: cartPaymentOptionsFor(isDelivery: cart.isDelivery),
              selectedId: cart.paymentMethodId,
              onSelect: onSelectPayment,
            ),
            SizedBox(height: spacing.md),
            OrderSummary(cart: cart, onRetryQuote: onRetryQuote),
          ],
        ),
      ),
    );
  }
}

/// Keadaan alamat delivery saat daftar tersimpan dimuat atau gagal dimuat.
class _AddressStatusCard extends StatelessWidget {
  const _AddressStatusCard.loading() : onRetry = null;
  const _AddressStatusCard.error({required this.onRetry});

  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final retry = onRetry;

    if (retry == null) {
      return CartCardSurface(
        child: Semantics(
          liveRegion: true,
          child: Row(
            children: [
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: scheme.primary,
                ),
              ),
              SizedBox(width: spacing.sm),
              Expanded(
                child: Text(
                  'Memuat alamat pengantaran...',
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return CartCardSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Alamat gagal dimuat. Periksa koneksi internet lalu coba lagi.',
            style: textTheme.bodyMedium?.copyWith(color: scheme.error),
          ),
          SizedBox(height: spacing.md),
          AppButton(
            label: 'Coba Lagi',
            variant: AppButtonVariant.secondary,
            expand: true,
            onPressed: retry,
          ),
        ],
      ),
    );
  }
}

/// Status jam outlet dari server di atas checkout.
///
/// Tombol checkout juga nonaktif saat tutup lewat `CartState.canCheckout`;
/// kartu ini menjelaskan alasannya, bukan satu-satunya pengaman.
class _OutletStatusCard extends StatelessWidget {
  const _OutletStatusCard({required this.cart});

  final CartState cart;

  @override
  Widget build(BuildContext context) {
    final status = cart.outletStatus!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final foreground = status.isOpen
        ? scheme.onSecondaryContainer
        : scheme.onErrorContainer;
    return CartCardSurface(
      child: Semantics(
        liveRegion: true,
        label: '${status.label}. ${status.detailLabel}',
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              status.isOpen
                  ? Icons.storefront_rounded
                  : Icons.storefront_outlined,
              color: foreground,
            ),
            SizedBox(width: spacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    status.label,
                    style: textTheme.titleSmall?.copyWith(
                      color: foreground,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: spacing.xs),
                  Text(
                    status.isOpen
                        ? status.detailLabel
                        : '${status.detailLabel} Keranjangmu tetap tersimpan.',
                    style: textTheme.bodySmall?.copyWith(color: foreground),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
