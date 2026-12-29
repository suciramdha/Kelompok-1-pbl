import 'dart:math';
import 'dart:typed_data';

/// Bucket publik khusus foto katalog menu.
///
/// Publik hanya berarti file dapat dibaca lewat URL. Upload, ganti, dan
/// hapus tetap dikunci policy Storage untuk owner.
const ownerMenuImageBucket = 'menu-images';

/// Batas yang sama dengan bucket Storage. Validasi client memberi pesan
/// cepat; batas bucket tetap pertahanan server.
const ownerMenuImageMaxBytes = 2 * 1024 * 1024;

enum OwnerMenuImageSource { gallery, camera }

/// Sumber foto yang benar-benar dipakai picker.
///
/// Web selalu memilih file lewat galeri; kamera web tidak dijanjikan dan
/// tidak boleh diteruskan ke plugin. Android mempertahankan pilihan owner
/// antara galeri dan kamera.
OwnerMenuImageSource resolveOwnerMenuImageSource(
  OwnerMenuImageSource source, {
  required bool isWeb,
}) {
  return isWeb ? OwnerMenuImageSource.gallery : source;
}

/// Picker platform gagal membuka pemilih foto.
///
/// Terpisah dari validasi format/ukuran agar UI bisa memberi arahan yang
/// tepat, misalnya sesi web lama yang belum memuat registrasi plugin baru
/// sesudah dependency ditambah dan hanya di-hot-reload.
class OwnerMenuImagePickerException implements Exception {
  const OwnerMenuImagePickerException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Foto menu yang sudah dipilih tetapi belum diupload.
///
/// Bytes dipakai agar alur yang sama bekerja di Android dan web. Nama file
/// asli sengaja tidak dibawa: path Storage selalu acak.
class OwnerMenuImageDraft {
  OwnerMenuImageDraft({
    required this.bytes,
    required this.contentType,
    required this.extension,
  }) {
    final detected = detectOwnerMenuImageType(bytes);
    if (bytes.isEmpty || bytes.length > ownerMenuImageMaxBytes) {
      throw const OwnerMenuImageValidationException(
        'Foto harus berukuran maksimal 2 MB.',
      );
    }
    if (detected == null ||
        detected.contentType != contentType ||
        detected.extension != extension) {
      throw const OwnerMenuImageValidationException(
        'Foto harus berformat JPEG, PNG, atau WebP.',
      );
    }
  }

  factory OwnerMenuImageDraft.validated(Uint8List bytes) {
    if (bytes.isEmpty || bytes.length > ownerMenuImageMaxBytes) {
      throw const OwnerMenuImageValidationException(
        'Foto harus berukuran maksimal 2 MB.',
      );
    }
    final detected = detectOwnerMenuImageType(bytes);
    if (detected == null) {
      throw const OwnerMenuImageValidationException(
        'Foto harus berformat JPEG, PNG, atau WebP.',
      );
    }
    return OwnerMenuImageDraft(
      bytes: bytes,
      contentType: detected.contentType,
      extension: detected.extension,
    );
  }

  final Uint8List bytes;
  final String contentType;
  final String extension;
}

class OwnerMenuImageValidationException implements Exception {
  const OwnerMenuImageValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

class OwnerMenuImageType {
  const OwnerMenuImageType(this.contentType, this.extension);

  final String contentType;
  final String extension;
}

/// Mendeteksi format dari magic bytes, bukan ekstensi atau MIME deklarasi.
OwnerMenuImageType? detectOwnerMenuImageType(Uint8List bytes) {
  if (bytes.length >= 3 &&
      bytes[0] == 0xff &&
      bytes[1] == 0xd8 &&
      bytes[2] == 0xff) {
    return const OwnerMenuImageType('image/jpeg', 'jpg');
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
    return const OwnerMenuImageType('image/png', 'png');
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
    return const OwnerMenuImageType('image/webp', 'webp');
  }
  return null;
}

final _ownerMenuImagePathPattern = RegExp(
  r'^menus/[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}\.(jpg|png|webp)$',
);

bool isOwnerMenuImageStoragePath(String path) =>
    _ownerMenuImagePathPattern.hasMatch(path);

/// Path acak UUID v4. Nama menu, slug, dan nama file asli tidak dipakai.
String ownerMenuImageStoragePath(String extension, {Random? random}) {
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
  return 'menus/$uuid.$extension';
}

/// Mengambil path bucket dari public URL Supabase Storage.
///
/// URL eksternal lama dan URL bucket lain mengembalikan `null`, sehingga
/// repository tidak pernah mencoba menghapus file yang bukan milik bucket
/// foto menu.
String? ownerMenuImagePathFromUrl(String? imageUrl) {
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
        segments[index + 4] != ownerMenuImageBucket) {
      continue;
    }
    final path = segments.sublist(index + 5).join('/');
    return isOwnerMenuImageStoragePath(path) ? path : null;
  }
  return null;
}
