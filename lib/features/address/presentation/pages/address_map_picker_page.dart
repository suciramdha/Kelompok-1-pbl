import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../../app/theme/theme_context.dart';
import '../../../../core/constants/map_config.dart';
import '../../../../core/location/geocoding_service.dart';
import '../../../../core/location/location_service.dart';
import '../../domain/entities/saved_address.dart';
import '../providers/address_provider.dart';
import '../widgets/address_map_pin.dart';
import '../widgets/address_picker_sheet.dart';
import '../widgets/address_search_sheet.dart';

/// Matriks warna untuk meredam tile OSM agar mendekati nuansa peta referensi.
///
/// Filter hanya membungkus [TileLayer]; pin, tombol, dan sheet tetap berwarna
/// brand karena berada di luar filter.
const _mapDesaturationMatrix = <double>[
  0.33, 0.33, 0.33, 0, 8, //
  0.33, 0.33, 0.33, 0, 8, //
  0.33, 0.33, 0.33, 0, 8, //
  0, 0, 0, 1, 0, //
];

/// Peta layar penuh untuk memilih titik pengantaran.
class AddressMapPickerPage extends ConsumerStatefulWidget {
  const AddressMapPickerPage({super.key, this.args});

  final AddressPickerArgs? args;

  @override
  ConsumerState<AddressMapPickerPage> createState() =>
      _AddressMapPickerPageState();
}

class _AddressMapPickerPageState extends ConsumerState<AddressMapPickerPage> {
  final _mapController = MapController();

  late LatLng _center;
  late bool _loadingAddress;

  String? _address;
  String? _addressLabel;
  bool _addressError = false;
  bool _locating = false;
  Timer? _debounce;
  int _geocodeToken = 0;

