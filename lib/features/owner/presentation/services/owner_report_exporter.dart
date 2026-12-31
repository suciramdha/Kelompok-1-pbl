import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/owner_report_csv.dart';
import 'owner_report_exporter_stub.dart'
    if (dart.library.js_interop) 'owner_report_exporter_web.dart'
    if (dart.library.io) 'owner_report_exporter_io.dart';

typedef OwnerReportCsvExporter = Future<OwnerReportCsvExportResult> Function(
  OwnerReportCsv csv,
);

/// Web mengunduh CSV langsung ke folder Downloads browser. Android membuka
/// share sheet sehingga owner bisa menyimpan ke Files/Drive atau mengirim
/// file. Jalur web sengaja tidak memakai share_plus: di Chrome yang
/// mendukung Web Share API, share_plus membuka dialog share dan tidak
/// mengunduh file ke Downloads.
final ownerReportCsvExporterProvider = Provider<OwnerReportCsvExporter>((ref) {
  return exportOwnerReportCsv;
});
