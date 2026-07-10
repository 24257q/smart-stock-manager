import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/config/maps_config.dart';
import '../core/network/api_exception.dart';
import '../models/route_model.dart';
import '../services/transport_task_service.dart';

/// Interactive road route map for transporters using Google Routes API paths.
class TransportRouteMap extends StatefulWidget {
  final int? transportTaskId;
  final double? sourceLat;
  final double? sourceLng;
  final double? destLat;
  final double? destLng;
  final String sourceName;
  final String destName;
  final bool showRoute;

  const TransportRouteMap({
    super.key,
    this.transportTaskId,
    required this.sourceLat,
    required this.sourceLng,
    required this.destLat,
    required this.destLng,
    required this.sourceName,
    required this.destName,
    this.showRoute = true,
  });

  @override
  State<TransportRouteMap> createState() => _TransportRouteMapState();
}

class _TransportRouteMapState extends State<TransportRouteMap> {
  final TransportTaskService _routeService = TransportTaskService();
  final _arrivalFormat = DateFormat('HH:mm');
  GoogleMapController? _mapController;

  bool _loadingRoute = false;
  String? _routeError;
  RouteModel? _route;

  bool get _hasCoords =>
      widget.sourceLat != null &&
      widget.sourceLng != null &&
      widget.destLat != null &&
      widget.destLng != null;

  @override
  void initState() {
    super.initState();
    _loadRoute();
  }

