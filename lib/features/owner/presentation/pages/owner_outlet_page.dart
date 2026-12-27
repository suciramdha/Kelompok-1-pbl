import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/theme_context.dart';
import '../../../../core/ui/app_button.dart';
import '../../../address/domain/entities/saved_address.dart';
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
  bool _deliveryEnabled = false;
  bool _initialized = false;
  bool _saving = false;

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
    if (outlet == null || _saving || !_formKey.currentState!.validate()) {
      return;
    }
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
                AppButton(
                  label: 'Simpan Pengaturan Outlet',
                  icon: Icons.save_rounded,
                  expand: true,
                  isLoading: _saving,
                  onPressed: _saving ? null : () => _save(data),
                ),
                SizedBox(height: context.spacing.md),
                Text(
                  'Jam buka dan QRIS tidak diubah dari halaman ini.',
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
