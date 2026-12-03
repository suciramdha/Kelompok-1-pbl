/// Utilitas payload QRIS (format EMVCo TLV).
///
/// Dipakai untuk memverifikasi hasil generator eksternal sebelum QR
/// ditampilkan ke pengguna. Generator pihak ketiga tidak memvalidasi input
/// dan tidak memperbaiki indikator statis/dinamis, jadi hasilnya harus
/// diperiksa ulang di sini.
library;

import 'dart:convert';

class QrisFormatException implements Exception {
  const QrisFormatException(this.message);

  final String message;

  @override
  String toString() => 'QrisFormatException: $message';
}

/// Satu field TLV: tag 2 digit, panjang 2 digit, lalu nilai.
class QrisField {
  const QrisField(this.tag, this.value);

  final String tag;
  final String value;
}

abstract final class QrisPayload {
  static const amountTag = '54';
  static const crcTag = '63';
  static const dynamicIndicator = '12';
  static const staticIndicator = '11';

  /// Tag tip/convenience fee yang harus hilang saat nominal ditetapkan.
  static const tipTags = {'55', '56', '57'};

  /// Tag merchant account info; tidak boleh berubah saat nominal ditambahkan.
  static bool isMerchantTag(String tag) {
    final value = int.tryParse(tag);
    return value != null && value >= 26 && value <= 51;
  }

  /// Memecah payload menjadi field TLV. Panjang dihitung dalam byte UTF-8
  /// sesuai spesifikasi EMVCo.
  static List<QrisField> parse(String payload) {
    final bytes = utf8.encode(payload);
    final fields = <QrisField>[];
    var index = 0;

    while (index < bytes.length) {
      if (index + 4 > bytes.length) {
        throw const QrisFormatException('Tag terpotong di akhir payload');
      }
      final tag = _ascii(bytes, index, index + 2);
      final length = int.tryParse(_ascii(bytes, index + 2, index + 4));
      if (!_isDigits(tag) || length == null) {
        throw QrisFormatException('Header TLV tidak valid di posisi $index');
      }
      final start = index + 4;
      final end = start + length;
      if (end > bytes.length) {
        throw QrisFormatException('Panjang tag $tag melebihi payload');
      }
      try {
        fields.add(QrisField(tag, utf8.decode(bytes.sublist(start, end))));
      } on FormatException {
        throw QrisFormatException('Nilai tag $tag bukan UTF-8 valid');
      }
      index = end;
    }

    if (fields.length < 2) {
      throw const QrisFormatException('Payload terlalu pendek');
    }
    return fields;
  }

  /// Nilai untuk [tag], atau null jika tidak ada.
  static String? valueOf(List<QrisField> fields, String tag) {
    for (final field in fields) {
      if (field.tag == tag) return field.value;
    }
    return null;
  }

  /// Menyusun ulang field menjadi payload (tanpa CRC baru).
  static String encode(List<QrisField> fields) {
    final buffer = StringBuffer();
    for (final field in fields) {
      final length = utf8.encode(field.value).length;
      if (length > 99) {
        throw QrisFormatException('Nilai tag ${field.tag} lebih dari 99 byte');
      }
      buffer
        ..write(field.tag)
        ..write(length.toString().padLeft(2, '0'))
        ..write(field.value);
    }
    return buffer.toString();
  }

  /// CRC16/CCITT-FALSE (poly 0x1021, init 0xFFFF) sesuai EMVCo.
  static int crc16(String data) => crc16Bytes(utf8.encode(data));

  /// Varian byte dari [crc16]; dipakai saat panjang dihitung per byte.
  static int crc16Bytes(List<int> bytes) {
    var crc = 0xFFFF;
    for (final byte in bytes) {
      crc ^= byte << 8;
      for (var bit = 0; bit < 8; bit++) {
        crc = (crc & 0x8000) != 0
            ? ((crc << 1) ^ 0x1021) & 0xFFFF
            : (crc << 1) & 0xFFFF;
      }
    }
    return crc;
  }

  /// CRC dalam 4 digit hex huruf besar.
  static String crcHex(String data) =>
      crc16(data).toRadixString(16).padLeft(4, '0').toUpperCase();

