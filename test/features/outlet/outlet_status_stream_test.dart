import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/features/outlet/domain/entities/outlet_hours.dart';
import 'package:lokuak/features/outlet/domain/repositories/outlet_repository.dart';
import 'package:lokuak/features/outlet/presentation/providers/outlet_providers.dart';

class _SequenceOutletRepository implements OutletRepository {
  _SequenceOutletRepository(this.results);

  final List<Object> results;
  var calls = 0;

  @override
  Future<OutletStatus> fetchStatus() async {
    final result = results[calls.clamp(0, results.length - 1)];
    calls += 1;
    if (result is Exception) throw result;
    return result as OutletStatus;
  }
}

void main() {
  test(
    'status outlet polling dan mempertahankan status saat refresh gagal',
    () async {
      final open = const OutletHours().statusAt(DateTime.utc(2026, 12, 29, 5));
      final closed = const OutletHours(temporarilyClosed: true)
          .statusAt(DateTime.utc(2026, 12, 29, 5));
      final repository = _SequenceOutletRepository([
        open,
        Exception('jaringan'),
        closed,
      ]);

      final statuses = await outletStatusStream(
        repository,
        interval: const Duration(milliseconds: 1),
      ).take(2).toList();

      expect(statuses.first.isOpen, isTrue);
      expect(statuses.last.isOpen, isFalse);
      expect(repository.calls, 3);
    },
  );
}
