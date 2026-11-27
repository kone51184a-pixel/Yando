import 'package:flutter/material.dart';
import 'package:yando_chauffeur/core/map/map_provider.dart';

/// Carte factice pour les tests (pas de réseau, pas de tuiles).
class FakeMapProvider implements MapProvider {
  final moves = <GeoPoint>[];
  List<MapPin> lastPins = const [];

  @override
  MapViewController createController() => _FakeController(moves);

  @override
  Widget build({
    required MapViewController controller,
    required GeoPoint center,
    required double zoom,
    List<MapPin> pins = const [],
    List<GeoPoint> dashedRoute = const [],
  }) {
    lastPins = pins;
    return const SizedBox.expand(key: Key('fake-map'));
  }
}

class _FakeController implements MapViewController {
  _FakeController(this.moves);
  final List<GeoPoint> moves;

  @override
  void moveTo(GeoPoint point, {double? zoom}) => moves.add(point);

  @override
  void dispose() {}
}