  /// Memvalidasi QRIS statis merchant sebelum dikirim ke generator.
  static void validateStatic(String payload) {
    final fields = parse(payload);
    final version = valueOf(fields, '00');
    if (version != '01') {
      throw QrisFormatException('Versi QRIS tidak dikenal: $version');
    }
    final indicator = valueOf(fields, '01');
    if (indicator != staticIndicator && indicator != dynamicIndicator) {
      throw QrisFormatException('Indikator QRIS tidak valid: $indicator');
    }
    if (!fields.any((field) => isMerchantTag(field.tag))) {
      throw const QrisFormatException('Data merchant tidak ditemukan');
    }
    if (valueOf(fields, '58') == null || valueOf(fields, '59') == null) {
      throw const QrisFormatException('Negara atau nama merchant tidak ada');
    }
    _validateCrc(payload);
  }

  /// Menambahkan nominal dan mengubah payload menjadi QRIS dinamis.
  static String withAmount(String payload, int amountRupiah) {
    validateStatic(payload);
    if (amountRupiah <= 0) {
      throw const QrisFormatException('Nominal harus lebih dari nol');
    }

    final fields = parse(payload).where((field) {
      if (field.tag == crcTag) return false;
      if (tipTags.contains(field.tag)) return false;
      if (field.tag == amountTag) return false;
      return true;
    }).toList();

    _upsert(fields, '01', dynamicIndicator);
    _upsert(fields, amountTag, '$amountRupiah');
    fields.sort((a, b) => int.parse(a.tag).compareTo(int.parse(b.tag)));

    final body = '${encode(fields)}6304';
    return '$body${crcHex(body)}';
  }

  /// Memperbaiki indikator statis menjadi dinamis bila generator lupa.
  static String ensureDynamic(String payload) {
    final fields = parse(payload);
    if (valueOf(fields, '01') == dynamicIndicator) {
      _validateCrc(payload);
      return payload;
    }
    if (valueOf(fields, '01') != staticIndicator) {
      throw const QrisFormatException('Indikator QRIS tidak valid');
    }
    final body = <QrisField>[
      for (final field in fields)
        if (field.tag != crcTag) field,
    ];
    _upsert(body, '01', dynamicIndicator);
    final encoded = '${encode(body)}6304';
    return '$encoded${crcHex(encoded)}';
  }

  /// Memastikan [generated] adalah turunan sah dari [source] dengan nominal
  /// [amountRupiah]: CRC valid, merchant tidak berubah, tidak ada tag asing.
  static void assertMatches({
    required String source,
    required String generated,
    required int amountRupiah,
  }) {
    final sourceFields = parse(source);
    final generatedFields = parse(generated);
    _validateCrc(generated);

    final amount = valueOf(generatedFields, amountTag);
    if (amount != '$amountRupiah') {
      throw QrisFormatException(
        'Nominal QRIS tidak sesuai: $amount != $amountRupiah',
      );
    }
    if (valueOf(generatedFields, '01') != dynamicIndicator) {
      throw const QrisFormatException('QRIS hasil generate masih statis');
    }

    for (final field in sourceFields) {
      if (field.tag == crcTag || field.tag == amountTag) continue;
      if (field.tag == '01' || tipTags.contains(field.tag)) continue;
      final actual = valueOf(generatedFields, field.tag);
      if (actual != field.value) {
        throw QrisFormatException('Tag ${field.tag} berubah setelah generate');
      }
    }

    final allowed = <String>{
      crcTag,
      amountTag,
      '01',
      for (final field in sourceFields) field.tag,
    };
    for (final field in generatedFields) {
      if (!allowed.contains(field.tag)) {
        throw QrisFormatException('Tag asing muncul: ${field.tag}');
      }
    }
  }

  static void _validateCrc(String payload) {
    if (payload.length < 8) {
      throw const QrisFormatException('Payload terlalu pendek');
    }
    final fields = parse(payload);
    final last = fields.last;
    if (last.tag != crcTag || last.value.length != 4) {
      throw const QrisFormatException('Field CRC tidak ada di akhir payload');
    }
    final expected = crcHex(payload.substring(0, payload.length - 4));
    if (last.value.toUpperCase() != expected) {
      throw const QrisFormatException('CRC QRIS tidak valid');
    }
  }

  static void _upsert(List<QrisField> fields, String tag, String value) {
    final index = fields.indexWhere((field) => field.tag == tag);
    if (index >= 0) {
      fields[index] = QrisField(tag, value);
    } else {
      fields.add(QrisField(tag, value));
    }
  }

  static String _ascii(List<int> bytes, int start, int end) =>
      String.fromCharCodes(bytes.sublist(start, end));

  static bool _isDigits(String value) =>
      value.isNotEmpty &&
      value.codeUnits.every((unit) => unit >= 0x30 && unit <= 0x39);
}
