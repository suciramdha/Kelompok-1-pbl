import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/theme_context.dart';
import '../../../../core/location/geocoding_service.dart';
import '../../../../core/ui/app_button.dart';
import '../../../../core/ui/app_text_field.dart';

/// Sheet pencarian alamat lewat forward geocoding native.
///
/// Pencarian hanya berjalan saat pengguna menekan `Cari`, bukan autocomplete
/// per ketikan.
class AddressSearchSheet extends ConsumerStatefulWidget {
  const AddressSearchSheet({super.key});

  @override
  ConsumerState<AddressSearchSheet> createState() => _AddressSearchSheetState();
}

class _AddressSearchSheetState extends ConsumerState<AddressSearchSheet> {
  final _queryController = TextEditingController();

  bool _loading = false;
  bool _hasSearched = false;
  String? _validation;
  List<GeocodedAddress> _results = const [];

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final query = _queryController.text.trim();
    if (query.length < 3) {
      setState(() {
        _validation = 'Ketik minimal 3 karakter.';
        _hasSearched = false;
        _results = const [];
      });
      return;
    }

    setState(() {
      _loading = true;
      _validation = null;
      _hasSearched = false;
    });

    final results = await ref.read(geocodingServiceProvider).search(query);
    if (!mounted) return;

    setState(() {
      _loading = false;
      _hasSearched = true;
      _results = results;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final screenHeight = MediaQuery.sizeOf(context).height;

    return Padding(
      padding: EdgeInsets.only(bottom: keyboardInset),
      child: Container(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(context.radius.xl),
          ),
        ),
        child: SafeArea(
          top: false,
          minimum: EdgeInsets.only(bottom: spacing.md),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: screenHeight * 0.85),
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                spacing.margin,
                spacing.lg,
                spacing.margin,
                spacing.xs,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'Cari alamat',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.headlineMedium,
                    ),
                  ),
                  SizedBox(height: spacing.lg),
                  if (kIsWeb) ...[
                    Text(
                      'Pencarian alamat belum tersedia di web development. '
                      'Tutup sheet ini lalu geser peta manual.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    SizedBox(height: spacing.md),
                  ],
                  AppTextField(
                    controller: _queryController,
                    label: 'Alamat',
                    hintText: 'Ketik nama jalan, tempat, atau kota',
                    leadingIcon: Icons.search_rounded,
                    keyboardType: TextInputType.text,
                    textInputAction: TextInputAction.search,
                    textCapitalization: TextCapitalization.words,
                    onChanged: (_) {
                      if (_validation != null) {
                        setState(() => _validation = null);
                      }
                    },
                  ),
                  if (_validation != null) ...[
                    SizedBox(height: spacing.xs),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        _validation!,
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.error,
                        ),
                      ),
                    ),
                  ],
                  SizedBox(height: spacing.md),
                  AppButton(
                    label: 'Cari',
                    expand: true,
                    isLoading: _loading,
                    onPressed: kIsWeb ? null : _search,
                  ),
                  if (_hasSearched && !_loading) ...[
                    SizedBox(height: spacing.lg),
                    if (_results.isEmpty)
                      Text(
                        'Alamat tidak ditemukan. Coba kata kunci lain.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      )
                    else
                      _SearchResults(
                        results: _results,
                        onSelected: (result) =>
                            Navigator.of(context).pop(result),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchResults extends StatelessWidget {
  const _SearchResults({required this.results, required this.onSelected});

  final List<GeocodedAddress> results;
  final ValueChanged<GeocodedAddress> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var index = 0; index < results.length; index++) ...[
          if (index > 0) Divider(color: scheme.outlineVariant, height: 1),
          _SearchResultRow(
            result: results[index],
            onTap: () => onSelected(results[index]),
          ),
        ],
      ],
    );
  }
}

class _SearchResultRow extends StatelessWidget {
  const _SearchResultRow({required this.result, required this.onTap});

  final GeocodedAddress result;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;

    return Semantics(
      button: true,
      label: '${result.label}, ${result.address}',
      child: InkWell(
        onTap: onTap,
        borderRadius: context.radius.baseRadius,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: spacing.sm,
            vertical: spacing.md,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: Icon(
                  Icons.place_outlined,
                  size: 20,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              SizedBox(width: spacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      result.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium,
                    ),
                    SizedBox(height: spacing.xs),
                    Text(
                      result.address,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