  @override
  void didUpdateWidget(covariant TransportRouteMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.transportTaskId != widget.transportTaskId ||
        oldWidget.showRoute != widget.showRoute ||
        oldWidget.sourceLat != widget.sourceLat ||
        oldWidget.sourceLng != widget.sourceLng ||
        oldWidget.destLat != widget.destLat ||
        oldWidget.destLng != widget.destLng) {
      _loadRoute();
    }
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _loadRoute({bool refresh = false}) async {
    if (!_hasCoords || !widget.showRoute) {
      setState(() {
        _route = null;
        _routeError = null;
        _loadingRoute = false;
      });
      return;
    }

    setState(() {
      _loadingRoute = true;
      _routeError = null;
      if (refresh) {
        _route = null;
      }
    });

    try {
      final route = widget.transportTaskId != null
          ? await _routeService.getRoute(widget.transportTaskId!, refresh: refresh)
          : await _routeService.getRouteForCoordinates(
              originLat: widget.sourceLat!,
              originLng: widget.sourceLng!,
              destinationLat: widget.destLat!,
              destinationLng: widget.destLng!,
              refresh: refresh,
            );

      if (!mounted) return;
      setState(() {
        _route = route;
        _loadingRoute = false;
      });
      _fitCameraToRoute(route);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _routeError = e.message;
        _loadingRoute = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _routeError =
            'Impossible de calculer l\'itinéraire routier. Vérifiez votre connexion et réessayez.';
        _loadingRoute = false;
      });
    }
  }

  Future<void> _fitCameraToRoute(RouteModel route) async {
    final controller = _mapController;
    if (controller == null || route.path.isEmpty) return;

    double minLat = route.path.first.latitude;
    double maxLat = route.path.first.latitude;
    double minLng = route.path.first.longitude;
    double maxLng = route.path.first.longitude;

    for (final point in route.path) {
      minLat = math.min(minLat, point.latitude);
      maxLat = math.max(maxLat, point.latitude);
      minLng = math.min(minLng, point.longitude);
      maxLng = math.max(maxLng, point.longitude);
    }

    final bounds = LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );

    await controller.animateCamera(CameraUpdate.newLatLngBounds(bounds, 48));
  }

  Future<void> _openDirections() async {
    if (!_hasCoords) return;
    final url = Uri.parse(
      'https://www.google.com/maps/dir/?api=1'
      '&origin=${widget.sourceLat},${widget.sourceLng}'
      '&destination=${widget.destLat},${widget.destLng}'
      '&travelmode=driving',
    );
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  Widget _buildRouteInfoPanel(BuildContext context) {
    final theme = Theme.of(context);

    if (_loadingRoute) {
      return Text(
        'Calcul de l\'itinéraire optimal...',
        style: theme.textTheme.bodySmall,
      );
    }

    if (_routeError != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _routeError!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _loadingRoute ? null : () => _loadRoute(refresh: true),
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Réessayer'),
          ),
        ],
      );
    }

    final route = _route;
    if (route == null) {
      return const SizedBox.shrink();
    }

    final arrivalText = route.estimatedArrival != null
        ? _arrivalFormat.format(route.estimatedArrival!.toLocal())
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.route, size: 18, color: theme.colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Itinéraire recommandé',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
            if (route.fromCache)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  'Mis en cache',
                  style: theme.textTheme.labelSmall,
                ),
              ),
            IconButton(
              tooltip: 'Recalculer l\'itinéraire',
              onPressed: _loadingRoute ? null : () => _loadRoute(refresh: true),
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(route.displaySummary, style: theme.textTheme.bodyLarge),
        const SizedBox(height: 4),
        Text(
          'Distance : ${route.distanceKm.toStringAsFixed(1)} km',
          style: theme.textTheme.bodySmall,
        ),
        Text(
          'Durée estimée : ${route.durationMinutes} min',
          style: theme.textTheme.bodySmall,
        ),
        if (arrivalText != null)
          Text(
            'Arrivée estimée : $arrivalText',
            style: theme.textTheme.bodySmall,
          ),
        if (route.alternativesConsidered > 1)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '${route.alternativesConsidered} itinéraires comparés — le plus rapide a été sélectionné',
              style: theme.textTheme.labelSmall,
            ),
          ),
        const SizedBox(height: 4),
        Text(
          '${widget.sourceName} → ${widget.destName}',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasCoords || !MapsConfig.isConfigured) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Itinéraire', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Text('${widget.sourceName} → ${widget.destName}'),
              if (!_hasCoords)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'Coordonnées GPS manquantes pour afficher la carte.',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    if (!widget.showRoute) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Itinéraire', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Text('${widget.sourceName} → ${widget.destName}'),
              const SizedBox(height: 8),
              Text(
                'L\'itinéraire routier sera affiché une fois le transport pris en charge.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      );
    }

    final source = LatLng(widget.sourceLat!, widget.sourceLng!);
    final dest = LatLng(widget.destLat!, widget.destLng!);
    final routePoints = _route?.path
            .map((point) => LatLng(point.latitude, point.longitude))
            .toList() ??
        const <LatLng>[];

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
            child: _buildRouteInfoPanel(context),
          ),
          SizedBox(
            height: 280,
            child: Stack(
              children: [
                GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: LatLng(
                      (source.latitude + dest.latitude) / 2,
                      (source.longitude + dest.longitude) / 2,
                    ),
                    zoom: 10,
                  ),
                  onMapCreated: (controller) {
                    _mapController = controller;
                    final route = _route;
                    if (route != null) {
                      _fitCameraToRoute(route);
                    }
                  },
                  markers: {
                    Marker(
                      markerId: const MarkerId('source'),
                      position: source,
                      infoWindow: InfoWindow(
                        title: widget.sourceName,
                        snippet: 'Départ',
                      ),
                      icon: BitmapDescriptor.defaultMarkerWithHue(
                        BitmapDescriptor.hueGreen,
                      ),
                    ),
                    Marker(
                      markerId: const MarkerId('dest'),
                      position: dest,
                      infoWindow: InfoWindow(
                        title: widget.destName,
                        snippet: 'Destination',
                      ),
                      icon: BitmapDescriptor.defaultMarkerWithHue(
                        BitmapDescriptor.hueRed,
                      ),
                    ),
                  },
                  polylines: routePoints.length >= 2
                      ? {
                          Polyline(
                            polylineId: const PolylineId('recommended_route'),
                            points: routePoints,
                            color: Theme.of(context).colorScheme.primary,
                            width: 6,
                            startCap: Cap.roundCap,
                            endCap: Cap.roundCap,
                            jointType: JointType.round,
                          ),
                        }
                      : const {},
                  zoomControlsEnabled: true,
                  myLocationButtonEnabled: false,
                ),
                if (_loadingRoute)
                  const ColoredBox(
                    color: Color(0x66FFFFFF),
                    child: Center(child: CircularProgressIndicator()),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: OutlinedButton.icon(
              onPressed: _hasCoords ? _openDirections : null,
              icon: const Icon(Icons.directions),
              label: const Text('Ouvrir dans Google Maps'),
            ),
          ),
        ],
      ),
    );
  }
}
