import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/theme/theme_context.dart';
import '../../../../core/constants/remote_images.dart';
import '../../../../core/ui/app_button.dart';
import '../../../../core/utils/rupiah.dart';
import '../../../../shared/widgets/app_order_status_timeline.dart';
import '../../../../shared/widgets/order_item_row.dart';
import '../../../orders/domain/entities/placed_order.dart';
import '../../../orders/domain/entities/placed_order_item.dart';
import 'kasir_order_card.dart';

/// Judul status lengkap untuk kartu status detail kasir.
///
/// Bentuk kalimat penuh di sini sengaja sedikit lebih panjang daripada label
/// pill di kartu dashboard agar terbaca tanpa konteks tambahan.
String kasirOrderHeadlineLabel(PlacedOrder order) {
  return switch (order.status) {
    'cancelled' => 'Pesanan Dibatalkan',
    'completed' => 'Pesanan Selesai',
    'ready' => 'Siap Diambil',
    'delivering' => 'Sedang Diantar',
    'cooking' => 'Sedang Dimasak',
    'confirmed' => order.isPaid ? 'Menunggu Dimasak' : 'Menunggu Pembayaran',
    _ => kasirOrderStatusLabel(order),
  };
}

/// Langkah berikutnya dalam bahasa sehari-hari, termasuk keadaan akhir.
String kasirOrderNextStepText(PlacedOrder order) {
  return switch (order.status) {
    'cancelled' => 'Pesanan dibatalkan — tidak ada tindakan lagi.',
    'completed'
        when order.paymentStatus == 'unpaid' ||
            order.paymentStatus == 'waiting_confirmation' =>
      'Selesai, belum lunas — konfirmasi pembayaran setelah uang diterima.',
    'completed' => 'Selesai — tidak ada tindakan lagi.',
    'confirmed' when order.isPaid => 'Berikutnya: masak pesanan ini.',
    'confirmed' =>
      'Berikutnya: terima pembayaran pelanggan dulu, lalu masak pesanan ini.',
    'cooking' when order.fulfillment == 'delivery' =>
      'Berikutnya: antar pesanan ini ke pelanggan.',
    'cooking' => 'Berikutnya: tandai siap diambil setelah masakan selesai.',
    'ready' => 'Berikutnya: tunggu pelanggan mengambil pesanan ini.',
    'delivering' =>
      'Berikutnya: tandai selesai setelah pesanan sampai ke pelanggan.',
    _ => 'Berikutnya: periksa keadaan pesanan ini.',
  };
}

/// Keterangan waktu masuk, diturunkan dari helper relatif kartu dashboard.
String kasirOrderWaitingLabel(DateTime createdAt) {
  final relative = kasirRelativeTimeLabel(createdAt);
  return relative == 'Baru saja' ? 'Baru saja masuk' : 'Masuk $relative';
}

/// Nama penerima mengikuti logika kartu dashboard: alamat antar bila ada,
/// lalu nama pelanggan, lalu kata umum "Pelanggan".
String kasirOrderRecipientName(PlacedOrder order) {
  final customer = order.customerName?.trim();
  final customerName = customer == null || customer.isEmpty ? null : customer;
  if (order.fulfillment != 'delivery') {
    return customerName ?? 'Pelanggan';
  }
  final recipient = order.address?.recipientName.trim() ?? '';
  if (recipient.isNotEmpty) return recipient;
  return customerName ?? 'Pelanggan';
}

/// Cara pengambilan dengan kosakata yang sama seperti kartu dashboard.
String kasirOrderFulfillmentLabel(PlacedOrder order) {
  return switch (order.fulfillment) {
    'delivery' => 'Diantar ke Alamat',
    'pickup' => 'Ambil Sendiri di Outlet',
    _ => order.fulfillment,
  };
}

/// Label pill di kepala kartu pelanggan. Bentuk ambil yang pendek disengaja
/// agar pill muat sebaris dengan judul kartu; baris orang pada kartu
/// dashboard tetap memakai [kasirOrderFulfillmentLabel].
String kasirOrderFulfillmentPillLabel(PlacedOrder order) {
  return switch (order.fulfillment) {
    'delivery' => 'Diantar ke Alamat',
    'pickup' => 'Ambil di Outlet',
    _ => kasirOrderFulfillmentLabel(order),
  };
}

