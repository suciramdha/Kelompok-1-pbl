import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/theme_context.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../domain/entities/saved_address.dart';
import '../providers/address_provider.dart';
import '../widgets/saved_address_card.dart';

/// Lebar maksimum konten agar tetap nyaman di handphone lebar/foldable.
const _maxContentWidth = 600.0;

/// Daftar alamat pengantaran tersimpan.
class AddressListPage extends ConsumerStatefulWidget {
  const AddressListPage({super.key});

  @override
  ConsumerState<AddressListPage> createState() => _AddressListPageState();
}

class _AddressListPageState extends ConsumerState<AddressListPage> {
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

  void _addAddress() => context.push(AppRoutes.profileAddressNew);

  void _editAddress(SavedAddress address) {
    context.push(AppRoutes.addressEditPath(address.id));
  }

  Future<void> _setPrimary(SavedAddress address) async {
    try {
      await ref.read(addressProvider.notifier).setPrimary(address.id);
      if (!mounted) return;
      _showMessage('Alamat utama diperbarui.');
    } catch (_) {
      if (!mounted) return;
      _showMessage('Gagal memperbarui alamat utama. Coba lagi.');
    }
  }

  Future<void> _deleteAddress(SavedAddress address) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          title: const Text('Hapus alamat?'),
          content: Text('${address.label} akan dihapus dari daftar alamat.'),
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
      await ref.read(addressProvider.notifier).remove(address.id);
      if (!mounted) return;
      _showMessage('Alamat dihapus.');
    } catch (_) {
      if (!mounted) return;
      _showMessage('Gagal menghapus alamat. Coba lagi.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final addressesAsync = ref.watch(addressProvider);
    final scheme = Theme.of(context).colorScheme;
    final spacing = context.spacing;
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
          'Alamat Tersimpan',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            onPressed: _addAddress,
            tooltip: 'Tambah alamat',
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: addressesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => AppEmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Alamat gagal dimuat',
          message: 'Periksa koneksi internet lalu coba lagi.',
          actionLabel: 'Coba Lagi',
          onAction: () => ref.invalidate(addressProvider),
        ),
        data: (addresses) {
          if (addresses.isEmpty) {
            return AppEmptyState(
              icon: Icons.add_location_alt_outlined,
              title: 'Belum ada alamat',
              message:
                  'Tambahkan alamat pengantaran supaya pesananmu diantar ke '
                  'tempat yang tepat.',
              actionLabel: 'Tambah Alamat',
              onAction: _addAddress,
            );
          }
          return SafeArea(
            top: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _maxContentWidth),
                child: ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    spacing.margin,
                    spacing.lg,
                    spacing.margin,
                    spacing.xl,
                  ),
                  itemCount: addresses.length,
                  separatorBuilder: (context, index) =>
                      SizedBox(height: spacing.lg),
                  itemBuilder: (context, index) {
                    final address = addresses[index];
                    return SavedAddressCard(
                      address: address,
                      onEdit: () => _editAddress(address),
                      onDelete: () => _deleteAddress(address),
                      onSetPrimary: () => _setPrimary(address),
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
