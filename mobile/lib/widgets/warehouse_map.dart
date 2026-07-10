import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../core/config/maps_config.dart';

/// Interactive map for picking a warehouse location (create/edit flow).
class WarehouseMapPicker extends StatefulWidget {
  final double? initialLatitude;
  final double? initialLongitude;
  final ValueChanged<LatLng> onLocationChanged;

  const WarehouseMapPicker({
    super.key,
    this.initialLatitude,
    this.initialLongitude,
    required this.onLocationChanged,
  });

  @override
  State<WarehouseMapPicker> createState() => _WarehouseMapPickerState();
}

class _WarehouseMapPickerState extends State<WarehouseMapPicker> {
  GoogleMapController? _controller;
  late LatLng _markerPosition;
  final _searchController = TextEditingController();
  bool _isSearching = false;
  String? _searchError;

  @override
  void initState() {
    super.initState();
    _markerPosition = LatLng(
      widget.initialLatitude ?? MapsConfig.defaultLatitude,
      widget.initialLongitude ?? MapsConfig.defaultLongitude,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onLocationChanged(_markerPosition);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _searchAddress() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    setState(() {
      _isSearching = true;
      _searchError = null;
    });

    try {
      final locations = await locationFromAddress(query);
      if (locations.isEmpty) {
        setState(() {
          _searchError = 'Adresse introuvable';
          _isSearching = false;
        });
        return;
      }
      final loc = locations.first;
      final target = LatLng(loc.latitude, loc.longitude);
      setState(() {
        _markerPosition = target;
        _isSearching = false;
      });
      widget.onLocationChanged(target);
      await _controller?.animateCamera(CameraUpdate.newLatLngZoom(target, 14));
    } catch (_) {
      setState(() {
        _searchError = 'Recherche impossible. Vérifiez l\'adresse.';
        _isSearching = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!MapsConfig.isConfigured) {
      return _MapsUnavailable(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Carte non configurée',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'Définissez GOOGLE_MAPS_API_KEY pour activer Google Maps. '
              'Vous pouvez continuer sans coordonnées GPS.',
            ),
            const SizedBox(height: 12),
            Text(
              'Position actuelle : ${_markerPosition.latitude.toStringAsFixed(5)}, '
              '${_markerPosition.longitude.toStringAsFixed(5)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  labelText: 'Rechercher une adresse',
                  errorText: _searchError,
                  prefixIcon: const Icon(Icons.search),
                ),
                onSubmitted: (_) => _searchAddress(),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: _isSearching ? null : _searchAddress,
              icon: _isSearching
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.travel_explore),
              tooltip: 'Rechercher',
            ),
          ],
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: 280,
            child: GoogleMap(
              initialCameraPosition: CameraPosition(
                target: _markerPosition,
                zoom: 13,
              ),
              onMapCreated: (controller) => _controller = controller,
              markers: {
                Marker(
                  markerId: const MarkerId('warehouse'),
                  position: _markerPosition,
                  draggable: true,
                  onDragEnd: (pos) {
                    setState(() => _markerPosition = pos);
                    widget.onLocationChanged(pos);
                  },
                ),
              },
              onTap: (pos) {
                setState(() => _markerPosition = pos);
                widget.onLocationChanged(pos);
              },
              myLocationButtonEnabled: false,
              zoomControlsEnabled: true,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Appuyez sur la carte ou déplacez le marqueur pour définir l\'emplacement.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        Text(
          '${_markerPosition.latitude.toStringAsFixed(6)}, ${_markerPosition.longitude.toStringAsFixed(6)}',
          style: Theme.of(context).textTheme.labelSmall,
        ),
      ],
    );
  }
}

/// Read-only map for warehouse details.
class WarehouseMapView extends StatelessWidget {
  final double? latitude;
  final double? longitude;
  final String? title;

  const WarehouseMapView({
    super.key,
    required this.latitude,
    required this.longitude,
    this.title,
  });

  @override
  Widget build(BuildContext context) {
    if (latitude == null || longitude == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.map_outlined, color: Theme.of(context).colorScheme.outline),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Aucune coordonnée GPS enregistrée pour cet entrepôt.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (!MapsConfig.isConfigured) {
      return _MapsUnavailable(
        child: Text(
          'Coordonnées : ${latitude!.toStringAsFixed(6)}, ${longitude!.toStringAsFixed(6)}',
        ),
      );
    }

    final position = LatLng(latitude!, longitude!);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Text(title!, style: Theme.of(context).textTheme.titleMedium),
            ),
          SizedBox(
            height: 220,
            child: GoogleMap(
              initialCameraPosition: CameraPosition(target: position, zoom: 14),
              markers: {
                Marker(
                  markerId: const MarkerId('warehouse'),
                  position: position,
                ),
              },
              scrollGesturesEnabled: true,
              zoomGesturesEnabled: true,
              rotateGesturesEnabled: false,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _MapsUnavailable extends StatelessWidget {
  final Widget child;

  const _MapsUnavailable({required this.child});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: child,
      ),
    );
  }
}
