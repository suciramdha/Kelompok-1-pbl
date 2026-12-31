import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../models/owner_report_csv.dart';

/// Web: unduh langsung lewat Blob URL dan anchor download, tanpa dialog
/// share. Nama file persis [OwnerReportCsv.fileName].
Future<OwnerReportCsvExportResult> exportOwnerReportCsv(
  OwnerReportCsv csv,
) async {
  final blob = web.Blob(
    [csv.bytes.toJS].toJS,
    web.BlobPropertyBag(type: 'text/csv;charset=utf-8'),
  );
  final url = web.URL.createObjectURL(blob);
  final anchor = web.HTMLAnchorElement()
    ..href = url
    ..download = csv.fileName
    ..style.display = 'none';
  web.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  // Beri browser waktu memulai unduhan sebelum Blob URL dicabut.
  unawaited(
    Future<void>.delayed(const Duration(seconds: 5), () {
      web.URL.revokeObjectURL(url);
    }),
  );
  return OwnerReportCsvExportResult.downloaded;
}
