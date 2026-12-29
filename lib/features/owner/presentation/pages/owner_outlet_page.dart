import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/theme_context.dart';
import '../../../../core/ui/app_button.dart';
import '../../../address/domain/entities/saved_address.dart';
import '../../../outlet/domain/entities/outlet_hours.dart';
import '../../../outlet/presentation/providers/outlet_providers.dart';
import '../../domain/entities/owner_models.dart';
import '../providers/owner_providers.dart';
import '../widgets/owner_widgets.dart';

class OwnerOutletPage extends ConsumerStatefulWidget {
  const OwnerOutletPage({super.key});

  @override
  ConsumerState<OwnerOutletPage> createState() => _OwnerOutletPageState();
}

class _OwnerOutletPageState extends ConsumerState<OwnerOutletPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _phone = TextEditingController();
  final _latitude = TextEditingController();
  final _longitude = TextEditingController();
  final _deliveryFee = TextEditingController(text: '0');
  final _serviceFee = TextEditingController(text: '0');
  final _freeDeliveryMin = TextEditingController();
  final _maxRadius = TextEditingController();
  final _openingTime = TextEditingController(text: '10:00');
  final _closingTime = TextEditingController(text: '22:00');
  bool _deliveryEnabled = false;
  bool _temporarilyClosed = false;
  bool _initialized = false;
  bool _saving = false;
  bool _submitAttempted = false;

  @override
  void dispose() {
    for (final controller in [
      _name,
      _address,
      _phone,
      _latitude,
      _longitude,
      _deliveryFee,
      _serviceFee,
      _freeDeliveryMin,
      _maxRadius,
      _openingTime,
      _closingTime,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _initialize(OwnerOutlet outlet) {
    if (_initialized) return;
    _initialized = true;
    _name.text = outlet.name;
    _address.text = outlet.addressLine ?? '';
    _phone.text = outlet.phone ?? '';
    _latitude.text = outlet.latitude?.toString() ?? '';
    _longitude.text = outlet.longitude?.toString() ?? '';
    _deliveryEnabled = outlet.deliveryEnabled;
    _deliveryFee.text = '${outlet.deliveryFeeFlat}';
    _serviceFee.text = '${outlet.serviceFee}';
    _freeDeliveryMin.text = outlet.freeDeliveryMin?.toString() ?? '';
    _maxRadius.text = outlet.maxDeliveryKm?.toString() ?? '';
    _openingTime.text = _timeInput(outlet.status.hours.openingTime);
    _closingTime.text = _timeInput(outlet.status.hours.closingTime);
    _temporarilyClosed = outlet.status.hours.temporarilyClosed;
  }

  String _timeInput(OutletClockTime time) =>
      '${time.hour.toString().padLeft(2, '0')}:'
      '${time.minute.toString().padLeft(2, '0')}';

  String? _timeValidator(String? value, String label) {
    if (OutletClockTime.tryParse(value ?? '') == null) {
      return '$label harus format 24 jam, contoh 10:00.';
    }
    return null;
  }

  double? _parseDecimal(String value) =>
      double.tryParse(value.trim().replaceAll(',', '.'));

  Future<void> _pickMap() async {
    final lat = _parseDecimal(_latitude.text);
    final lng = _parseDecimal(_longitude.text);
    final result = await context.push<AddressPicked>(
      AppRoutes.ownerOutletMap,
      extra: AddressPickerArgs(
        initialLatitude: lat,
        initialLongitude: lng,
        initialAddress: _address.text.trim().isEmpty
            ? null
            : _address.text.trim(),
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      _latitude.text = result.latitude.toString();
      _longitude.text = result.longitude.toString();
      if (result.address != null && result.address!.trim().isNotEmpty) {
        _address.text = result.address!.trim();
      }
    });
  }

  Future<void> _save(OwnerSnapshot snapshot) async {
    final outlet = snapshot.outlet;
    if (outlet == null || _saving) return;
    setState(() => _submitAttempted = true);
    if (!_formKey.currentState!.validate()) return;
    final input = OwnerOutletInput(
      id: outlet.id,
      name: _name.text.trim(),
      addressLine: _address.text.trim(),
      phone: _phone.text.trim(),
      latitude: _parseDecimal(_latitude.text),
      longitude: _parseDecimal(_longitude.text),
      deliveryEnabled: _deliveryEnabled,
      deliveryFeeFlat: parseOwnerInt(_deliveryFee.text) ?? 0,
      serviceFee: parseOwnerInt(_serviceFee.text) ?? 0,
      freeDeliveryMin: parseOwnerInt(_freeDeliveryMin.text),
      maxDeliveryKm: _parseDecimal(_maxRadius.text),
      openingTime: OutletClockTime.tryParse(_openingTime.text)!,
      closingTime: OutletClockTime.tryParse(_closingTime.text)!,
      temporarilyClosed: _temporarilyClosed,
    );
    final changes = <String>[
      if (input.deliveryEnabled != outlet.deliveryEnabled)
        input.deliveryEnabled
            ? 'Delivery akan diaktifkan.'
            : 'Delivery akan dimatikan. Pelanggan hanya bisa pickup.',
      if (input.deliveryFeeFlat != outlet.deliveryFeeFlat)
        'Ongkir berubah dari Rp${outlet.deliveryFeeFlat} menjadi Rp${input.deliveryFeeFlat}.',
      if (input.serviceFee != outlet.serviceFee)
        'Biaya layanan berubah dari Rp${outlet.serviceFee} menjadi Rp${input.serviceFee}.',
      if (input.freeDeliveryMin != outlet.freeDeliveryMin)
        'Minimum gratis ongkir akan diubah.',
      if (input.maxDeliveryKm != outlet.maxDeliveryKm)
        'Radius delivery maksimum akan diubah.',
      if (input.latitude != outlet.latitude ||
          input.longitude != outlet.longitude)
        'Titik koordinat outlet akan diubah dan memengaruhi hitungan jarak.',
      if (input.openingTime != outlet.status.hours.openingTime ||
          input.closingTime != outlet.status.hours.closingTime)
        'Jam operasional berubah menjadi '
            '${input.openingTime.label}–${input.closingTime.label} WIB '
            'setiap hari. Checkout mengikuti jam baru ini.',
      if (input.temporarilyClosed != outlet.status.hours.temporarilyClosed)
        input.temporarilyClosed
            ? 'Outlet akan ditutup sementara. Pesanan baru ditolak, '
                  'pesanan lama tetap bisa diproses kasir.'
            : 'Tutup sementara akan dimatikan. Outlet kembali mengikuti '
                  'jam operasional.',
    ];
    final confirmed = await showOwnerConfirmDialog(
      context,
      title: 'Simpan pengaturan outlet?',
      message: changes.isEmpty
          ? 'Pengaturan ini dipakai pelanggan saat checkout.'
          : '${changes.join('\n')}\n\nPerubahan langsung dipakai checkout berikutnya.',
      confirmLabel: 'Simpan',
    );
    if (!confirmed || !mounted) return;

    setState(() => _saving = true);
    try {
      await ref.read(ownerRepositoryProvider).updateOutlet(input);
      invalidateOwnerData(ref);
      ref.invalidate(outletStatusProvider);
      if (mounted) {
        showOwnerMessage(context, 'Pengaturan outlet berhasil disimpan.');
      }
    } catch (error) {
      if (mounted) showOwnerMessage(context, ownerFailureMessage(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final snapshotAsync = ref.watch(ownerSnapshotProvider);
    final snapshot = snapshotAsync.value;
    if (snapshot?.outlet != null) _initialize(snapshot!.outlet!);

    return OwnerShell(
      section: OwnerSection.outlet,
      child: OwnerAsyncBody<OwnerSnapshot>(
        value: snapshotAsync,
        loadingLabel: 'Memuat pengaturan outlet…',
        errorTitle: 'Outlet gagal dimuat',
        onRetry: () => ref.invalidate(ownerSnapshotProvider),
        builder: (data) {
          final outlet = data.outlet;
          if (outlet == null) {
            return const OwnerScrollBody(
              children: [
                OwnerEmptyCard(
                  icon: Icons.storefront_outlined,
                  title: 'Outlet belum ditemukan',
                  message:
                      'Data outlet belum tersedia, jadi pengaturan belum '
                      'bisa diubah dari aplikasi.',
                ),
              ],
            );
          }
          return Form(
            key: _formKey,
            autovalidateMode: _submitAttempted
                ? AutovalidateMode.onUserInteraction
                : AutovalidateMode.disabled,
            child: OwnerScrollBody(
              onRefresh: () async {
                ref.invalidate(ownerSnapshotProvider);
                await ref.read(ownerSnapshotProvider.future);
              },
              children: [
                OwnerFormSection(
                  title: 'Identitas outlet',
                  children: [
                    OwnerTextField(
                      controller: _name,
                      label: 'Nama outlet',
                      textCapitalization: TextCapitalization.words,
                      validator: (value) =>
                          ownerRequiredValidator(value, 'Nama outlet'),
                    ),
                    ownerFieldGap(context),
                    OwnerTextField(
                      controller: _address,
                      label: 'Alamat outlet',
                      minLines: 2,
                      maxLines: 4,
                    ),
                    ownerFieldGap(context),
                    OwnerTextField(
                      controller: _phone,
                      label: 'Nomor telepon',
                      keyboardType: TextInputType.phone,
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.isEmpty) return null;
                        if (!RegExp(r'^[+0-9][0-9\s\-()]{7,}$')
                            .hasMatch(text)) {
                          return 'Format nomor telepon belum valid.';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
                SizedBox(height: context.spacing.lg),
                OwnerFormSection(
                  title: 'Titik lokasi',
                  children: [
                    Text(
                      'Koordinat dipakai menghitung jarak dan ongkir delivery.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    SizedBox(height: context.spacing.md),
                    AppButton(
                      label: 'Pilih Titik di Peta',
                      icon: Icons.map_rounded,
                      variant: AppButtonVariant.secondary,
                      expand: true,
                      onPressed: _pickMap,
                    ),
                    ownerFieldGap(context),
                    OwnerTwoColumnFields(
                      first: OwnerTextField(
                        controller: _latitude,
                        label: 'Latitude',
                        hintText: '-0.505670',
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        validator: (value) => _coordinateValidator(
                          value,
                          label: 'Latitude',
                          min: -90,
                          max: 90,
                          pair: _longitude.text,
                        ),
                      ),
                      second: OwnerTextField(
                        controller: _longitude,
                        label: 'Longitude',
                        hintText: '100.778793',
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        validator: (value) => _coordinateValidator(
                          value,
                          label: 'Longitude',
                          min: -180,
                          max: 180,
                          pair: _latitude.text,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: context.spacing.lg),
                OwnerFormSection(
                  title: 'Jam operasional',
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          outlet.status.isOpen
                              ? Icons.storefront_rounded
                              : Icons.storefront_outlined,
                          color: outlet.status.isOpen
                              ? OwnerPalette.success
                              : OwnerPalette.chili,
                        ),
                        SizedBox(width: context.spacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Status saat ini: ${outlet.status.label}',
                                style: Theme.of(context).textTheme.titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              SizedBox(height: context.spacing.xs),
                              Text(
                                '${outlet.status.detailLabel} Status dihitung '
                                'server WIB, bukan jam perangkat.',
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    ownerFieldGap(context),
                    OwnerTwoColumnFields(
                      first: OwnerTextField(
                        controller: _openingTime,
                        label: 'Jam buka',
                        hintText: '10:00',
                        helperText: 'Format 24 jam WIB.',
                        keyboardType: TextInputType.datetime,
                        validator: (value) => _timeValidator(value, 'Jam buka'),
                      ),
                      second: OwnerTextField(
                        controller: _closingTime,
                        label: 'Jam tutup',
                        hintText: '22:00',
                        helperText: 'Boleh lewat tengah malam.',
                        keyboardType: TextInputType.datetime,
                        validator: (value) =>
                            _timeValidator(value, 'Jam tutup'),
                      ),
                    ),
                    SizedBox(height: context.spacing.sm),
                    Text(
                      'Buka setiap hari. Bila jam buka dan tutup sama, '
                      'outlet dianggap buka 24 jam.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    ownerFieldGap(context),
                    OwnerSwitchTile(
                      title: 'Tutup sementara',
                      subtitle:
                          'Pesanan baru ditolak sampai dimatikan lagi. '
                          'Pesanan lama tetap bisa diproses kasir.',
                      value: _temporarilyClosed,
                      onChanged: (value) =>
                          setState(() => _temporarilyClosed = value),
                    ),
                  ],
                ),
                SizedBox(height: context.spacing.lg),
                OwnerFormSection(
                  title: 'Delivery & biaya',
                  children: [
                    OwnerSwitchTile(
                      title: 'Delivery aktif',
                      subtitle: 'Bila dimatikan, pelanggan hanya bisa memilih pickup.',
                      value: _deliveryEnabled,
                      onChanged: (value) =>
                          setState(() => _deliveryEnabled = value),
                    ),
                    ownerFieldGap(context),
                    OwnerTwoColumnFields(
                      first: OwnerTextField(
                        controller: _deliveryFee,
                        label: 'Ongkir dasar (Rp)',
                        keyboardType: TextInputType.number,
                        validator: (value) => ownerIntValidator(
                          value,
                          label: 'Ongkir dasar',
                          min: 0,
                        ),
                      ),
                      second: OwnerTextField(
                        controller: _serviceFee,
                        label: 'Biaya layanan (Rp)',
                        keyboardType: TextInputType.number,
                        validator: (value) => ownerIntValidator(
                          value,
                          label: 'Biaya layanan',
                          min: 0,
                        ),
                      ),
                    ),
                    ownerFieldGap(context),
                    OwnerTwoColumnFields(
                      minTwoColumnWidth: 324,
                      first: OwnerTextField(
                        controller: _freeDeliveryMin,
                        label: 'Minimum gratis ongkir (Rp)',
                        helperText: 'Kosongkan bila tidak ada gratis ongkir.',
                        keyboardType: TextInputType.number,
                        validator: (value) => ownerIntValidator(
                          value,
                          label: 'Minimum gratis ongkir',
                          required: false,
                          min: 0,
                        ),
                      ),
                      second: OwnerTextField(
                        controller: _maxRadius,
                        label: 'Radius delivery maksimum (km)',
                        hintText: '8',
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        validator: (value) {
                          final text = value?.trim() ?? '';
                          if (text.isEmpty) {
                            return _deliveryEnabled
                                ? 'Radius wajib diisi saat delivery aktif.'
                                : null;
                          }
                          final radius = _parseDecimal(text);
                          if (radius == null || radius <= 0) {
                            return 'Radius harus lebih dari 0 km.';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                SizedBox(height: context.spacing.lg),
                ExcludeFocus(
                  child: AppButton(
                    label: 'Simpan Pengaturan Outlet',
                    icon: Icons.save_rounded,
                    expand: true,
                    isLoading: _saving,
                    onPressed: _saving ? null : () => _save(data),
                  ),
                ),
                SizedBox(height: context.spacing.md),
                Text(
                  'QRIS tidak diubah dari halaman ini.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  String? _coordinateValidator(
    String? value, {
    required String label,
    required double min,
    required double max,
    required String pair,
  }) {
    final text = value?.trim() ?? '';
    final pairText = pair.trim();
    if (text.isEmpty && pairText.isEmpty) {
      return _deliveryEnabled
          ? '$label wajib diisi saat delivery aktif.'
          : null;
    }
    if (text.isEmpty || pairText.isEmpty) {
      return 'Latitude dan longitude harus diisi berpasangan.';
    }
    final parsed = _parseDecimal(text);
    if (parsed == null || parsed < min || parsed > max) {
      return '$label harus antara $min dan $max.';
    }
    return null;
  }
}
