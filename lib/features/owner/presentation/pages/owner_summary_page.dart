import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/theme_context.dart';
import '../../../../core/ui/app_button.dart';
import '../../../../core/utils/rupiah.dart';
import '../../../kasir/presentation/widgets/kasir_order_card.dart';
import '../../../orders/domain/entities/placed_order.dart';
import '../../domain/entities/owner_models.dart';
import '../models/owner_stats.dart';
import '../providers/owner_providers.dart';
import '../widgets/owner_widgets.dart';

class OwnerSummaryPage extends ConsumerWidget {
  const OwnerSummaryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapshotAsync = ref.watch(ownerSnapshotProvider);
    final ordersAsync = ref.watch(ownerOrdersProvider);
    final snapshot = snapshotAsync.value;
    final orders = ordersAsync.value;

    return OwnerShell(
      section: OwnerSection.summary,
      child: Builder(
        builder: (context) {
          if (snapshot == null || orders == null) {
            final error = snapshotAsync.hasError
                ? snapshotAsync.error
                : ordersAsync.hasError
                ? ordersAsync.error
                : null;
            if (error != null) {
              return OwnerAsyncBody<OwnerSnapshot>(
                value: AsyncError(error, StackTrace.current),
                loadingLabel: 'Memuat ringkasan owner…',
                errorTitle: 'Ringkasan gagal dimuat',
                onRetry: () => refreshOwnerData(ref),
                builder: (_) => const SizedBox.shrink(),
              );
            }
            return const Center(child: CircularProgressIndicator());
          }
          return _SummaryBody(snapshot: snapshot, orders: orders);
        },
      ),
    );
  }
}

class _SummaryBody extends ConsumerWidget {
  const _SummaryBody({required this.snapshot, required this.orders});

