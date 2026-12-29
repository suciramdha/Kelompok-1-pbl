import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../domain/entities/profile_avatar_image.dart';

typedef ProfileAvatarImagePicker = Future<ProfileAvatarImageDraft?> Function(
  ProfileAvatarImageSource source,
);

/// Pemilih foto profil.
///
/// Android menawarkan galeri dan kamera; web memakai pemilih file yang
/// sama dengan galeri dan membaca bytes, bukan path. Resize sisi terpanjang
/// maksimum 1024 px dan kualitas 85 dilakukan picker sebelum validasi
/// magic bytes dan ukuran di [ProfileAvatarImageDraft.validated], supaya
/// foto kamera besar tidak langsung menabrak batas bucket 2 MB.
final profileAvatarImagePickerProvider = Provider<ProfileAvatarImagePicker>((
  ref,
) {
  final picker = ImagePicker();
  return (source) async {
    final resolved = resolveProfileAvatarImageSource(source, isWeb: kIsWeb);
    try {
      final picked = await picker.pickImage(
        source: switch (resolved) {
          ProfileAvatarImageSource.gallery => ImageSource.gallery,
          ProfileAvatarImageSource.camera => ImageSource.camera,
        },
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (picked == null) return null;
      return ProfileAvatarImageDraft.validated(await picked.readAsBytes());
    } on MissingPluginException {
      // Sesi web yang dimulai sebelum dependency picker ditambah hanya
      // di-hot-reload tidak memuat registrasi plugin web. Restart server
      // development dan muat ulang halaman agar picker terdaftar.
      throw const ProfileAvatarImagePickerException(
        'Pemilih foto belum tersedia di sesi ini. '
        'Muat ulang halaman lalu coba lagi.',
      );
    } on PlatformException {
      throw const ProfileAvatarImagePickerException(
        'Pemilih foto tidak dapat dibuka. Coba lagi.',
      );
    }
  };
});

/// Pesan siap tampil untuk kegagalan memilih foto profil.
String profileAvatarPickerFailureMessage(Object error) {
  return switch (error) {
    ProfileAvatarImageValidationException(:final message) => message,
    ProfileAvatarImagePickerException(:final message) => message,
    _ => 'Foto profil gagal dipilih. Coba lagi.',
  };
}