  @override
  void initState() {
    super.initState();

    final args = widget.args;
    final primary = ref.read(primaryAddressProvider);
    _center = LatLng(
      args?.initialLatitude ?? primary?.latitude ?? MapConfig.defaultLatitude,
      args?.initialLongitude ??
          primary?.longitude ??
          MapConfig.defaultLongitude,
    );

    final initialAddress = args?.initialAddress?.trim() ?? '';
    if (initialAddress.isNotEmpty) {
      _address = initialAddress;
      _loadingAddress = false;
    } else {
      _loadingAddress = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_reverseGeocode());
      });
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    // ScaffoldMessenger berada di atas tema lokal halaman (mis. scope owner),
    // jadi style ditulis dari tema aktif pemanggil. Jalur pelanggan membaca
    // token global yang sama seperti sebelumnya.
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onInverseSurface,
            ),
          ),
          behavior: theme.snackBarTheme.behavior ?? SnackBarBehavior.floating,
          backgroundColor:
              theme.snackBarTheme.backgroundColor ?? scheme.inverseSurface,
          elevation: theme.snackBarTheme.elevation ?? 6,
          margin: theme.snackBarTheme.insetPadding ?? const EdgeInsets.all(16),
          shape:
              theme.snackBarTheme.shape ??
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
  }

  void _handlePositionChanged(MapCamera camera, bool hasGesture) {
    _center = camera.center;
    if (!hasGesture) return;

    _debounce?.cancel();
    _debounce = Timer(MapConfig.reverseGeocodeDebounce, () {
      if (!mounted) return;
      unawaited(_reverseGeocode());
    });
  }

  Future<void> _reverseGeocode() async {
    if (!mounted) return;

    final token = ++_geocodeToken;
    final target = _center;
    setState(() {
      _loadingAddress = true;
      _addressError = false;
    });

    final result = await ref
        .read(geocodingServiceProvider)
        .reverseGeocode(target.latitude, target.longitude);

    if (!mounted || token != _geocodeToken) return;

    setState(() {
      _loadingAddress = false;
      if (result == null) {
        _addressError = true;
        _address = null;
        _addressLabel = null;
        return;
      }

      final label = result.label.trim();
      final address = result.address.trim();
      _addressError = false;
      _addressLabel = label.isEmpty ? null : label;
      _address = address.isNotEmpty ? address : label;
    });
  }

  Future<void> _showLocationServiceDialog() async {
    final service = ref.read(locationServiceProvider);
    // Dialog route berada di atas tema lokal halaman; bawa tema pemanggil
    // agar jalur owner tidak kembali ke dialog global krem/peach.
    final callerTheme = Theme.of(context);
    final open = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Theme(
        data: callerTheme,
        child: AlertDialog(
          title: const Text('Aktifkan layanan lokasi'),
          content: const Text(
            'Layanan lokasi di perangkat sedang mati. Aktifkan untuk '
            'menggunakan lokasi saat ini.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Buka Pengaturan Lokasi'),
            ),
          ],
        ),
      ),
    );

    if (open == true) await service.openLocationSettings();
  }

  Future<void> _showLocationPermissionDialog() async {
    final service = ref.read(locationServiceProvider);
    final callerTheme = Theme.of(context);
    final open = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Theme(
        data: callerTheme,
        child: AlertDialog(
          title: const Text('Izin lokasi diperlukan'),
          content: const Text(
            'Lokuak membutuhkan akses lokasi hanya saat kamu menekan tombol '
            'lokasi saat ini.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Buka Pengaturan'),
            ),
          ],
        ),
      ),
    );

    if (open == true) await service.openAppSettings();
  }

  Future<void> _useCurrentLocation() async {
    if (_locating) return;
    setState(() => _locating = true);

    final service = ref.read(locationServiceProvider);

    try {
      final serviceEnabled = await service.isLocationServiceEnabled();
      if (!mounted) return;
      if (!serviceEnabled) {
        await _showLocationServiceDialog();
        return;
      }

      var permission = await service.checkPermission();
      if (!mounted) return;

      if (permission == LocationPermission.denied) {
        permission = await service.requestPermission();
        if (!mounted) return;
      }

      if (permission == LocationPermission.deniedForever) {
        await _showLocationPermissionDialog();
        return;
      }

      if (permission == LocationPermission.denied) {
        _showMessage(
          'Izin lokasi ditolak. Kamu masih bisa menggeser peta manual.',
        );
        return;
      }

      Position? position;
      try {
        position = await service.getCurrentPosition(
          timeLimit: const Duration(seconds: 10),
        );
      } on TimeoutException {
        position = await service.getLastKnownPosition();
      }

      if (!mounted) return;
      if (position == null) {
        _showMessage('Lokasi tidak ditemukan. Coba lagi.');
        return;
      }

      final target = LatLng(position.latitude, position.longitude);
      _mapController.move(target, MapConfig.focusedZoom);
      setState(() => _center = target);
      await _reverseGeocode();
    } on PermissionDeniedException {
      if (!mounted) return;
      await _showLocationPermissionDialog();
    } on LocationServiceDisabledException {
      if (!mounted) return;
      await _showLocationServiceDialog();
    } catch (_) {
      if (!mounted) return;
      _showMessage('Gagal mengambil lokasi. Coba lagi.');
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _openSearch() async {
    final callerTheme = Theme.of(context);
    final result = await showModalBottomSheet<GeocodedAddress>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      // Sheet route juga di atas tema lokal; bawa tema pemanggil.
      builder: (sheetContext) =>
          Theme(data: callerTheme, child: const AddressSearchSheet()),
    );

    if (!mounted || result == null) return;

    final target = LatLng(result.latitude, result.longitude);
    _mapController.move(target, MapConfig.focusedZoom);

    final label = result.label.trim();
    final address = result.address.trim();
    setState(() {
      _geocodeToken++;
      _center = target;
      _addressLabel = label.isEmpty ? null : label;
      _address = address.isNotEmpty ? address : label;
      _addressError = false;
      _loadingAddress = false;
    });
  }

  void _confirm() {
    context.pop(
      AddressPicked(
        latitude: _center.latitude,
        longitude: _center.longitude,
        address: _address,
      ),
    );
  }

  void _back() => context.pop();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final spacing = context.spacing;

    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: Semantics(
              container: true,
              label: 'Peta pemilihan lokasi',
              child: Stack(
                children: [
                  Positioned.fill(
                    child: FlutterMap(
                      mapController: _mapController,
                      options: MapOptions(
                        initialCenter: _center,
                        initialZoom: MapConfig.defaultZoom,
                        minZoom: 3,
                        maxZoom: MapConfig.maxNativeZoom.toDouble(),
                        backgroundColor: scheme.surfaceContainer,
                        interactionOptions: const InteractionOptions(
                          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                        ),
                        onPositionChanged: _handlePositionChanged,
                      ),
                      children: [
                        ColorFiltered(
                          colorFilter: const ColorFilter.matrix(
                            _mapDesaturationMatrix,
                          ),
                          child: TileLayer(
                            urlTemplate: MapConfig.tileUrlTemplate,
                            userAgentPackageName:
                                MapConfig.userAgentPackageName,
                            maxNativeZoom: MapConfig.maxNativeZoom,
                            maxZoom: MapConfig.maxNativeZoom.toDouble(),
                            tileDisplay: const TileDisplay.fadeIn(),
                          ),
                        ),
                        SimpleAttributionLayer.singleLink(
                          text: MapConfig.attributionText,
                          alignment: Alignment.bottomLeft,
                          backgroundColor: scheme.surfaceContainer.withValues(
                            alpha: 0.9,
                          ),
                          foregroundColor: scheme.onSurfaceVariant,
                          textStyle: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  const Center(child: AddressMapPin()),
                  Positioned(
                    left: spacing.lg,
                    top: MediaQuery.paddingOf(context).top + spacing.sm,
                    child: _MapCircleButton(
                      icon: Icons.arrow_back_rounded,
                      tooltip: 'Kembali',
                      onPressed: _back,
                    ),
                  ),
                  Positioned(
                    right: spacing.lg,
                    bottom: spacing.lg,
                    child: _MapCircleButton(
                      icon: Icons.my_location_rounded,
                      tooltip: 'Gunakan lokasi saat ini',
                      isLoading: _locating,
                      onPressed: _locating ? null : _useCurrentLocation,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AddressPickerSheet(
            addressLabel: _addressLabel,
            address: _address,
            isLoading: _loadingAddress,
            hasError: _addressError,
            onSearch: _openSearch,
            onConfirm: _confirm,
          ),
        ],
      ),
    );
  }
}

class _MapCircleButton extends StatelessWidget {
  const _MapCircleButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.isLoading = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        enabled: onPressed != null,
        label: tooltip,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLowest,
            shape: BoxShape.circle,
            border: Border.all(color: scheme.outlineVariant),
            boxShadow: context.elevation.card,
          ),
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed,
              child: SizedBox(
                width: 48,
                height: 48,
                child: Center(
                  child: isLoading
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: scheme.primary,
                          ),
                        )
                      : Icon(
                          icon,
                          size: 22,
                          color: onPressed == null
                              ? scheme.onSurfaceVariant
                              : scheme.onSurface,
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
