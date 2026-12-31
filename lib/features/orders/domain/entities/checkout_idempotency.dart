import 'dart:convert';
import 'dart:math';

import 'order_item_selection.dart';

/// UUID v4 untuk satu niat checkout.
///
/// Kunci dibuat client dan dipertahankan selama isi checkout yang sama
/// dicoba lagi, misalnya sesudah timeout. Server memakai kunci ini bersama
/// ID pengguna sebagai penanda idempotency.
String newCheckoutRequestId([Random? random]) {
  final source = random ?? Random.secure();
  final bytes = List<int>.generate(16, (_) => source.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  String hex(int start, int end) => bytes
      .sublist(start, end)
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex(0, 4)}-${hex(4, 6)}-${hex(6, 8)}-'
      '${hex(8, 10)}-${hex(10, 16)}';
}

String? _normalizedNote(String? value) {
  final trimmed = value?.trim() ?? '';
  return trimmed.isEmpty ? null : trimmed;
}

/// Tanda kanonis satu niat checkout di client.
///
/// Urutan item dan opsi tidak mengubah tanda. Perubahan menu, jumlah,
/// opsi, cara pengambilan, alamat delivery, pembayaran, catatan, atau
/// nomor handphone menghasilkan tanda berbeda sehingga kunci checkout
/// harus diganti. Nomor handphone hanya ikut tanda client karena nomor itu
/// disimpan ke profil sebelum checkout, bukan dikirim sebagai field RPC
/// pesanan.
String checkoutRequestSignature({
  required List<OrderItemSelection> items,
  required String fulfillment,
  required String paymentMethod,
  String? addressId,
  String? note,
  String? phone,
}) {
  final canonicalItems = [
    for (final item in items)
      <String, Object?>{
        'menu_id': item.menuId,
        'quantity': item.quantity,
        'note': _normalizedNote(item.note),
        'options': [
          for (final option in item.options)
            <String, Object?>{
              'option_id': option.optionId,
              'quantity': option.quantity,
            },
        ]..sort((a, b) => jsonEncode(a).compareTo(jsonEncode(b))),
      },
  ]..sort((a, b) => jsonEncode(a).compareTo(jsonEncode(b)));

  return jsonEncode(<String, Object?>{
    'items': canonicalItems,
    'fulfillment': fulfillment,
    'payment_method': paymentMethod,
    'address_id': fulfillment == 'delivery' ? addressId : null,
    'note': _normalizedNote(note),
    'phone': _normalizedNote(phone),
  });
}
