import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/theme_context.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../models/order_record.dart';
import '../order_actions.dart';
import '../providers/orders_provider.dart';
import '../widgets/order_detail_actions.dart';
import '../widgets/order_detail_address_card.dart';
import '../widgets/order_detail_status_card.dart';
import '../widgets/order_detail_summary_card.dart';

/// Lebar maksimum konten agar tetap nyaman di handphone lebar/foldable.
const _maxContentWidth = 600.0;

/// Detail satu pesanan: status, rincian belanja, dan aksi lanjutan.
///
/// Status mengikuti stream pesanan; tarik ulang atau tombol "Perbarui
/// Status" memuat ulang dari server sebagai fallback.
class OrderDetailPage extends ConsumerWidget {
  const OrderDetailPage({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderAsync = ref.watch(orderDetailProvider(orderId));
    final spacing = context.spacing;

    void help() =>
        _showMessage(context, 'Pusat bantuan belum tersedia di prototype.');

    Future<void> refresh() async {
      ref.invalidate(orderDetailProvider(orderId));
      try {
        await ref.read(orderDetailProvider(orderId).future);
      } catch (_) {
        // Error tampil lewat state provider; tarik ulang tidak perlu pesan.
      }
    }

    final order = orderAsync.value;
    if (order == null) {
      if (orderAsync.hasError && orderAsync.error is! NotFound) {
        return Scaffold(
          appBar: _orderDetailAppBar(context, orderId: null, onHelp: help),
          body: AppEmptyState(
            icon: Icons.error_outline_rounded,
            title: 'Detail pesanan gagal dimuat',
            message: 'Periksa koneksi internet lalu coba lagi.',
            actionLabel: 'Coba Lagi',
            onAction: refresh,
          ),
        );
      }
      if (orderAsync.hasError) {
        return Scaffold(
          appBar: _orderDetailAppBar(context, orderId: null, onHelp: help),
          body: AppEmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'Pesanan tidak ditemukan',
            message: 'Pesanan ini tidak tersedia atau sudah dihapus.',
            actionLabel: 'Kembali ke Pesanan',
            onAction: () => context.go(AppRoutes.orders),
          ),
        );
      }
      return Scaffold(
        appBar: _orderDetailAppBar(context, orderId: null, onHelp: help),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: _orderDetailAppBar(context, orderId: order.id, onHelp: help),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxContentWidth),
            child: RefreshIndicator(
              onRefresh: refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(
                  spacing.margin,
                  spacing.lg,
                  spacing.margin,
                  spacing.xl,
                ),
                children: [
                  OrderDetailStatusCard(order: order),
                  if (order.fulfillment == OrderFulfillment.delivery &&
                      order.deliveryAddress != null) ...[
                    SizedBox(height: spacing.lg),
                    OrderDetailAddressCard(address: order.deliveryAddress!),
                  ],
                  SizedBox(height: spacing.lg),
                  OrderDetailSummaryCard(order: order),
                  SizedBox(height: spacing.lg),
                  OrderDetailActions(
                    status: order.status,
                    onPrimaryAction: () =>
                        _onPrimaryAction(context, ref, order, refresh),
                    onHelp: help,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

AppBar _orderDetailAppBar(
  BuildContext context, {
  required String? orderId,
  required VoidCallback onHelp,
}) {
  final scheme = Theme.of(context).colorScheme;
  final textTheme = Theme.of(context).textTheme;
  final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.5;

  return AppBar(
    toolbarHeight: largeText ? 72 : 64,
    titleSpacing: 0,
    shape: Border(
      bottom: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
    ),
    leading: IconButton(
      onPressed: () => _back(context),
      tooltip: 'Kembali',
      icon: const Icon(Icons.arrow_back_rounded),
    ),
    title: orderId == null
        ? const Text(
            'Detail Pesanan',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          )
        : FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Semantics(
              header: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Detail Pesanan',
                    maxLines: 1,
                    style: textTheme.titleLarge,
                  ),
                  Text(
                    '#$orderId',
                    maxLines: 1,
                    style: textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
    actions: [
      IconButton(
        onPressed: onHelp,
        tooltip: 'Bantuan pesanan',
        icon: Icon(Icons.help_outline_rounded, color: scheme.onSurfaceVariant),
      ),
    ],
  );
}

void _back(BuildContext context) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(AppRoutes.orders);
  }
}

void _onPrimaryAction(
  BuildContext context,
  WidgetRef ref,
  OrderRecord order,
  Future<void> Function() refresh,
) {
  if (order.isActive) {
    refresh();
    return;
  }
  addOrderItemsToCart(ref, order);
  context.push(AppRoutes.cart);
}

void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