  final OwnerSnapshot snapshot;
  final List<PlacedOrder> orders;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final spacing = context.spacing;
    final today = OwnerReportStats.fromOrders(
      orders,
      period: OwnerReportPeriod.today,
    );
    final operational = OwnerOperationalCounts.fromOrders(orders);
    final outlet = snapshot.outlet;
    final recent = [...orders]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return OwnerScrollBody(
      onRefresh: () async {
        refreshOwnerData(ref);
        await Future.wait([
          ref.read(ownerSnapshotProvider.future),
          ref.read(ownerOrdersProvider.future),
        ]);
      },
      children: [
        OwnerHeroCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Omzet lunas hari ini',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: Colors.white.withValues(alpha: 0.82),
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.2,
                ),
              ),
              SizedBox(height: spacing.sm),
              Text(
                formatRupiah(today.omzetLunas),
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                ),
              ),
              SizedBox(height: spacing.xs),
              Text(
                '${today.paidCount} nota lunas dari ${today.createdCount} '
                'pesanan masuk hari ini.',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: Colors.white.withValues(alpha: 0.88)),
              ),
            ],
          ),
        ),
        SizedBox(height: spacing.lg),
        const OwnerSectionTitle(
          title: 'Hari ini',
          subtitle: 'Omzet hanya dihitung dari pesanan yang sudah lunas.',
        ),
        SizedBox(height: spacing.md),
        OwnerStatGrid(
          stats: [
            OwnerStat(
              label: 'Nota lunas',
              value: '${today.paidCount}',
              icon: Icons.receipt_long_rounded,
            ),
            OwnerStat(
              label: 'Pesanan masuk',
              value: '${today.createdCount}',
              icon: Icons.inbox_rounded,
            ),
            OwnerStat(
              label: 'Selesai',
              value: '${today.completedCount}',
              icon: Icons.check_circle_rounded,
            ),
            OwnerStat(
              label: 'Dibatalkan',
              value: '${today.cancelledCount}',
              icon: Icons.cancel_rounded,
            ),
            OwnerStat(
              label: 'Belum bayar',
              value: '${today.unpaidCount}',
              icon: Icons.payments_outlined,
            ),
            OwnerStat(
              label: 'Menunggu konfirmasi',
              value: '${today.waitingConfirmationCount}',
              icon: Icons.hourglass_top_rounded,
            ),
          ],
        ),
        SizedBox(height: spacing.xl),
        const OwnerSectionTitle(
          title: 'Operasional sekarang',
          subtitle: 'Pesanan aktif lintas hari yang masih perlu diproses.',
        ),
        SizedBox(height: spacing.md),
        OwnerStatGrid(
          stats: [
            OwnerStat(
              label: 'Menunggu dimasak',
              value: '${operational.waitingCooking}',
              icon: Icons.soup_kitchen_outlined,
              onTap: () => context.go(AppRoutes.kasir),
            ),
            OwnerStat(
              label: 'Sedang dimasak',
              value: '${operational.cooking}',
              icon: Icons.soup_kitchen_rounded,
              onTap: () => context.go(AppRoutes.kasir),
            ),
            OwnerStat(
              label: 'Siap ambil',
              value: '${operational.ready}',
              icon: Icons.storefront_rounded,
              onTap: () => context.go(AppRoutes.kasir),
            ),
            OwnerStat(
              label: 'Sedang diantar',
              value: '${operational.delivering}',
              icon: Icons.delivery_dining_rounded,
              onTap: () => context.go(AppRoutes.kasir),
            ),
          ],
        ),
        SizedBox(height: spacing.xl),
        const OwnerSectionTitle(title: 'Aksi cepat'),
        SizedBox(height: spacing.md),
        Wrap(
          spacing: spacing.sm,
          runSpacing: spacing.sm,
          children: [
            AppButton(
              label: 'Tambah Menu',
              icon: Icons.add_rounded,
              onPressed: () => context.push(AppRoutes.ownerMenuNew),
            ),
            AppButton(
              label: 'Lihat Menu Habis',
              icon: Icons.remove_shopping_cart_rounded,
              variant: AppButtonVariant.secondary,
              onPressed: () => context.go(AppRoutes.ownerMenuSoldOutPath()),
            ),
            AppButton(
              label: 'Mode Kasir',
              icon: Icons.point_of_sale_rounded,
              variant: AppButtonVariant.secondary,
              onPressed: () => context.go(AppRoutes.kasir),
            ),
            AppButton(
              label: 'Laporan',
              icon: Icons.bar_chart_rounded,
              variant: AppButtonVariant.secondary,
              onPressed: () => context.go(AppRoutes.ownerReports),
            ),
          ],
        ),
        SizedBox(height: spacing.xl),
        const OwnerSectionTitle(title: 'Katalog & outlet'),
        SizedBox(height: spacing.md),
        OwnerStatGrid(
          stats: [
            OwnerStat(
              label: 'Total menu',
              value: '${snapshot.menus.length}',
              icon: Icons.restaurant_menu_rounded,
              onTap: () => context.go(AppRoutes.ownerMenu),
            ),
            OwnerStat(
              label: 'Menu habis',
              value: '${snapshot.soldOutMenuCount}',
              icon: Icons.remove_shopping_cart_rounded,
              onTap: () => context.go(AppRoutes.ownerMenuSoldOutPath()),
            ),
            OwnerStat(
              label: 'Kategori nonaktif',
              value: '${snapshot.categories.where((c) => !c.isActive).length}',
              icon: Icons.category_outlined,
              onTap: () => context.go(AppRoutes.ownerCategories),
            ),
            OwnerStat(
              label: 'Opsi nonaktif',
              value: '${snapshot.options.where((o) => !o.isActive).length}',
              icon: Icons.tune_rounded,
              onTap: () => context.go(AppRoutes.ownerOptions),
            ),
          ],
        ),
        SizedBox(height: spacing.md),
        OwnerCard(
          child: outlet == null
              ? const Text('Data outlet belum tersedia.')
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            outlet.name,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                        OwnerBadge(
                          label: outlet.status.label,
                          tone: outlet.status.isOpen
                              ? OwnerBadgeTone.success
                              : OwnerBadgeTone.danger,
                        ),
                      ],
                    ),
                    SizedBox(height: spacing.sm),
                    Text(
                      '${outlet.status.detailLabel} · '
                      '${outlet.deliveryEnabled ? 'Delivery aktif' : 'Delivery nonaktif'} · '
                      'Ongkir ${formatRupiah(outlet.deliveryFeeFlat)} · '
                      'Biaya layanan ${formatRupiah(outlet.serviceFee)}',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
        ),
        SizedBox(height: spacing.xl),
        const OwnerSectionTitle(
          title: 'Menu terlaris hari ini',
          subtitle: 'Dari item pesanan yang sudah lunas.',
        ),
        SizedBox(height: spacing.md),
        if (today.bestSellers.isEmpty)
          const OwnerEmptyCard(
            icon: Icons.restaurant_menu_rounded,
            title: 'Belum ada penjualan lunas',
            message: 'Menu terlaris akan tampil setelah ada nota lunas.',
          )
        else
          OwnerCard(
            child: Column(
              children: [
                for (
                  var index = 0;
                  index < today.bestSellers.take(5).length;
                  index++
                ) ...[
                  if (index > 0) const Divider(),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: OwnerPalette.ink,
                      foregroundColor: Colors.white,
                      child: Text(
                        '${index + 1}',
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                    title: Text(today.bestSellers[index].name),
                    subtitle: Text(
                      '${today.bestSellers[index].quantity} terjual',
                    ),
                    trailing: Text(
                      formatRupiah(today.bestSellers[index].value),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ],
            ),
          ),
        SizedBox(height: spacing.xl),
        OwnerSectionTitle(
          title: 'Pesanan terbaru',
          action: TextButton(
            onPressed: () => context.go(AppRoutes.ownerReports),
            child: const Text('Lihat laporan'),
          ),
        ),
        SizedBox(height: spacing.md),
        if (recent.isEmpty)
          const OwnerEmptyCard(
            icon: Icons.receipt_long_outlined,
            title: 'Belum ada pesanan',
            message: 'Pesanan pelanggan akan tampil di sini.',
          )
        else
          for (final order in recent.take(5)) ...[
            _RecentOrderCard(order: order),
            SizedBox(height: spacing.md),
          ],
      ],
    );
  }
}

class _RecentOrderCard extends StatelessWidget {
  const _RecentOrderCard({required this.order});

  final PlacedOrder order;

  @override
  Widget build(BuildContext context) {
    return OwnerCard(
      padding: EdgeInsets.all(context.spacing.md),
      child: InkWell(
        onTap: () => context.push(AppRoutes.ownerReportDetailPath(order.id)),
        borderRadius: context.radius.lgRadius,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '#${order.orderNumber}',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  SizedBox(height: context.spacing.sm),
                  Wrap(
                    spacing: context.spacing.sm,
                    runSpacing: context.spacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      OwnerBadge(
                        label: kasirOrderStatusLabel(order),
                        tone: ownerOrderStatusTone(order.status),
                      ),
                      Text(
                        order.fulfillment == 'delivery' ? 'Delivery' : 'Pickup',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Text(
              formatRupiah(order.total),
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(width: context.spacing.sm),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    );
  }
}
