import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/theme_context.dart';
import '../../../../core/utils/rupiah.dart';
import '../../../../core/utils/wib_time.dart';
import '../../../kasir/presentation/pages/kasir_order_detail_page.dart';
import '../../../orders/domain/entities/placed_order.dart';
import '../models/owner_report_csv.dart';
import '../models/owner_stats.dart';
import '../services/owner_report_exporter.dart';
import '../providers/owner_providers.dart';
import '../widgets/owner_widgets.dart';

enum _PaymentFilter { all, paid, unpaid, waiting }

enum _FulfillmentFilter { all, pickup, delivery }

String ownerOrderStatusLabel(String status) => switch (status) {
  'pending' => 'Baru',
  'confirmed' => 'Menunggu Dimasak',
  'cooking' => 'Dimasak',
  'ready' => 'Siap Ambil',
  'delivering' => 'Diantar',
  'completed' => 'Selesai',
  'cancelled' => 'Dibatalkan',
  _ => status,
};

String ownerPaymentStatusLabel(String status) => switch (status) {
  'paid' => 'Lunas',
  'waiting_confirmation' => 'Menunggu Konfirmasi',
  'unpaid' => 'Belum Bayar',
  _ => status,
};

String ownerFulfillmentLabel(String fulfillment) =>
    fulfillment == 'delivery' ? 'Delivery' : 'Pickup';

class OwnerReportsPage extends ConsumerStatefulWidget {
  const OwnerReportsPage({super.key});

  @override
  ConsumerState<OwnerReportsPage> createState() => _OwnerReportsPageState();
}

