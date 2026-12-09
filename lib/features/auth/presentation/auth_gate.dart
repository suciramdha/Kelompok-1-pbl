import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers/auth_providers.dart';
import 'widgets/login_sheet.dart';

/// Menjalankan aksi yang butuh login (deferred intent).
///
/// Bila sudah login, aksi boleh langsung lanjut. Bila belum, login sheet
/// dibuka; hasil `true` berarti sesi aktif dan aksi yang tertunda boleh
/// dilanjutkan. `false` berarti pengguna menutup sheet atau login gagal.
Future<bool> ensureAuthenticated(
  BuildContext context,
  WidgetRef ref, {
  String? reason,
}) async {
  if (ref.read(sessionProvider) != null) return true;
  final signedIn = await showLoginSheet(context, reason: reason);
  if (signedIn != true) return false;
  return ref.read(sessionProvider) != null;
}
