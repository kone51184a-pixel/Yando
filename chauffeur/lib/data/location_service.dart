import 'dart:async';

import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;
import 'package:geolocator/geolocator.dart';

import '../core/strings.dart';
import '../core/theme/theme.dart';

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

  /// Sur Android, le suivi tourne dans un **service de premier plan** avec la
  /// notification « En ligne » : la position continue d'être envoyée quand le
  /// chauffeur change d'application ou éteint l'écran. Le service ne démarre
  /// que lorsqu'on s'abonne (passage en ligne, app visible : pas besoin de la
  /// permission « position en arrière-plan ») et s'arrête à la désinscription.
  @override
  Stream<GeoPoint> watch() => Geolocator.getPositionStream(
    locationSettings: defaultTargetPlatform == TargetPlatform.android
        ? AndroidSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 50,
            foregroundNotificationConfig: const ForegroundNotificationConfig(
              notificationTitle: S.fgTitle,
              notificationText: S.fgText,
              notificationChannelName: S.fgChannel,
              notificationIcon: AndroidResource(
                name: 'ic_stat_yando',
                defType: 'drawable',
              ),
              enableWakeLock: true,
              setOngoing: true,
              color: AppColors.orange,
            ),
          )
        : const LocationSettings(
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