/// Label metode bayar dalam kata sehari-hari.
String kasirPaymentMethodLabel(String method) {
  return switch (method) {
    'qris' => 'QRIS',
    'cash' => 'Tunai',
    _ => method,
  };
}

/// Label keadaan pembayaran dalam kata sehari-hari.
String kasirPaymentStatusLabel(String status) {
  return switch (status) {
    'paid' => 'Sudah Bayar',
    'waiting_confirmation' => 'Menunggu Konfirmasi Pembayaran',
    'unpaid' => 'Belum Dibayar',
    'refunded' => 'Pembayaran Dikembalikan',
    _ => 'Status belum diketahui',
  };
}

String? _paymentGuidance(PlacedOrder order) {
  if (order.status == 'cancelled') {
    return switch (order.paymentStatus) {
      'waiting_confirmation' =>
        'Pesanan dibatalkan. Pembayaran tidak perlu dikonfirmasi.',
      'unpaid' => 'Pesanan dibatalkan dan belum ada pembayaran yang diterima.',
      _ => null,
    };
  }
  return switch (order.paymentStatus) {
    'waiting_confirmation' when order.fulfillment == 'pickup' => 'Pelanggan mengklaim sudah membayar. Periksa uang masuk, lalu selesaikan verifikasi di tab Bayar.',
    'waiting_confirmation' => 'Pelanggan sudah membayar. Periksa pembayaran lalu tekan Konfirmasi Bayar bila sudah benar.',
    'unpaid' when order.fulfillment == 'pickup' => 'Belum ada pembayaran yang diterima. Terima pembayaran pickup di tab Bayar.',
    'unpaid' => 'Belum ada pembayaran yang diterima. Tekan Konfirmasi Bayar setelah pelanggan membayar.',
    _ => null,
  };
}

int? _kasirSpiceLevel(PlacedOrderItem item) {
  for (final option in item.options) {
    if (option.groupLabelSnapshot != 'Tingkat Kepedasan') continue;
    final match = RegExp(r'\d+').firstMatch(option.optionLabelSnapshot);
    final level = match == null ? null : int.tryParse(match.group(0)!);
    if (level != null) return level;
  }
  return null;
}

List<AppOrderTimelineStep> kasirOrderTimelineSteps(PlacedOrder order) {
  final isDelivery = order.fulfillment == 'delivery';
  final activeIndex = switch (order.status) {
    'confirmed' => 0,
    'cooking' => 1,
    'ready' => 2,
    'delivering' => 2,
    'completed' => 3,
    _ => -1,
  };
  final labels = <({String label, IconData icon})>[
    (label: 'Dikonfirmasi', icon: Icons.receipt_long_outlined),
    (label: 'Dimasak', icon: Icons.soup_kitchen_rounded),
    (
      label: isDelivery ? 'Diantar' : 'Siap Ambil',
      icon: isDelivery
          ? Icons.delivery_dining_outlined
          : Icons.storefront_rounded,
    ),
    (label: 'Selesai', icon: Icons.check_circle_outline_rounded),
  ];
  return [
    for (var i = 0; i < labels.length; i++)
      AppOrderTimelineStep(
        label: labels[i].label,
        icon: labels[i].icon,
        state: order.status == 'completed' || i < activeIndex
            ? AppOrderTimelineStepState.done
            : i == activeIndex
            ? AppOrderTimelineStepState.active
            : AppOrderTimelineStepState.upcoming,
      ),
  ];
}

/// Kartu status detail kasir, meniru permukaan `OrderDetailStatusCard`:
/// pill status dashboard, kalimat status, langkah berikutnya sebagai teks
/// biasa, waktu masuk sekunder, lalu timeline proses.
class KasirOrderStatusSection extends StatelessWidget {
  const KasirOrderStatusSection({
    super.key,
    required this.order,
    this.readOnly = false,
  });

  final PlacedOrder order;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final width = MediaQuery.sizeOf(context).width;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final stacked = width < 340 || textScale > 1.2;
    final headline = kasirOrderHeadlineLabel(order);
    final nextStep = readOnly
        ? 'Detail laporan owner. Aksi status dan pembayaran dilakukan dari Mode Kasir.'
        : kasirOrderNextStepText(order);
    final waiting = kasirOrderWaitingLabel(order.createdAt);

