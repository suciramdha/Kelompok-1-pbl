import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

/// Membatasi aplikasi web development pada lebar layar handphone.
///
/// Frame hanya aktif di web secara default. Android/iOS menerima [child]
/// apa adanya, sedangkan dialog dan sheet tetap berada di dalam Navigator
/// yang dibungkus frame ini.
class AppPhoneFrame extends StatelessWidget {
  const AppPhoneFrame({super.key, required this.child, this.enabled = kIsWeb});

  static const maxWidth = 480.0;

  final Widget child;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;

    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = math.min(constraints.maxWidth, maxWidth);
        final media = MediaQuery.of(context);
        return ColoredBox(
          color: scheme.surfaceContainerLow,
          child: Center(
            child: SizedBox(
              width: width,
              height: constraints.maxHeight,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: scheme.surface,
                  border: Border.symmetric(
                    vertical: BorderSide(color: scheme.outlineVariant),
                  ),
                ),
                child: MediaQuery(
                  data: media.copyWith(size: Size(width, media.size.height)),
                  child: child,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
