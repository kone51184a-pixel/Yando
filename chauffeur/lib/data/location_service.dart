import 'dart:async';

import 'package:geolocator/geolocator.dart';

import 'geo_point.dart';

/// Résultat de la demande d'accès à la position.
enum LocationAccess {
  granted,

  /// Autorisation refusée par le chauffeur.
  denied,

  /// GPS éteint sur le téléphone.
  disabled,
}

/// Position du téléphone (GPS).
abstract interface class LocationService {
  Future<LocationAccess> ensureAccess();

  /// Position actuelle.
  Future<GeoPoint> current();

  /// Positions successives (un point tous les 50 m environ).
  Stream<GeoPoint> watch();
}

class GeolocatorLocationService implements LocationService {
  @override
  Future<LocationAccess> ensureAccess() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return LocationAccess.disabled;
    }
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) {
      p = await Geolocator.requestPermission();
    }
    return (p == LocationPermission.denied ||
            p == LocationPermission.deniedForever)
        ? LocationAccess.denied
        : LocationAccess.granted;
  }

  @override
  Future<GeoPoint> current() async {
    final p = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
    return GeoPoint(p.latitude, p.longitude);
  }

  @override
  Stream<GeoPoint> watch() => Geolocator.getPositionStream(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 50,
    ),
  ).map((p) => GeoPoint(p.latitude, p.longitude));
}

/// Position fictive (Grand Marché), pour les tests et la démonstration.
class FakeLocationService implements LocationService {
  FakeLocationService({this.access = LocationAccess.granted});

  LocationAccess access;
  GeoPoint position = const GeoPoint(12.6497, -8.0003);
  final _controller = StreamController<GeoPoint>.broadcast();

  void move(GeoPoint p) {
    position = p;
    _controller.add(p);
  }

  @override
  Future<LocationAccess> ensureAccess() async => access;

  @override
  Future<GeoPoint> current() async => position;

  @override
  Stream<GeoPoint> watch() => _controller.stream;
}
