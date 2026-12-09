/// Konfigurasi peta raster OpenStreetMap untuk pemilih lokasi.
///
/// Tidak ada API key: tile OSM dibuka untuk penggunaan ringan, dengan syarat
/// atribusi terlihat dan User-Agent yang mengidentifikasi aplikasi.
abstract final class MapConfig {
  /// Template tile OSM standar (z/x/y).
  static const tileUrlTemplate =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  /// Dipakai sebagai User-Agent tile agar permintaan bisa dikenali.
  ///
  /// Jangan memakai `com.example.*`: kebijakan pemakaian tile OSM menolak
  /// aplikasi contoh/anonim, sehingga permintaan bisa diblokir. Gunakan
  /// applicationId asli aplikasi ini.
  static const userAgentPackageName = 'id.lokuak.app';

  /// Atribusi wajib yang ditampilkan di atas peta.
  static const attributionText = '© OpenStreetMap contributors';

  /// Zoom native tertinggi yang didukung tile OSM.
  static const maxNativeZoom = 19;

  /// Zoom saat peta dipusatkan ke lokasi perangkat atau hasil pencarian.
  static const focusedZoom = 17.0;

  /// Jeda setelah peta berhenti digeser sebelum reverse geocoding.
  static const reverseGeocodeDebounce = Duration(milliseconds: 700);

  /// Titik awal peta bila belum ada alamat/lokasi perangkat.
  static const defaultLatitude = -6.9025;
  static const defaultLongitude = 107.5935;
  static const defaultZoom = 16.0;
}
