import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'osm_map_provider.dart';

/// Point géographique, indépendant du fournisseur de carte.
class GeoPoint {
  const GeoPoint(this.lat, this.lng);
  final double lat;
  final double lng;
}

/// Repère posé sur la carte (le widget [child] est centré sur [point]).
class MapPin {
  const MapPin({required this.point, required this.child, this.size = 30});
  final GeoPoint point;
  final Widget child;
  final double size;
}

/// Pilote la carte (recentrage…), sans exposer le fournisseur.
abstract interface class MapViewController {
  void moveTo(GeoPoint point, {double? zoom});
  void dispose();
}

/// Interface à implémenter pour changer de fournisseur de carte
/// (OpenStreetMap aujourd'hui, voir `osm_map_provider.dart`).
abstract interface class MapProvider {
  MapViewController createController();

  Widget build({
    required MapViewController controller,
    required GeoPoint center,
    required double zoom,
    List<MapPin> pins,
    List<GeoPoint> dashedRoute,
  });
}

/// Centre de Bamako.
const bamakoCenter = GeoPoint(12.6392, -8.0029);

final mapProviderProvider = Provider<MapProvider>((ref) => OsmMapProvider());
