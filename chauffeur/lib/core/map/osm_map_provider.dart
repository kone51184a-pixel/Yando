import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../theme/theme.dart';
import 'map_provider.dart';

/// Carte OpenStreetMap via flutter_map.
///
/// Respect de la politique d'utilisation des tuiles OSM :
/// - en-tête User-Agent identifiant l'app (`userAgentPackageName`) ;
/// - mention « © OpenStreetMap contributors » affichée ;
/// - aucun préchargement ni téléchargement en masse : seules les tuiles visibles
///   sont demandées, la carte est limitée à la zone de Bamako et à un zoom
///   raisonnable, et le cache HTTP intégré de flutter_map évite les re-demandes.
class OsmMapProvider implements MapProvider {
  static const _userAgentPackage = 'com.yando.yando_chauffeur';
  static const _tiles = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  // Zone de Bamako (carte bloquée à cette zone).
  static final _bounds = LatLngBounds(
    const LatLng(12.50, -8.15),
    const LatLng(12.78, -7.85),
  );

  @override
  MapViewController createController() => _OsmController();

  @override
  Widget build({
    required MapViewController controller,
    required GeoPoint center,
    required double zoom,
    List<MapPin> pins = const [],
    List<GeoPoint> dashedRoute = const [],
  }) {
    final c = controller as _OsmController;
    return FlutterMap(
      mapController: c.inner,
      options: MapOptions(
        initialCenter: LatLng(center.lat, center.lng),
        initialZoom: zoom,
        minZoom: 11,
        maxZoom: 18,
        cameraConstraint: CameraConstraint.contain(bounds: _bounds),
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: _tiles,
          userAgentPackageName: _userAgentPackage,
          maxNativeZoom: 19,
        ),
        if (dashedRoute.length > 1)
          PolylineLayer(
            polylines: [
              Polyline(
                points: [for (final p in dashedRoute) LatLng(p.lat, p.lng)],
                color: AppColors.orange,
                strokeWidth: 4,
                pattern: StrokePattern.dashed(segments: const [6, 6]),
              ),
            ],
          ),
        MarkerLayer(
          markers: [
            for (final p in pins)
              Marker(
                point: LatLng(p.point.lat, p.point.lng),
                width: p.size,
                height: p.size,
                child: p.child,
              ),
          ],
        ),
        const SimpleAttributionWidget(
          source: Text('© OpenStreetMap contributors'),
          backgroundColor: AppColors.mapLabelBg,
        ),
      ],
    );
  }
}

class _OsmController implements MapViewController {
  final inner = MapController();

  @override
  void moveTo(GeoPoint point, {double? zoom}) =>
      inner.move(LatLng(point.lat, point.lng), zoom ?? inner.camera.zoom);

  @override
  void dispose() => inner.dispose();
}