    final pill = Align(
      alignment: AlignmentDirectional.centerStart,
      child: KasirOrderStatusPill(order: order),
    );
    final waitingText = Text(
      waiting,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
    );

    final meta = stacked
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              pill,
              SizedBox(height: spacing.sm),
              waitingText,
            ],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: pill),
              SizedBox(width: spacing.sm),
              waitingText,
            ],
          );

    return Semantics(
      container: true,
      label: 'Status: $headline. $nextStep $waiting.',
      excludeSemantics: true,
      child: Container(
        padding: EdgeInsets.all(spacing.lg),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLowest,
          borderRadius: context.radius.lgRadius,
          border: Border.all(color: scheme.outlineVariant),
          boxShadow: context.elevation.card,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            meta,
            SizedBox(height: spacing.md),
            Text(
              headline,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: spacing.xs),
            Text(
              nextStep,
              style: textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            if (order.status != 'cancelled') ...[
              SizedBox(height: spacing.lg),
              AppOrderStatusTimeline(steps: kasirOrderTimelineSteps(order)),
            ],
          ],
        ),
      ),
    );
  }
}

String? _trimmedOrNull(String? value) {
  final trimmed = value?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}

/// Snapshot alamat kadang mengulang patokan di alamat utama, atau sebaliknya.
/// Tampilkan teks yang lebih lengkap sekali saja; patokan berbeda tetap tampil.
({String? main, String? detail}) _addressDisplayText(
  String? addressLine,
  String? detail,
) {
  final main = _trimmedOrNull(addressLine);
  final patokan = _trimmedOrNull(detail);
  if (main == null || patokan == null) {
    return (main: main, detail: patokan);
  }

  String normalize(String value) => value
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
      .trim()
      .replaceAll(RegExp(r'\s+'), ' ');

  final normalizedMain = normalize(main);
  final normalizedDetail = normalize(patokan);
  if (normalizedMain.isEmpty || normalizedDetail.isEmpty) {
    return (main: main, detail: patokan);
  }
  if (' $normalizedMain '.contains(' $normalizedDetail ')) {
    return (main: main, detail: null);
  }
  if (' $normalizedDetail '.contains(' $normalizedMain ')) {
    return (main: patokan, detail: null);
  }
  return (main: main, detail: patokan);
}

/// Format +62/62 dan tanda baca diabaikan agar nomor yang sama tidak tampil dua kali.
bool _samePhoneNumber(String a, String b) {
  String normalize(String value) {
    final digits = value.replaceAll(RegExp(r'[\s\-().]'), '');
    if (digits.startsWith('+62')) return '0${digits.substring(3)}';
    if (digits.startsWith('62')) return '0${digits.substring(2)}';
    return digits;
  }

  return normalize(a) == normalize(b);
}

/// URL wa.me dari nomor mentah; awalan lokal 0/8 dinaikkan ke format
/// internasional 62, nomor tak valid menghasilkan null.
Uri? kasirWhatsAppUrl(String rawPhone) {
  final stripped = rawPhone.replaceAll(RegExp(r'[\s\-().]'), '');
  final String digits;
  if (stripped.startsWith('+62')) {
    digits = '62${stripped.substring(3)}';
  } else if (stripped.startsWith('0')) {
    digits = '62${stripped.substring(1)}';
  } else if (stripped.startsWith('8')) {
    digits = '62$stripped';
  } else {
    digits = stripped;
  }
  if (!RegExp(r'^\d+$').hasMatch(digits) ||
      !digits.startsWith('62') ||
      digits.length < 11) {
    return null;
  }
  return Uri.parse('https://wa.me/$digits');
}

/// Nomor HP tampil berkelompok empat dengan strip agar mudah dibaca kasir.
/// Awalan +62/62 dinormalkan ke bentuk lokal 0; masukan non-digit dikembalikan
/// apa adanya (sudah di-trim) sebagai fallback aman.
String kasirFormattedPhoneNumber(String rawPhone) {
  final trimmed = rawPhone.trim();
  final stripped = rawPhone.replaceAll(RegExp(r'[\s\-().]'), '');
  final String local;
  if (stripped.startsWith('+62') && stripped.length > 3) {
    local = '0${stripped.substring(3)}';
  } else if (stripped.startsWith('62') && stripped.length > 2) {
    local = '0${stripped.substring(2)}';
  } else if (stripped.startsWith('8')) {
    local = '0$stripped';
  } else {
    local = stripped;
  }
  if (local.isEmpty || !RegExp(r'^\d+$').hasMatch(local)) return trimmed;
  final groups = <String>[
    for (var i = 0; i < local.length; i += 4)
      local.substring(i, i + 4 <= local.length ? i + 4 : local.length),
  ];
  return groups.join('-');
}

