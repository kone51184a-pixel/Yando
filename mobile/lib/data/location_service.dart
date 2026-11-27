import 'package:geolocator/geolocator.dart';

import 'geo_point.dart';

/// Résultat de la demande d'accès à la position.
enum LocationAccess {
  granted,

  /// Autorisation refusée (on peut la redemander).
  denied,

  /// Refusée « pour toujours » : seul le réglage du téléphone la rétablit.
  deniedForever,

  /// GPS éteint sur le téléphone.
  disabled,
}

/// Position du téléphone (GPS).
abstract interface class LocationService {
  Future<LocationAccess> ensureAccess();

  /// Position actuelle. Lève une exception si elle est introuvable (délai dépassé).
  Future<GeoPoint> current();

  /// Ouvre les réglages de l'app (pour rétablir une autorisation refusée).
  Future<void> openSettings();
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
    return switch (p) {
      LocationPermission.deniedForever => LocationAccess.deniedForever,
      LocationPermission.denied => LocationAccess.denied,
      _ => LocationAccess.granted,
    };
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
  Future<void> openSettings() async {
    await Geolocator.openAppSettings();
  }
}

/// Position fictive (centre de Bamako) : données de démonstration et tests.
class FakeLocationService implements LocationService {
  FakeLocationService({this.access = LocationAccess.granted});

  LocationAccess access;
  GeoPoint position = const GeoPoint(12.6392, -8.0029);
  bool fail = false;
  int settingsOpened = 0;

  @override
  Future<LocationAccess> ensureAccess() async => access;

  @override
  Future<GeoPoint> current() async {
    if (fail) throw Exception('GPS introuvable');
    return position;
  }

  @override
  Future<void> openSettings() async => settingsOpened++;
}

/// Pourquoi la position du passager est inconnue.
enum PositionProblem { denied, deniedForever, gpsDisabled, unavailable }

/// Position du passager, ou la raison pour laquelle on ne l'a pas.
class PositionResult {
  const PositionResult.ok(GeoPoint this.point) : problem = null;
  const PositionResult.problem(PositionProblem this.problem) : point = null;

  final GeoPoint? point;
  final PositionProblem? problem;
}
