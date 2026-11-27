import 'geo_point.dart';
import 'models.dart';

/// Présence du chauffeur : `driverLocations/{uid}` (Realtime Database).
abstract interface class PresenceRepository {
  /// Se met en ligne : écrit la position et programme `online: false`
  /// automatique si le réseau coupe (`onDisconnect`).
  Future<void> setOnline(VehicleClass vehicleClass, GeoPoint position);

  /// Envoie une nouvelle position (pas plus d'une fois toutes les 10 s,
  /// 5 s pendant une course).
  Future<void> sendPosition(VehicleClass vehicleClass, GeoPoint position);

  /// Passe hors ligne : `online: false` (le nœud n'est pas supprimé).
  Future<void> setOffline();
}

/// Présence fictive : garde les envois pour les tests.
class FakePresenceRepository implements PresenceRepository {
  final sent = <({bool online, GeoPoint position})>[];
  int onlineCalls = 0;
  int offlineCalls = 0;

  @override
  Future<void> setOnline(VehicleClass vehicleClass, GeoPoint position) async {
    onlineCalls++;
    sent.add((online: true, position: position));
  }

  @override
  Future<void> sendPosition(
    VehicleClass vehicleClass,
    GeoPoint position,
  ) async {
    sent.add((online: true, position: position));
  }

  @override
  Future<void> setOffline() async {
    offlineCalls++;
  }
}