String _recipientInitial(String recipientName) {
  final trimmed = recipientName.trim();
  if (trimmed.isEmpty) return 'P';
  return trimmed.characters.first.toUpperCase();
}

/// Kartu "Informasi Pelanggan" detail kasir: judul + pill cara pengambilan,
/// avatar inisial penerima, nama, HP pemesan terformat, baris tombol Chat
/// WhatsApp selebar kartu ke HP pemesan bila nomor valid, dan rincian alamat
/// antar bila ada.
/// Nomor HP penerima yang sama dengan HP pemesan tidak ditampilkan dua kali.
class KasirOrderCustomerSection extends StatelessWidget {
  const KasirOrderCustomerSection({
    super.key,
    required this.order,
    this.showWhatsApp = true,
  });

  final PlacedOrder order;
  final bool showWhatsApp;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final recipientName = kasirOrderRecipientName(order);
    final isDelivery = order.fulfillment == 'delivery';
    final customerPhone = _trimmedOrNull(order.customerPhone);
    final customerWhatsAppUrl = !showWhatsApp || customerPhone == null
        ? null
        : kasirWhatsAppUrl(customerPhone);
    final formattedCustomerPhone = customerPhone == null
        ? null
        : kasirFormattedPhoneNumber(customerPhone);
    final stackedHeader =
        MediaQuery.sizeOf(context).width < 340 ||
        MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final address = order.address;
    final addressRecipient = _trimmedOrNull(address?.recipientName);
    final addressRecipientLine =
        addressRecipient != null && addressRecipient != recipientName
        ? addressRecipient
        : null;
    final addressDisplay = _addressDisplayText(
      address?.addressLine,
      address?.detail,
    );
    final addressLineText = addressDisplay.main;
    final addressDetail = addressDisplay.detail;
    final addressPhone = _trimmedOrNull(address?.phone);
    final recipientPhone =
        addressPhone != null &&
            (customerPhone == null ||
                !_samePhoneNumber(customerPhone, addressPhone))
        ? addressPhone
        : null;
    final addressNote = _trimmedOrNull(address?.note);

