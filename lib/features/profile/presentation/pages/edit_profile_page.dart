import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/theme_context.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/ui/app_button.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../address/presentation/providers/address_provider.dart';
import '../../domain/entities/profile_avatar_image.dart';
import '../../domain/entities/user_profile.dart';
import '../models/profile_data.dart';
import '../providers/profile_avatar_picker_provider.dart';
import '../providers/profile_provider.dart';
import '../widgets/edit_profile_address_card.dart';
import '../widgets/edit_profile_avatar_section.dart';
import '../widgets/edit_profile_data_card.dart';

/// Lebar maksimum konten agar tetap nyaman di handphone lebar/foldable.
const _maxContentWidth = 600.0;

class EditProfilePage extends ConsumerStatefulWidget {
  const EditProfilePage({super.key});

  @override
  ConsumerState<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends ConsumerState<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _usernameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;

  /// ID pengguna hanya ditampilkan, tidak bisa diubah.
  late final TextEditingController _userIdController;

  /// Field diisi sekali dari profil yang termuat agar ketikan pengguna tidak
  /// tertimpa saat provider memperbarui state.
  bool _fieldsSynced = false;
  bool _saving = false;
  bool _submitAttempted = false;
  bool _pickingPhoto = false;

  /// Foto pilihan terbaru yang belum disimpan, beserta tanda hapus foto
  /// tersimpan. Keduanya baru diterapkan saat Simpan ditekan.
  ProfileAvatarImageDraft? _avatarDraft;
  bool _removeAvatar = false;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(profileProvider).value;
    _nameController = TextEditingController(text: profile?.name ?? '');
    _usernameController = TextEditingController(
      text: normalizeProfileUsername(profile?.username ?? ''),
    );
    _phoneController = TextEditingController(text: profile?.phone ?? '');
    _emailController = TextEditingController(text: profile?.email ?? '');
    _userIdController = TextEditingController(text: profile?.userId ?? '');
    _fieldsSynced = profile != null;
  }

  void _syncFields(ProfileData profile) {
    if (_fieldsSynced) return;
    _fieldsSynced = true;
    _nameController.text = profile.name;
    _usernameController.text = normalizeProfileUsername(profile.username);
    _phoneController.text = profile.phone;
    _emailController.text = profile.email;
    _userIdController.text = profile.userId;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _userIdController.dispose();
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

  bool _hasPhoto(ProfileData profile) =>
      _avatarDraft != null ||
      (!_removeAvatar && (profile.avatarUrl?.trim().isNotEmpty ?? false));

  Future<void> _changePhoto(ProfileData profile) async {
    if (_saving || _pickingPhoto) return;
    final hasPhoto = _hasPhoto(profile);

    // Web tanpa foto tersimpan langsung membuka pemilih file; sheet hanya
    // diperlukan bila ada pilihan kamera (Android) atau aksi hapus.
    _PhotoAction? action;
    if (kIsWeb && !hasPhoto) {
      action = _PhotoAction.gallery;
    } else {
      action = await showModalBottomSheet<_PhotoAction>(
        context: context,
        showDragHandle: true,
        builder: (sheetContext) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library_rounded),
                title: const Text('Pilih dari galeri'),
                onTap: () =>
                    Navigator.of(sheetContext).pop(_PhotoAction.gallery),
              ),
              if (!kIsWeb)
                ListTile(
                  leading: const Icon(Icons.photo_camera_rounded),
                  title: const Text('Ambil foto'),
                  onTap: () =>
                      Navigator.of(sheetContext).pop(_PhotoAction.camera),
                ),
              if (hasPhoto)
                ListTile(
                  leading: Icon(
                    Icons.delete_outline_rounded,
                    color: Theme.of(sheetContext).colorScheme.error,
                  ),
                  title: Text(
                    'Hapus foto',
                    style: TextStyle(
                      color: Theme.of(sheetContext).colorScheme.error,
                    ),
                  ),
                  onTap: () =>
                      Navigator.of(sheetContext).pop(_PhotoAction.remove),
                ),
            ],
          ),
        ),
      );
    }
    if (action == null || !mounted) return;

    if (action == _PhotoAction.remove) {
      setState(() {
        _avatarDraft = null;
        // Draft yang belum tersimpan cukup dibuang; tanda hapus hanya
        // untuk foto yang benar-benar sudah tersimpan di profil.
        _removeAvatar = profile.avatarUrl?.trim().isNotEmpty ?? false;
      });
      return;
    }

    setState(() => _pickingPhoto = true);
    try {
      final draft = await ref.read(profileAvatarImagePickerProvider)(
        action == _PhotoAction.camera
            ? ProfileAvatarImageSource.camera
            : ProfileAvatarImageSource.gallery,
      );
      if (!mounted || draft == null) return;
      setState(() {
        _avatarDraft = draft;
        _removeAvatar = false;
      });
    } catch (error) {
      if (mounted) _showMessage(profileAvatarPickerFailureMessage(error));
    } finally {
      if (mounted) setState(() => _pickingPhoto = false);
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _submitAttempted = true);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _saving = true);
    try {
      await ref
          .read(profileProvider.notifier)
          .saveProfile(
            name: _nameController.text.trim(),
            username: normalizeProfileUsername(_usernameController.text),
            phone: _phoneController.text.trim(),
            avatarDraft: _avatarDraft,
            removeAvatar: _removeAvatar,
          );
      if (!mounted) return;
      _showMessage('Perubahan profil berhasil disimpan.');
      _back();
    } on UsernameTaken {
      if (mounted) _showMessage('Username sudah dipakai akun lain.');
    } on PermissionDenied {
      if (mounted) {
        _showMessage('Kamu tidak punya izin mengubah profil ini.');
      }
    } on AppFailure {
      if (mounted) _showMessage('Perubahan profil gagal disimpan. Coba lagi.');
    } catch (_) {
      if (mounted) _showMessage('Perubahan profil gagal disimpan. Coba lagi.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    final primaryAddress = ref.watch(primaryAddressProvider);
    final scheme = Theme.of(context).colorScheme;
    final spacing = context.spacing;
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.5;

    ref.listen<AsyncValue<ProfileData?>>(profileProvider, (_, next) {
      final value = next.value;
      if (value != null) _syncFields(value);
    });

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
          'Edit Profil',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          Padding(
            padding: EdgeInsets.only(right: spacing.lg),
            child: Center(
              child: ExcludeFocus(
                child: AppButton(
                  label: 'Simpan',
                  isLoading: _saving,
                  onPressed: _saving ? null : _save,
                  padding: EdgeInsets.symmetric(
                    horizontal: spacing.md,
                    vertical: spacing.sm,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: profile.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => AppEmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Profil gagal dimuat',
          message: 'Periksa koneksi internet lalu coba lagi.',
          actionLabel: 'Coba Lagi',
          onAction: () => ref.read(profileProvider.notifier).reload(),
        ),
        data: (value) {
          if (value == null) {
            return const AppEmptyState(
              icon: Icons.person_outline_rounded,
              title: 'Belum masuk',
              message: 'Masuk dulu untuk melihat dan mengubah profil.',
            );
          }
          return SafeArea(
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
                      EditProfileAvatarSection(
                        name: value.name,
                        avatarUrl: _removeAvatar ? null : value.avatarUrl,
                        previewBytes: _avatarDraft?.bytes,
                        onChangePhoto: () => _changePhoto(value),
                      ),
                      SizedBox(height: spacing.lg),
                      EditProfileDataCard(
                        nameController: _nameController,
                        usernameController: _usernameController,
                        phoneController: _phoneController,
                        emailController: _emailController,
                        userIdController: _userIdController,
                        memberSince: value.memberSince,
                      ),
                      SizedBox(height: spacing.lg),
                      EditProfileAddressCard(
                        addressLabel:
                            primaryAddress?.label ??
                            'Belum ada alamat tersimpan',
                        address:
                            primaryAddress?.addressLine ??
                            'Tambahkan alamat pengantaran supaya pesananmu '
                                'diantar ke tempat yang tepat.',
                        onManageAddresses: () =>
                            context.push(AppRoutes.profileAddresses),
                      ),
                      SizedBox(height: spacing.lg),
                      _ActionSection(onSave: _save, onCancel: _back),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ActionSection extends StatelessWidget {
  const _ActionSection({required this.onSave, required this.onCancel});

  final VoidCallback onSave;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeFocus(
          child: AppButton(
            label: 'Simpan Perubahan',
            icon: Icons.check_circle_rounded,
            labelMaxLines: 2,
            expand: true,
            onPressed: onSave,
          ),
        ),
        SizedBox(height: spacing.md),
        AppButton(
          label: 'Batal',
          variant: AppButtonVariant.neutral,
          labelMaxLines: 2,
          expand: true,
          onPressed: onCancel,
        ),
      ],
    );
  }
}

enum _PhotoAction { gallery, camera, remove }
