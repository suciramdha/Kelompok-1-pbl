/// Konfigurasi generator QRIS dinamis.
///
/// Generator memakai layanan eksternal `qrisku.my.id` sesuai keputusan
/// pemilik proyek. Ini satu-satunya panggilan jaringan di aplikasi; tidak ada
/// backend, database, atau auth di proyek ini.
abstract final class QrisConfig {
  static const endpoint = 'https://qrisku.my.id/api';

  /// Payload QRIS statis merchant Seblak Lokuak.
  ///
  /// Diisi dari QRIS resmi merchant. Jangan mengarang nilai contoh.
  static const merchantStaticPayload =
      '00020101021126610014COM.GO-JEK.WWW01189360091439258228630210G9258228630303UMI51440014ID.CO.QRIS.WWW0215ID10266476345200303UMI5204581253033605802ID5914Lokuak Lesehan6011TANAH DATAR61052729262070703A0163041E62';

  static bool get isConfigured => merchantStaticPayload.isNotEmpty;
}
