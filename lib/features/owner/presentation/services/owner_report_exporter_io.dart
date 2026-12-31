import 'package:share_plus/share_plus.dart';

import '../models/owner_report_csv.dart';

/// Android/native: share sheet sistem untuk simpan atau kirim file.
Future<OwnerReportCsvExportResult> exportOwnerReportCsv(
  OwnerReportCsv csv,
) async {
  final result = await SharePlus.instance.share(
    ShareParams(
      files: [
        XFile.fromData(csv.bytes, name: csv.fileName, mimeType: 'text/csv'),
      ],
      fileNameOverrides: [csv.fileName],
      subject: 'Laporan penjualan Lokuak',
      text: 'Laporan penjualan Lokuak',
    ),
  );
  return switch (result.status) {
    ShareResultStatus.success => OwnerReportCsvExportResult.shared,
    ShareResultStatus.dismissed => OwnerReportCsvExportResult.dismissed,
    ShareResultStatus.unavailable => throw StateError(
      'Share sheet tidak tersedia di perangkat ini.',
    ),
  };
}