    final addressLines = <Widget>[
      if (addressRecipientLine != null)
        Text(
          addressRecipientLine,
          style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
      if (addressLineText != null)
        Text(addressLineText, style: textTheme.bodyMedium),
      if (addressDetail != null)
        Text(
          'Patokan: $addressDetail',
          style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
      if (recipientPhone != null)
        Text(
          'HP Penerima: $recipientPhone',
          style: textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        ),
      if (addressNote != null)
        Text(
          'Catatan alamat: $addressNote',
          style: textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
            fontStyle: FontStyle.italic,
          ),
        ),
    ];

    final sectionTitle = Text(
      'Informasi Pelanggan',
      style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    );
    final fulfillmentPill = Container(
      padding: EdgeInsets.symmetric(
        horizontal: spacing.sm,
        vertical: spacing.xs,
      ),
      decoration: BoxDecoration(
        color: scheme.secondaryFixed,
        borderRadius: context.radius.fullRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Icon(
              isDelivery
                  ? Icons.delivery_dining_outlined
                  : Icons.storefront_outlined,
              size: spacing.md + spacing.xs,
              color: scheme.onSecondaryFixedVariant,
            ),
          ),
          SizedBox(width: spacing.xs),
          Text(
            kasirOrderFulfillmentPillLabel(order),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.labelMedium?.copyWith(
              color: scheme.onSecondaryFixedVariant,
            ),
          ),
        ],
      ),
    );
    final header = stackedHeader
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              sectionTitle,
              SizedBox(height: spacing.sm),
              fulfillmentPill,
            ],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: sectionTitle),
              SizedBox(width: spacing.sm),
              fulfillmentPill,
            ],
          );

    return Container(
      padding: EdgeInsets.all(spacing.lg),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: context.radius.lgRadius,
        border: Border.all(color: scheme.outlineVariant),
        boxShadow: context.elevation.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          SizedBox(height: spacing.md),
          Row(
            children: [
              ExcludeSemantics(
                child: Container(
                  width: spacing.xl * 2,
                  height: spacing.xl * 2,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: scheme.errorContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    _recipientInitial(recipientName),
                    style: textTheme.titleLarge?.copyWith(
                      color: scheme.onErrorContainer,
                    ),
                  ),
                ),
              ),
              SizedBox(width: spacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(recipientName, style: textTheme.titleLarge),
                    if (formattedCustomerPhone != null) ...[
                      SizedBox(height: spacing.xs),
                      Row(
                        children: [
                          ExcludeSemantics(
                            child: Icon(
                              Icons.phone_outlined,
                              size: spacing.lg,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          SizedBox(width: spacing.xs),
                          Flexible(
                            child: Text(
                              formattedCustomerPhone,
                              style: textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (customerWhatsAppUrl != null) ...[
            SizedBox(height: spacing.md),
            _KasirWhatsAppButton(
              phone: customerPhone!,
              url: customerWhatsAppUrl,
            ),
          ],
          if (addressLines.isNotEmpty) ...[
            SizedBox(height: spacing.md),
            for (var index = 0; index < addressLines.length; index++) ...[
              if (index > 0) SizedBox(height: spacing.xs),
              addressLines[index],
            ],
          ],
        ],
      ),
    );
  }
}

/// Pill Chat WhatsApp ke HP pemesan selebar kartu pada barisnya sendiri di
/// bawah identitas pelanggan. Nomor tak valid tidak sampai ke widget ini
/// karena pemanggilnya hanya menampilkan nomor terformat di bawah nama.
class _KasirWhatsAppButton extends StatelessWidget {
  const _KasirWhatsAppButton({required this.phone, required this.url});

  final String phone;
  final Uri url;

  Future<void> _openWhatsApp(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    var launched = false;
    try {
      launched = await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (_) {
      launched = false;
    }
    if (launched || !context.mounted) return;
    messenger.showSnackBar(
      const SnackBar(
        content: Text(
          'WhatsApp tidak dapat dibuka. Coba hubungi pelanggan lewat telepon.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final statusColors = context.statusColors;
    final foreground = statusColors.onWhatsApp;

    return Semantics(
      container: true,
      button: true,
      label: 'Chat WhatsApp ke $phone',
      onTap: () async {
        await _openWhatsApp(context);
      },
      child: ExcludeSemantics(
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () async {
              await _openWhatsApp(context);
            },
            style: FilledButton.styleFrom(
              backgroundColor: statusColors.whatsApp,
              foregroundColor: foreground,
              minimumSize: const Size(0, kMinInteractiveDimension),
              padding: EdgeInsets.symmetric(
                horizontal: spacing.md,
                vertical: spacing.sm,
              ),
              tapTargetSize: MaterialTapTargetSize.padded,
              shape: RoundedRectangleBorder(
                borderRadius: context.radius.fullRadius,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.chat_bubble_outline_rounded,
                  size: spacing.lg,
                  color: foreground,
                ),
                SizedBox(width: spacing.xs),
                Text(
                  'Chat',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelLarge?.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Catatan seluruh pesanan sebagai strip permukaan polos tanpa bingkai,
/// meniru blok tagihan pada halaman Detail Pesanan pelanggan.
class KasirOrderNoteSection extends StatelessWidget {
  const KasirOrderNoteSection({super.key, required this.note});

  final String note;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(spacing.md),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: context.radius.mdRadius,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Catatan Pesanan',
            style: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          SizedBox(height: spacing.xs),
          Text(note.trim(), style: textTheme.bodyMedium),
        ],
      ),
    );
  }
}

/// Kartu rincian detail kasir, meniru `OrderDetailSummaryCard`: kepala
/// rincian + keadaan pembayaran, item bersama, lalu blok tagihan dengan
/// panduan pembayaran, rincian biaya sekunder, dan total menonjol.
class KasirOrderSummarySection extends StatelessWidget {
  const KasirOrderSummarySection({
    super.key,
    required this.order,
    this.readOnly = false,
  });

  final PlacedOrder order;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final width = MediaQuery.sizeOf(context).width;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final stackedHeader = width < 340 || textScale > 1.2;
    final orderCode = order.orderNumber.isNotEmpty
        ? '#${order.orderNumber}'
        : '#${order.id}';

    final headerText = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Rincian Belanja (${order.items.length} Menu)',
          style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        SizedBox(height: spacing.xs),
        Text(
          orderCode,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );

    final paymentText = Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          kasirPaymentStatusLabel(order.paymentStatus),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.end,
          style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        SizedBox(height: spacing.xs),
        Text(
          kasirPaymentMethodLabel(order.paymentMethod),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    );

    return Container(
      padding: EdgeInsets.all(spacing.lg),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: context.radius.lgRadius,
        border: Border.all(color: scheme.outlineVariant),
        boxShadow: context.elevation.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (stackedHeader)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                headerText,
                SizedBox(height: spacing.sm),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: paymentText,
                ),
              ],
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: headerText),
                SizedBox(width: spacing.sm),
                paymentText,
              ],
            ),
          SizedBox(height: spacing.md),
          Divider(
            height: 1,
            thickness: 1,
            color: scheme.outlineVariant.withValues(alpha: 0.5),
          ),
          SizedBox(height: spacing.md),
          if (order.items.isEmpty)
            Text(
              'Tidak ada item pada pesanan ini.',
              style: textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            )
          else
            for (var index = 0; index < order.items.length; index++) ...[
              if (index > 0) SizedBox(height: spacing.sm),
              OrderItemRow(
                name: order.items[index].nameSnapshot,
                quantity: order.items[index].quantity,
                imageUrl: RemoteImages.dish(
                  order.items[index].menuImageUrl ??
                      order.items[index].menuSlug ??
                      '',
                  width: 200,
                  height: 200,
                ),
                optionLines: [
                  for (final option in order.items[index].options)
                    (
                      label: option.groupLabelSnapshot,
                      value:
                          '${option.optionLabelSnapshot}'
                          '${option.quantity > 1 ? ' x${option.quantity}' : ''}',
                    ),
                ],
                note: order.items[index].note?.trim().isNotEmpty ?? false
                    ? order.items[index].note!.trim()
                    : null,
                lineTotal: order.items[index].lineTotal,
                spiceLevel: _kasirSpiceLevel(order.items[index]),
                dimmedPrice: order.status == 'cancelled',
              ),
            ],
          SizedBox(height: spacing.lg),
          _BillBlock(order: order, readOnly: readOnly),
        ],
      ),
    );
  }
}

class _BillBlock extends StatelessWidget {
  const _BillBlock({required this.order, this.readOnly = false});

  final PlacedOrder order;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final guidance = readOnly ? null : _paymentGuidance(order);

    return Container(
      padding: EdgeInsets.all(spacing.md),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: context.radius.mdRadius,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _BillRow(
            label: 'Subtotal Menu (${order.items.length} item)',
            amount: order.subtotal,
          ),
          if (order.fulfillment == 'delivery') ...[
            SizedBox(height: spacing.sm),
            _BillRow(
              label: 'Ongkir',
              amount: order.deliveryFee,
              amountLabel: order.deliveryFee == 0 ? 'Gratis' : null,
            ),
          ],
          if (order.serviceFee > 0) ...[
            SizedBox(height: spacing.sm),
            _BillRow(label: 'Biaya Layanan', amount: order.serviceFee),
          ],
          if (guidance != null) ...[
            SizedBox(height: spacing.xs),
            Text(
              guidance,
              style: textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
          SizedBox(height: spacing.sm),
          Divider(
            height: 1,
            thickness: 1,
            color: scheme.outlineVariant.withValues(alpha: 0.6),
          ),
          SizedBox(height: spacing.sm),
          _TotalRow(total: order.total, dimmed: order.status == 'cancelled'),
        ],
      ),
    );
  }
}

class _BillRow extends StatelessWidget {
  const _BillRow({required this.label, required this.amount, this.amountLabel});

  final String label;
  final int amount;
  final String? amountLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
        SizedBox(width: spacing.sm),
        Text(
          amountLabel ?? formatRupiah(amount),
          maxLines: 1,
          style: textTheme.bodySmall?.copyWith(
            color: scheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({required this.total, required this.dimmed});

  final int total;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final stacked =
        MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(1) > 1.5;

    final label = Text(
      'Total Tagihan',
      style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    );
    final amount = Text(
      formatRupiah(total),
      maxLines: 1,
      style: textTheme.headlineLarge?.copyWith(
        fontWeight: FontWeight.w800,
        color: dimmed ? scheme.onSurfaceVariant : scheme.primary,
      ),
    );

    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          label,
          SizedBox(height: spacing.xs),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: FittedBox(
              alignment: AlignmentDirectional.centerEnd,
              fit: BoxFit.scaleDown,
              child: amount,
            ),
          ),
        ],
      );
    }

    return Row(
      children: [
        Expanded(child: label),
        SizedBox(width: spacing.sm),
        FittedBox(
          alignment: AlignmentDirectional.centerEnd,
          fit: BoxFit.scaleDown,
          child: amount,
        ),
      ],
    );
  }
}

