import 'package:flutter/material.dart';

import '../../../app/theme/theme_context.dart';

/// Lebar maksimum konten agar tetap nyaman di handphone lebar/foldable.
const double _maxContentWidth = 600;

/// Halaman yang menggantikan aplikasi saat `SUPABASE_URL` atau
/// `SUPABASE_ANON_KEY` belum diisi lewat `--dart-define`.
///
/// Ditampilkan sebagai ganti crash tanpa penjelasan, dengan petunjuk
/// konfigurasi yang bisa dijalankan ulang oleh pengembang.
class SupabaseSetupPage extends StatelessWidget {
  const SupabaseSetupPage({super.key, required this.missingVariables});

  /// Variabel `--dart-define` yang belum diisi, mis. `SUPABASE_URL`.
  final List<String> missingVariables;

  static const _runCommand =
      'flutter run \\\n'
      '  --dart-define=SUPABASE_URL=<url-project-dev> \\\n'
      '  --dart-define=SUPABASE_ANON_KEY=<anon-key-project-dev>';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final spacing = context.spacing;
    final radius = context.radius;

    final monoStyle = textTheme.bodySmall?.copyWith(fontFamily: 'monospace');

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxContentWidth),
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: spacing.margin,
                vertical: spacing.xl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: EdgeInsets.all(spacing.lg),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainer,
                      borderRadius: radius.xlRadius,
                    ),
                    child: ExcludeSemantics(
                      child: Icon(
                        Icons.link_off_rounded,
                        color: scheme.primary,
                      ),
                    ),
                  ),
                  SizedBox(height: spacing.lg),
                  Semantics(
                    header: true,
                    child: Text(
                      'Konfigurasi Supabase belum lengkap',
                      style: textTheme.headlineMedium,
                    ),
                  ),
                  SizedBox(height: spacing.sm),
                  Text(
                    'Aplikasi tidak bisa terhubung ke Supabase karena variabel '
                    'konfigurasi wajib belum diisi.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  if (missingVariables.isNotEmpty) ...[
                    SizedBox(height: spacing.lg),
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(spacing.lg),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerLowest,
                        borderRadius: radius.lgRadius,
                        border: Border.all(color: scheme.outlineVariant),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final variable in missingVariables)
                            Padding(
                              padding: EdgeInsets.symmetric(
                                vertical: spacing.xs,
                              ),
                              child: Row(
                                children: [
                                  ExcludeSemantics(
                                    child: Icon(
                                      Icons.circle,
                                      size: spacing.sm,
                                      color: scheme.error,
                                    ),
                                  ),
                                  SizedBox(width: spacing.sm),
                                  Expanded(
                                    child: Text(
                                      variable,
                                      style: monoStyle?.copyWith(
                                        color: scheme.onSurface,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                  SizedBox(height: spacing.xl),
                  Text(
                    'Jalankan aplikasi dengan perintah berikut:',
                    style: textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  SizedBox(height: spacing.sm),
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(spacing.lg),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerLow,
                      borderRadius: radius.mdRadius,
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                    child: Text(
                      _runCommand,
                      softWrap: true,
                      style: monoStyle?.copyWith(color: scheme.onSurface),
                    ),
                  ),
                  SizedBox(height: spacing.md),
                  Text.rich(
                    TextSpan(
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                      children: [
                        const TextSpan(text: 'Nilai bisa diambil dari file '),
                        TextSpan(
                          text: '.env.example',
                          style: monoStyle?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const TextSpan(text: ' yang disalin menjadi '),
                        TextSpan(
                          text: '.env',
                          style: monoStyle?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const TextSpan(
                          text: ' lalu diisi. Flutter tidak membaca ',
                        ),
                        TextSpan(
                          text: '.env',
                          style: monoStyle?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const TextSpan(
                          text: ' otomatis, jadi nilainya tetap dioper lewat ',
                        ),
                        TextSpan(
                          text: '--dart-define',
                          style: monoStyle?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const TextSpan(text: ' seperti di atas.'),
                      ],
                    ),
                  ),
                  SizedBox(height: spacing.lg),
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(spacing.lg),
                    decoration: BoxDecoration(
                      color: scheme.errorContainer,
                      borderRadius: radius.lgRadius,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ExcludeSemantics(
                          child: Icon(
                            Icons.gpp_bad_outlined,
                            color: scheme.onErrorContainer,
                          ),
                        ),
                        SizedBox(width: spacing.sm),
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              style: textTheme.bodySmall?.copyWith(
                                color: scheme.onErrorContainer,
                              ),
                              children: [
                                const TextSpan(
                                  text: 'Jangan pernah memakai kunci ',
                                ),
                                TextSpan(
                                  text: 'service_role',
                                  style: monoStyle?.copyWith(
                                    color: scheme.onErrorContainer,
                                  ),
                                ),
                                const TextSpan(
                                  text:
                                      ' di aplikasi ini. Aplikasi hanya '
                                      'memakai anon key publik, dan akses '
                                      'data dibatasi RLS.',
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