class _OwnerReportsPageState extends ConsumerState<OwnerReportsPage> {
  final _searchController = TextEditingController();
  OwnerReportPeriod _period = OwnerReportPeriod.today;
  String _query = '';
  String? _status;
  _PaymentFilter _payment = _PaymentFilter.all;
  _FulfillmentFilter _fulfillment = _FulfillmentFilter.all;
  bool _exporting = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(ownerOrdersProvider);
    return OwnerShell(
      section: OwnerSection.reports,
      child: OwnerAsyncBody<List<PlacedOrder>>(
        value: ordersAsync,
        loadingLabel: 'Memuat laporan penjualan…',
        errorTitle: 'Laporan gagal dimuat',
        onRetry: () => ref.invalidate(ownerOrdersProvider),
        builder: (orders) {
          final stats = OwnerReportStats.fromOrders(orders, period: _period);
          final query = _query.trim().toLowerCase();
          final transactions = stats.orders.where((order) {
            final itemNames = order.items
                .map((item) => item.nameSnapshot.toLowerCase())
                .join(' ');
            final matchesQuery =
                query.isEmpty ||
                order.orderNumber.toLowerCase().contains(query) ||
                (order.customerName ?? '').toLowerCase().contains(query) ||
                itemNames.contains(query);
            final matchesStatus = _status == null || order.status == _status;
            final matchesPayment = switch (_payment) {
              _PaymentFilter.all => true,
              _PaymentFilter.paid => order.paymentStatus == 'paid',
              _PaymentFilter.unpaid => order.paymentStatus == 'unpaid',
              _PaymentFilter.waiting =>
                order.paymentStatus == 'waiting_confirmation',
            };
            final matchesFulfillment = switch (_fulfillment) {
              _FulfillmentFilter.all => true,
              _FulfillmentFilter.pickup => order.fulfillment == 'pickup',
              _FulfillmentFilter.delivery => order.fulfillment == 'delivery',
            };
            return matchesQuery &&
                matchesStatus &&
                matchesPayment &&
                matchesFulfillment;
          }).toList();

          return OwnerScrollBody(
            onRefresh: () async {
              ref.invalidate(ownerOrdersProvider);
              await ref.read(ownerOrdersProvider.future);
            },
            children: [
              OwnerChoiceChips<OwnerReportPeriod>(
                values: OwnerReportPeriod.values,
                selected: _period,
                labelFor: (period) => period.label,
                onSelected: (period) => setState(() => _period = period),
              ),
              SizedBox(height: context.spacing.lg),
              _OmzetHero(stats: stats, period: _period),
              SizedBox(height: context.spacing.lg),
              OwnerStatGrid(
                stats: [
                  OwnerStat(
                    label: 'Pesanan dibuat',
                    value: '${stats.createdCount}',
                    icon: Icons.receipt_long_rounded,
                  ),
                  OwnerStat(
                    label: 'Nota lunas',
                    value: '${stats.paidCount}',
                    icon: Icons.payments_rounded,
                  ),
                  OwnerStat(
                    label: 'Rata-rata nota lunas',
                    value: formatRupiah(stats.averagePaidNote),
                    icon: Icons.calculate_rounded,
                  ),
                  OwnerStat(
                    label: 'Selesai',
                    value: '${stats.completedCount}',
                    icon: Icons.check_circle_rounded,
                  ),
                  OwnerStat(
                    label: 'Dibatalkan',
                    value: '${stats.cancelledCount}',
                    icon: Icons.cancel_rounded,
                  ),
                  OwnerStat(
                    label: 'Belum bayar',
                    value: '${stats.unpaidCount}',
                    icon: Icons.money_off_rounded,
                  ),
                  OwnerStat(
                    label: 'Menunggu konfirmasi',
                    value: '${stats.waitingConfirmationCount}',
                    icon: Icons.hourglass_top_rounded,
                  ),
                ],
              ),
              SizedBox(height: context.spacing.lg),
              const OwnerSectionTitle(title: 'Rincian penjualan lunas'),
              SizedBox(height: context.spacing.md),
              OwnerCard(
                child: Column(
                  children: [
                    _ReportLine(
                      label: 'Pickup lunas',
                      value:
                          '${stats.pickupPaidCount} nota · ${formatRupiah(stats.pickupPaidValue)}',
                    ),
                    _ReportLine(
                      label: 'Delivery lunas',
                      value:
                          '${stats.deliveryPaidCount} nota · ${formatRupiah(stats.deliveryPaidValue)}',
                    ),
                    _ReportLine(
                      label: 'QRIS lunas',
                      value:
                          '${stats.qrisPaidCount} nota · ${formatRupiah(stats.qrisPaidValue)}',
                    ),
                    _ReportLine(
                      label: 'Tunai lunas',
                      value:
                          '${stats.cashPaidCount} nota · ${formatRupiah(stats.cashPaidValue)}',
                    ),
                    const Divider(),
                    _ReportLine(
                      label: 'Subtotal menu lunas',
                      value: formatRupiah(stats.subtotalLunas),
                    ),
                    _ReportLine(
                      label: 'Ongkir lunas',
                      value: formatRupiah(stats.deliveryFeeLunas),
                    ),
                    _ReportLine(
                      label: 'Biaya layanan lunas',
                      value: formatRupiah(stats.serviceFeeLunas),
                    ),
                  ],
                ),
              ),
              if (stats.dailySales.length > 1) ...[
                SizedBox(height: context.spacing.lg),
                const OwnerSectionTitle(title: 'Omzet lunas per hari'),
                SizedBox(height: context.spacing.md),
                OwnerCard(
                  child: Column(
                    children: [
                      for (final day in stats.dailySales)
                        _DailySalesRow(day: day, maxValue: _maxDaily(stats)),
                    ],
                  ),
                ),
              ],
              SizedBox(height: context.spacing.lg),
              const OwnerSectionTitle(
                title: 'Menu terlaris',
                subtitle: 'Dari item pada pesanan lunas periode ini.',
              ),
              SizedBox(height: context.spacing.md),
              if (stats.bestSellers.isEmpty)
                const OwnerEmptyCard(
                  icon: Icons.restaurant_rounded,
                  title: 'Belum ada menu terlaris',
                  message: 'Menu muncul setelah ada pesanan lunas.',
                )
              else
                OwnerCard(
                  child: Column(
                    children: [
                      for (var i = 0; i < stats.bestSellers.length; i++)
                        _BestSellerRow(rank: i + 1, item: stats.bestSellers[i]),
                    ],
                  ),
                ),
              SizedBox(height: context.spacing.xl),
              OwnerSectionTitle(
                title: 'Transaksi',
                subtitle:
                    'Ketuk transaksi untuk melihat detail baca-saja. '
                    'Aksi pembayaran dan status tetap di Mode Kasir.',
              ),
              SizedBox(height: context.spacing.md),
              OwnerSearchField(
                controller: _searchController,
                hint: 'Cari nomor, pelanggan, atau menu',
                onChanged: (value) => setState(() => _query = value),
              ),
              SizedBox(height: context.spacing.md),
              OwnerTwoColumnFields(
                first: OwnerDropdownField<String?>(
                  label: 'Status pesanan',
                  value: _status,
                  items: const [
                    null,
                    'pending',
                    'confirmed',
                    'cooking',
                    'ready',
                    'delivering',
                    'completed',
                    'cancelled',
                  ],
                  labelFor: (status) => status == null
                      ? 'Semua status'
                      : ownerOrderStatusLabel(status),
                  onChanged: (value) => setState(() => _status = value),
                ),
                second: OwnerDropdownField<_PaymentFilter>(
                  label: 'Status bayar',
                  value: _payment,
                  items: _PaymentFilter.values,
                  labelFor: (value) => switch (value) {
                    _PaymentFilter.all => 'Semua pembayaran',
                    _PaymentFilter.paid => 'Lunas',
                    _PaymentFilter.unpaid => 'Belum Bayar',
                    _PaymentFilter.waiting => 'Menunggu Konfirmasi',
                  },
                  onChanged: (value) {
                    if (value != null) setState(() => _payment = value);
                  },
                ),
              ),
              SizedBox(height: context.spacing.md),
              OwnerDropdownField<_FulfillmentFilter>(
                label: 'Pengambilan',
                value: _fulfillment,
                items: _FulfillmentFilter.values,
                labelFor: (value) => switch (value) {
                  _FulfillmentFilter.all => 'Pickup & delivery',
                  _FulfillmentFilter.pickup => 'Pickup',
                  _FulfillmentFilter.delivery => 'Delivery',
                },
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _fulfillment = value);
                  }
                },
              ),
              SizedBox(height: context.spacing.md),
              ExcludeFocus(
                child: FilledButton.icon(
                  onPressed: _exporting || transactions.isEmpty
                      ? null
                      : () => _exportCsv(transactions),
                  icon: _exporting
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.download_rounded),
                  label: Text(
                    _exporting
                        ? 'Menyiapkan CSV...'
                        : transactions.isEmpty
                        ? 'Export CSV'
                        : 'Export CSV \u00b7 ${transactions.length} transaksi',
                  ),
                ),
              ),
              SizedBox(height: context.spacing.xs),
              Text(
                transactions.isEmpty
                    ? 'Tidak ada transaksi pada periode ini. '
                          'Coba ubah periode, pencarian, atau filter.'
                    : 'Mengikuti periode dan filter yang dipilih.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              SizedBox(height: context.spacing.lg),
              if (transactions.isEmpty)
                const OwnerEmptyCard(
                  icon: Icons.receipt_long_rounded,
                  title: 'Tidak ada transaksi yang cocok',
                  message: 'Coba ubah periode, pencarian, atau filter.',
                )
              else
                for (final order in transactions) ...[
                  _TransactionRow(
                    order: order,
                    onTap: () =>
                        context.push(AppRoutes.ownerReportDetailPath(order.id)),
                  ),
                  SizedBox(height: context.spacing.md),
                ],
            ],
          );
        },
      ),
    );
  }

  Future<void> _exportCsv(List<PlacedOrder> transactions) async {
    if (_exporting || transactions.isEmpty) return;
    setState(() => _exporting = true);
    try {
      final csv = buildOwnerReportCsv(orders: transactions, period: _period);
      final result = await ref.read(ownerReportCsvExporterProvider)(csv);
      if (!mounted) return;
      final message = switch (result) {
        OwnerReportCsvExportResult.downloaded => 'CSV terunduh.',
        OwnerReportCsvExportResult.shared => 'CSV berhasil dibagikan.',
        OwnerReportCsvExportResult.dismissed => 'Export CSV dibatalkan.',
      };
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Export CSV gagal. Coba lagi.')),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  int _maxDaily(OwnerReportStats stats) {
    var max = 0;
    for (final day in stats.dailySales) {
      if (day.omzetLunas > max) max = day.omzetLunas;
    }
    return max;
  }
}