/// Aksi detail kasir di aliran gulir, meniru `OrderDetailActions` pelanggan:
/// langkah status sebagai tombol utama, Konfirmasi Bayar sebagai tombol
/// kedua, dan error aksi inline di atas tombol.
class KasirOrderDetailActions extends StatelessWidget {
  const KasirOrderDetailActions({
    super.key,
    this.nextStatusLabel,
    this.onNextStatus,
    this.isUpdatingStatus = false,
    this.nextStatusBlockedMessage,
    this.onConfirmPayment,
    this.confirmPaymentLabel = 'Konfirmasi Bayar',
    this.isConfirmingPayment = false,
    this.errorMessage,
  });

  /// Label langkah status berikutnya; null bila tidak ada langkah lanjutan.
  final String? nextStatusLabel;
  final VoidCallback? onNextStatus;
  final bool isUpdatingStatus;
  final String? nextStatusBlockedMessage;

  /// Null bila pembayaran tidak bisa dikonfirmasi dari halaman ini.
  final VoidCallback? onConfirmPayment;
  final String confirmPaymentLabel;
  final bool isConfirmingPayment;
  final String? errorMessage;

  bool get _hasActions => nextStatusLabel != null || onConfirmPayment != null;

  @override
  Widget build(BuildContext context) {
    if (!_hasActions && errorMessage == null) {
      return const SizedBox.shrink();
    }

    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final busy = isConfirmingPayment || isUpdatingStatus;
    final showNextStatus = nextStatusLabel != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (errorMessage != null) ...[
          Semantics(
            liveRegion: true,
            container: true,
            label: 'Terjadi kesalahan. $errorMessage',
            excludeSemantics: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Icon(
                    Icons.error_outline_rounded,
                    size: spacing.lg,
                    color: scheme.error,
                  ),
                ),
                SizedBox(width: spacing.xs),
                Expanded(
                  child: Text(
                    errorMessage!,
                    style: textTheme.bodyMedium?.copyWith(
                      color: scheme.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: spacing.md),
        ],
        if (nextStatusBlockedMessage != null) ...[
          Semantics(
            liveRegion: true,
            container: true,
            label: nextStatusBlockedMessage!,
            excludeSemantics: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Icon(
                    Icons.info_outline_rounded,
                    size: spacing.lg,
                    color: scheme.secondary,
                  ),
                ),
                SizedBox(width: spacing.xs),
                Expanded(
                  child: Text(
                    nextStatusBlockedMessage!,
                    style: textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: spacing.md),
        ],
        if (showNextStatus)
          AppButton(
            label: nextStatusLabel!,
            icon: Icons.check_rounded,
            expand: true,
            labelMaxLines: 2,
            isLoading: isUpdatingStatus,
            onPressed: busy ? null : onNextStatus,
          ),
        if (showNextStatus && onConfirmPayment != null)
          SizedBox(height: spacing.md),
        if (onConfirmPayment != null)
          AppButton(
            label: confirmPaymentLabel,
            icon: Icons.payments_outlined,
            variant: AppButtonVariant.secondary,
            expand: true,
            labelMaxLines: 2,
            isLoading: isConfirmingPayment,
            onPressed: busy ? null : onConfirmPayment,
          ),
      ],
    );
  }
}
