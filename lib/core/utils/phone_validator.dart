/// Validasi nomor handphone Indonesia; nomor yang lolos wajib dapat dinormalisasi `kasirWhatsAppUrl` ke wa.me.
String? validateIndonesianPhone(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'Nomor handphone wajib diisi.';
  }

  const invalidMessage =
      'Nomor handphone tidak valid. Gunakan nomor Indonesia yang aktif.';
  final stripped = value.replaceAll(RegExp(r'[\s\-().]'), '');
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
      digits.length < 11 ||
      digits.length > 15) {
    return invalidMessage;
  }
  return null;
}