class _OmzetHero extends StatelessWidget {
  const _OmzetHero({required this.stats, required this.period});

  final OwnerReportStats stats;
  final OwnerReportPeriod period;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return OwnerHeroCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Omzet lunas · ${period.label}',
            style: textTheme.labelLarge?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: context.spacing.xs),
          Text(
            formatRupiah(stats.omzetLunas),
            style: textTheme.headlineMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            '${stats.paidCount} nota lunas dari ${stats.createdCount} '
            'pesanan yang dibuat pada periode ini.',
            style: textTheme.bodyMedium?.copyWith(color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _ReportLine extends StatelessWidget {
  const _ReportLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: context.spacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label)),
          SizedBox(width: context.spacing.md),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _DailySalesRow extends StatelessWidget {
  const _DailySalesRow({required this.day, required this.maxValue});

  final OwnerDailySales day;
  final int maxValue;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fraction = maxValue == 0 ? 0.0 : day.omzetLunas / maxValue;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: context.spacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(_dateLabel(day.day))),
              Text(
                formatRupiah(day.omzetLunas),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          SizedBox(height: context.spacing.xs),
          ClipRRect(
            borderRadius: context.radius.fullRadius,
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 8,
              backgroundColor: scheme.surfaceContainerHighest,
              color: scheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _BestSellerRow extends StatelessWidget {
  const _BestSellerRow({required this.rank, required this.item});

  final int rank;
  final OwnerBestSeller item;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: context.spacing.sm),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: OwnerPalette.surfaceMuted,
            foregroundColor: OwnerPalette.chiliDark,
            child: Text('$rank'),
          ),
          SizedBox(width: context.spacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  '${item.quantity} porsi',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          Text(
            formatRupiah(item.value),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({required this.order, required this.onTap});

  final PlacedOrder order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return OwnerCard(
      padding: EdgeInsets.all(context.spacing.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: context.radius.mdRadius,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.orderNumber,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${_dateTimeLabel(order.createdAt)} · '
                        '${order.customerName ?? 'Pelanggan'}',
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  formatRupiah(order.total),
                  style: textTheme.titleMedium?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            SizedBox(height: context.spacing.md),
            Wrap(
              spacing: context.spacing.sm,
              runSpacing: context.spacing.xs,
              children: [
                OwnerBadge(
                  label: ownerOrderStatusLabel(order.status),
                  tone: ownerOrderStatusTone(order.status),
                ),
                OwnerBadge(
                  label: ownerPaymentStatusLabel(order.paymentStatus),
                  tone: order.paymentStatus == 'paid'
                      ? OwnerBadgeTone.success
                      : OwnerBadgeTone.danger,
                ),
                OwnerBadge(label: ownerFulfillmentLabel(order.fulfillment)),
                OwnerBadge(
                  label: order.paymentMethod == 'cash' ? 'Tunai' : 'QRIS',
                ),
              ],
            ),
            if (order.items.isNotEmpty) ...[
              SizedBox(height: context.spacing.sm),
              Text(
                order.items
                    .map((item) => '${item.quantity}× ${item.nameSnapshot}')
                    .join(', '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class OwnerReportDetailPage extends StatelessWidget {
  const OwnerReportDetailPage({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context) {
    // Detail bersama kasir membaca colorScheme/radius/status token dari tema
    // aktif. Bungkus scope owner agar laporan tidak kembali krem/peach kasir,
    // sementara route kasir normal tetap memakai tema global.
    return OwnerThemeScope(
      child: KasirOrderDetailPage(orderId: orderId, readOnly: true),
    );
  }
}

String _dateLabel(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

String _dateTimeLabel(DateTime date) => formatWibDateTimeLabel(date);
