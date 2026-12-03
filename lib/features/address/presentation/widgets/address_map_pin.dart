import 'package:flutter/material.dart';

import '../../../../app/theme/theme_context.dart';

/// Pin tetap di tengah peta: penanda titik lokasi yang sedang dipilih.
///
/// Hanya visual; tidak menangkap gesture supaya peta tetap bisa digeser.
class AddressMapPin extends StatelessWidget {
  const AddressMapPin({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return IgnorePointer(
      child: Semantics(
        label: 'Titik lokasi yang dipilih',
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: scheme.primary,
            shape: BoxShape.circle,
            border: Border.all(color: scheme.onPrimary, width: 4),
            boxShadow: context.elevation.floating,
          ),
          child: Icon(
            Icons.location_on_rounded,
            size: 24,
            color: scheme.onPrimary,
          ),
        ),
      ),
    );
  }
}
