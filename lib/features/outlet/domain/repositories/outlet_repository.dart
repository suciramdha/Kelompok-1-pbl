import '../entities/outlet_hours.dart';

abstract class OutletRepository {
  /// Status buka/tutup dari waktu server, bukan jam perangkat.
  Future<OutletStatus> fetchStatus();
}
