import 'dart:math';
import 'dart:typed_data';

/// Bucket publik khusus foto profil pengguna.
///
/// Publik hanya berarti file dapat dibaca lewat URL. Upload, ganti, dan
/// hapus tetap dikunci policy Storage ke folder milik pengguna sendiri:
/// `avatars/<auth.uid()>/<uuid-v4>.<jpg|png|webp>`. Bucket foto menu
/// (`menu-images`) tidak dipakai karena policy-nya khusus owner.
const profileAvatarBucket = 'profile-images';

/// Batas yang sama dengan bucket Storage. Validasi client memberi pesan
/// cepat; batas bucket tetap pertahanan server.
const profileAvatarMaxBytes = 2 * 1024 * 1024;

enum ProfileAvatarImageSource { gallery, camera }

/// Sumber foto yang benar-benar dipakai picker.
///
/// Web selalu memilih file lewat galeri; kamera web tidak dijanjikan dan
/// tidak boleh diteruskan ke plugin. Android mempertahankan pilihan
/// pengguna antara galeri dan kamera.
ProfileAvatarImageSource resolveProfileAvatarImageSource(
  ProfileAvatarImageSource source, {
  required bool isWeb,
}) {
  return isWeb ? ProfileAvatarImageSource.gallery : source;
}

/// Picker platform gagal membuka pemilih foto.
///
/// Terpisah dari validasi format/ukuran agar UI bisa memberi arahan yang
/// tepat, misalnya sesi web lama yang belum memuat registrasi plugin baru
/// sesudah dependency ditambah dan hanya di-hot-reload.
class ProfileAvatarImagePickerException implements Exception {
  const ProfileAvatarImagePickerException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Foto profil yang sudah dipilih tetapi belum diupload.
///
/// Bytes dipakai agar alur yang sama bekerja di Android dan web, termasuk
/// pratinjau sebelum disimpan. Nama file asli sengaja tidak dibawa: path
/// Storage selalu acak di folder pengguna.
class ProfileAvatarImageDraft {
  ProfileAvatarImageDraft({
    required this.bytes,
    required this.contentType,
    required this.extension,
  }) {
    final detected = detectProfileAvatarImageType(bytes);
    if (bytes.isEmpty || bytes.length > profileAvatarMaxBytes) {
      throw const ProfileAvatarImageValidationException(
        'Foto profil harus berukuran maksimal 2 MB.',
      );
    }
    if (detected == null ||
        detected.contentType != contentType ||
        detected.extension != extension) {
      throw const ProfileAvatarImageValidationException(
        'Foto profil harus berformat JPEG, PNG, atau WebP.',
      );
    }
  }

  factory ProfileAvatarImageDraft.validated(Uint8List bytes) {
    if (bytes.isEmpty || bytes.length > profileAvatarMaxBytes) {
      throw const ProfileAvatarImageValidationException(
        'Foto profil harus berukuran maksimal 2 MB.',
      );
    }
    final detected = detectProfileAvatarImageType(bytes);
    if (detected == null) {
      throw const ProfileAvatarImageValidationException(
        'Foto profil harus berformat JPEG, PNG, atau WebP.',
      );
    }
    return ProfileAvatarImageDraft(
      bytes: bytes,
      contentType: detected.contentType,
      extension: detected.extension,
    );
  }

  final Uint8List bytes;
  final String contentType;
  final String extension;
}

class ProfileAvatarImageValidationException implements Exception {
  const ProfileAvatarImageValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ProfileAvatarImageType {
  const ProfileAvatarImageType(this.contentType, this.extension);

  final String contentType;
  final String extension;
}

/// Mendeteksi format dari magic bytes, bukan ekstensi atau MIME deklarasi.
ProfileAvatarImageType? detectProfileAvatarImageType(Uint8List bytes) {
  if (bytes.length >= 3 &&
      bytes[0] == 0xff &&
      bytes[1] == 0xd8 &&
      bytes[2] == 0xff) {
    return const ProfileAvatarImageType('image/jpeg', 'jpg');
  }
  if (bytes.length >= 8 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4e &&
      bytes[3] == 0x47 &&
      bytes[4] == 0x0d &&
      bytes[5] == 0x0a &&
      bytes[6] == 0x1a &&
      bytes[7] == 0x0a) {
    return const ProfileAvatarImageType('image/png', 'png');
  }
  if (bytes.length >= 12 &&
      bytes[0] == 0x52 && // R
      bytes[1] == 0x49 && // I
      bytes[2] == 0x46 && // F
      bytes[3] == 0x46 && // F
      bytes[8] == 0x57 && // W
      bytes[9] == 0x45 && // E
      bytes[10] == 0x42 && // B
      bytes[11] == 0x50) {
    // P
    return const ProfileAvatarImageType('image/webp', 'webp');
  }
  return null;
}

final _profileAvatarPathPattern = RegExp(
  r'^avatars/([^/]+)/[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}\.(jpg|png|webp)$',
);

/// Path sah hanya di folder [userId] bila pemiliknya disebutkan, sehingga
/// repository tidak pernah menghapus foto profil akun lain.
bool isProfileAvatarImageStoragePath(String path, {String? userId}) {
  final match = _profileAvatarPathPattern.firstMatch(path);
  if (match == null) return false;
  final owner = userId?.trim() ?? '';
  return owner.isEmpty || match.group(1) == owner;
}

/// Path acak UUID v4 di folder pengguna. Nama file asli tidak dipakai.
///
/// Di server, policy Storage tetap memastikan segmen folder sama dengan
/// `auth.uid()`; validasi di sini hanya menolak segmen yang jelas rusak.
String profileAvatarImageStoragePath(
  String userId,
  String extension, {
  Random? random,
}) {
  final owner = userId.trim();
  if (owner.isEmpty || owner.contains('/') || owner.contains(r'\')) {
    throw const ProfileAvatarImageValidationException(
      'Foto profil tidak dapat disimpan untuk akun ini.',
    );
  }
  if (!const {'jpg', 'png', 'webp'}.contains(extension)) {
    throw const ProfileAvatarImageValidationException(
      'Foto profil harus berformat JPEG, PNG, atau WebP.',
    );
  }
  final source = random ?? Random.secure();
  final bytes = List<int>.generate(16, (_) => source.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  String hex(int start, int end) => bytes
      .sublist(start, end)
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  final uuid =
      '${hex(0, 4)}-${hex(4, 6)}-${hex(6, 8)}-${hex(8, 10)}-${hex(10, 16)}';
  return 'avatars/$owner/$uuid.$extension';
}

/// Mengambil path bucket dari public URL Supabase Storage.
///
/// URL eksternal lama, URL bucket lain (termasuk `menu-images`), dan path
/// folder pengguna lain mengembalikan `null`, sehingga repository tidak
/// pernah mencoba menghapus file yang bukan foto profil miliknya.
String? profileAvatarImagePathFromUrl(String? imageUrl, {String? userId}) {
  final text = imageUrl?.trim() ?? '';
  if (text.isEmpty) return null;
  final uri = Uri.tryParse(text);
  if (uri == null) return null;
  final segments = uri.pathSegments;
  for (var index = 0; index + 4 < segments.length; index++) {
    if (segments[index] != 'storage' ||
        segments[index + 1] != 'v1' ||
        segments[index + 2] != 'object' ||
        segments[index + 3] != 'public' ||
        segments[index + 4] != profileAvatarBucket) {
      continue;
    }
    final path = segments.sublist(index + 5).join('/');
    return isProfileAvatarImageStoragePath(path, userId: userId) ? path : null;
  }
  return null;
}
