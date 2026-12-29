import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/theme_context.dart';
import '../../../../core/ui/app_button.dart';
import '../../../../core/ui/app_category_chip.dart';
import '../../../../core/ui/app_section_header.dart';
import '../../../../core/ui/app_text_field.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../domain/entities/saved_address.dart';
import '../providers/address_provider.dart';
import '../widgets/address_form_section.dart';
import '../widgets/address_location_card.dart';

/// Lebar maksimum konten agar tetap nyaman di handphone lebar/foldable.
const _maxContentWidth = 600.0;

/// Form tambah/ubah alamat pengantaran.
class AddressFormPage extends ConsumerStatefulWidget {
  const AddressFormPage({super.key, this.addressId});

  /// `null` berarti tambah alamat baru.
  final String? addressId;

  @override
  ConsumerState<AddressFormPage> createState() => _AddressFormPageState();
}

class _AddressFormPageState extends ConsumerState<AddressFormPage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _labelController;
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;
  late final TextEditingController _detailController;
  late final TextEditingController _noteController;

  SavedAddress? _existing;
  AddressPicked? _location;
  String? _locationError;
  bool _isPrimary = false;
  bool _primaryLocked = false;
  bool _isSaving = false;
  bool _submitAttempted = false;
  bool _hydrated = false;

  bool get _isNew => widget.addressId == null;

  bool get _notFound => !_isNew && _hydrated && _existing == null;

  @override
  void initState() {
    super.initState();
    _labelController = TextEditingController();
    _nameController = TextEditingController();
    _phoneController = TextEditingController();
    _addressController = TextEditingController();
    _detailController = TextEditingController();
    _noteController = TextEditingController();
  }

  /// Mengisi form sekali setelah daftar alamat dari database tersedia.
  void _hydrate(SavedAddress? existing, int total) {
    if (_hydrated) return;
    _hydrated = true;
    _existing = existing;

    if (existing != null) {
      _labelController.text = existing.label;
      _nameController.text = existing.recipientName;
      _phoneController.text = existing.phone;
      _addressController.text = existing.addressLine;
      _detailController.text = existing.detail;
      _noteController.text = existing.note;
      _location = AddressPicked(
        latitude: existing.latitude,
        longitude: existing.longitude,
        address: existing.addressLine,
      );
    }

    _primaryLocked = existing != null && total == 1;
    _isPrimary = _primaryLocked || (existing?.isPrimary ?? total == 0);
  }

  @override
  void dispose() {
    _labelController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _detailController.dispose();
    _noteController.dispose();
    super.dispose();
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
      context.go(AppRoutes.profile);
    }
  }

  String get _selectedLabel => _labelController.text.trim().toLowerCase();

  void _applyLabel(String label) {
    _labelController.value = TextEditingValue(
      text: label,
      selection: TextSelection.collapsed(offset: label.length),
    );
    setState(() {});
  }

  Future<void> _pickLocation() async {
    final existing = _existing;
    final picked = _location;
    final pickedAddress = picked?.address?.trim() ?? '';
    final initialAddress = pickedAddress.isNotEmpty
        ? pickedAddress
        : existing?.addressLine;

    final result = await context.push<AddressPicked>(
      AppRoutes.profileAddressPicker,
      extra: AddressPickerArgs(
        initialLatitude: picked?.latitude ?? existing?.latitude,
        initialLongitude: picked?.longitude ?? existing?.longitude,
        initialAddress: initialAddress,
      ),
    );

    if (!mounted || result == null) return;

    setState(() {
      _location = result;
      _locationError = null;
    });

    final address = result.address?.trim() ?? '';
    if (address.isNotEmpty) {
      _addressController.value = TextEditingValue(
        text: address,
        selection: TextSelection.collapsed(offset: address.length),
      );
    }
  }

  Future<void> _save() async {
    setState(() => _submitAttempted = true);
    final valid = _formKey.currentState?.validate() ?? false;
    if (_location == null) {
      setState(() => _locationError = 'Pilih lokasi di peta.');
      _showMessage('Pilih lokasi di peta.');
      return;
    }
    if (!valid) return;

    final picked = _location!;
    final address = SavedAddress(
      id: _existing?.id ?? '',
      label: _labelController.text.trim(),
      recipientName: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
      addressLine: _addressController.text.trim(),
      detail: _detailController.text.trim(),
      note: _noteController.text.trim(),
      latitude: picked.latitude,
      longitude: picked.longitude,
      isPrimary: _primaryLocked ? true : _isPrimary,
    );

    setState(() => _isSaving = true);

    try {
      if (_existing == null) {
        await ref.read(addressProvider.notifier).add(address);
        if (!mounted) return;
        _showMessage('Alamat berhasil disimpan.');
      } else {
        await ref.read(addressProvider.notifier).edit(address);
        if (!mounted) return;
        _showMessage('Alamat berhasil diperbarui.');
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showMessage('Alamat gagal disimpan. Coba lagi.');
      return;
    }

    if (!mounted) return;
    context.pop();
  }

  Future<void> _confirmDelete() async {
    final existing = _existing;
    if (existing == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          title: const Text('Hapus alamat?'),
          content: Text('${existing.label} akan dihapus dari daftar alamat.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: TextButton.styleFrom(foregroundColor: scheme.error),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      await ref.read(addressProvider.notifier).remove(existing.id);
    } catch (_) {
      if (!mounted) return;
      _showMessage('Gagal menghapus alamat. Coba lagi.');
      return;
    }
    if (!mounted) return;
    _showMessage('Alamat dihapus.');
    context.pop();
  }

  AppBar _buildAppBar(BuildContext context, String title) {
    final scheme = Theme.of(context).colorScheme;
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.5;

    return AppBar(
      toolbarHeight: largeText ? 72 : 64,
      titleSpacing: 0,
      shape: Border(
        bottom: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      leading: IconButton(
        onPressed: _back,
        tooltip: 'Kembali',
        icon: const Icon(Icons.arrow_back_rounded),
      ),
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = _isNew ? 'Tambah Alamat' : 'Ubah Alamat';
    final addressesAsync = ref.watch(addressProvider);
    final addresses = addressesAsync.value;

    if (addresses != null) {
      SavedAddress? existing;
      if (!_isNew) {
        for (final address in addresses) {
          if (address.id == widget.addressId) existing = address;
        }
      }
      _hydrate(existing, addresses.length);
    }

    if (!_hydrated) {
      if (addressesAsync.hasError) {
        return Scaffold(
          appBar: _buildAppBar(context, title),
          body: AppEmptyState(
            icon: Icons.error_outline_rounded,
            title: 'Alamat gagal dimuat',
            message: 'Periksa koneksi internet lalu coba lagi.',
            actionLabel: 'Coba Lagi',
            onAction: () => ref.invalidate(addressProvider),
          ),
        );
      }
      return Scaffold(
        appBar: _buildAppBar(context, title),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_notFound) {
      return Scaffold(
        appBar: _buildAppBar(context, title),
        body: AppEmptyState(
          icon: Icons.location_off_outlined,
          title: 'Alamat tidak ditemukan',
          message: 'Alamat ini mungkin sudah dihapus dari daftar.',
          actionLabel: 'Kembali',
          onAction: _back,
        ),
      );
    }

    final scheme = Theme.of(context).colorScheme;
    final spacing = context.spacing;

    return Scaffold(
      appBar: _buildAppBar(context, title),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxContentWidth),
            child: Form(
              key: _formKey,
              autovalidateMode: _submitAttempted
                  ? AutovalidateMode.onUserInteraction
                  : AutovalidateMode.disabled,
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(
                  spacing.margin,
                  spacing.lg,
                  spacing.margin,
                  spacing.xl,
                ),
                children: [
                  AppSectionHeader(
                    title: 'Lokasi Pengantaran',
                    accent: scheme.secondaryContainer,
                  ),
                  SizedBox(height: spacing.md),
                  AddressLocationCard(
                    location: _location,
                    errorText: _locationError,
                    onPick: _pickLocation,
                  ),
                  SizedBox(height: spacing.xl),
                  AddressFormSection(
                    title: 'Detail Alamat',
                    icon: Icons.home_work_outlined,
                    children: [
                      _buildLabelChips(context),
                      AppTextField(
                        controller: _labelController,
                        label: 'Label Alamat',
                        hintText: 'Rumah, Kantor, atau lainnya',
                        leadingIcon: Icons.label_outline_rounded,
                        keyboardType: TextInputType.text,
                        textInputAction: TextInputAction.next,
                        textCapitalization: TextCapitalization.words,
                        validator: _validateLabel,
                        onChanged: (_) => setState(() {}),
                      ),
                      AppTextField(
                        controller: _nameController,
                        label: 'Nama Penerima',
                        hintText: 'Nama lengkap penerima',
                        leadingIcon: Icons.person_outline_rounded,
                        keyboardType: TextInputType.name,
                        textInputAction: TextInputAction.next,
                        textCapitalization: TextCapitalization.words,
                        autofillHints: const [AutofillHints.name],
                        validator: _validateName,
                      ),
                      AppTextField(
                        controller: _phoneController,
                        label: 'Nomor HP',
                        hintText: '08xx-xxxx-xxxx',
                        leadingIcon: Icons.call_outlined,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.telephoneNumber],
                        validator: _validatePhone,
                      ),
                      AppTextField(
                        controller: _addressController,
                        label: 'Alamat Lengkap',
                        hintText: 'Nama jalan, nomor, RT/RW, kelurahan, kota',
                        leadingIcon: Icons.location_on_outlined,
                        keyboardType: TextInputType.multiline,
                        textInputAction: TextInputAction.newline,
                        textCapitalization: TextCapitalization.sentences,
                        minLines: 2,
                        maxLines: 3,
                        validator: _validateAddress,
                      ),
                      AppTextField(
                        controller: _detailController,
                        label: 'Patokan',
                        hintText: 'Contoh: pagar hitam, seberang warung kopi',
                        leadingIcon: Icons.flag_outlined,
                        keyboardType: TextInputType.multiline,
                        textInputAction: TextInputAction.newline,
                        textCapitalization: TextCapitalization.sentences,
                        minLines: 2,
                        maxLines: 2,
                      ),
                      AppTextField(
                        controller: _noteController,
                        label: 'Catatan untuk Kurir',
                        hintText: 'Contoh: titip ke resepsionis',
                        leadingIcon: Icons.sticky_note_2_outlined,
                        keyboardType: TextInputType.multiline,
                        textInputAction: TextInputAction.newline,
                        textCapitalization: TextCapitalization.sentences,
                        minLines: 2,
                        maxLines: 2,
                        maxLength: 120,
                      ),
                      _PrimaryToggle(
                        value: _isPrimary,
                        enabled: !_primaryLocked,
                        onChanged: (value) =>
                            setState(() => _isPrimary = value),
                      ),
                    ],
                  ),
                  if (!_isNew) ...[
                    SizedBox(height: spacing.xl),
                    AppButton(
                      label: 'Hapus Alamat',
                      variant: AppButtonVariant.dangerTonal,
                      icon: Icons.delete_outline_rounded,
                      expand: true,
                      labelMaxLines: 2,
                      onPressed: _confirmDelete,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  Widget _buildLabelChips(BuildContext context) {
    final spacing = context.spacing;
    const labels = ['Rumah', 'Kantor', 'Lainnya'];

    return Wrap(
      spacing: spacing.sm,
      runSpacing: spacing.sm,
      children: [
        for (final label in labels)
          AppCategoryChip(
            label: label,
            selected: _selectedLabel == label.toLowerCase(),
            onTap: () => _applyLabel(label),
          ),
      ],
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final spacing = context.spacing;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(
          top: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
        ),
      ),
      child: SafeArea(
        top: false,
        minimum: EdgeInsets.only(bottom: spacing.md),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            spacing.margin,
            spacing.md,
            spacing.margin,
            0,
          ),
          child: ExcludeFocus(
            child: AppButton(
              label: 'Simpan Alamat',
              expand: true,
              labelMaxLines: 2,
              isLoading: _isSaving,
              onPressed: _save,
            ),
          ),
        ),
      ),
    );
  }
}

class _PrimaryToggle extends StatelessWidget {
  const _PrimaryToggle({
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final bool value;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;

    return MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Jadikan alamat utama', style: textTheme.titleMedium),
                SizedBox(height: spacing.xs),
                Text(
                  'Alamat ini dipakai sebagai alamat pengantaran default.',
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: spacing.md),
          Switch.adaptive(value: value, onChanged: enabled ? onChanged : null),
        ],
      ),
    );
  }
}

String? _validateLabel(String? value) {
  if ((value?.trim() ?? '').isEmpty) return 'Label alamat wajib diisi.';
  return null;
}

String? _validateName(String? value) {
  if ((value?.trim() ?? '').isEmpty) return 'Nama penerima wajib diisi.';
  return null;
}

String? _validatePhone(String? value) {
  final phone = value?.trim() ?? '';
  if (phone.isEmpty) return 'Nomor HP wajib diisi.';
  final digits = phone.replaceAll(RegExp(r'\D'), '');
  if (digits.length < 9 || digits.length > 15) return 'Nomor HP tidak valid.';
  return null;
}

String? _validateAddress(String? value) {
  if ((value?.trim() ?? '').isEmpty) return 'Alamat lengkap wajib diisi.';
  return null;
}
