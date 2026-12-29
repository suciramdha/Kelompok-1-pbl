// MOCK ONLY — repository palsu untuk test; bukan sumber data aplikasi.
import 'package:lokuak/features/outlet/domain/entities/outlet_hours.dart';
import 'package:lokuak/features/outlet/domain/repositories/outlet_repository.dart';

class FakeOutletRepository implements OutletRepository {
  FakeOutletRepository({OutletStatus? status})
    : status =
          status ?? const OutletHours().statusAt(DateTime.utc(2026, 12, 29, 5));

  OutletStatus status;
  Object? error;

  @override
  Future<OutletStatus> fetchStatus() async {
    final failure = error;
    if (failure != null) throw failure;
    return status;
  }
}
