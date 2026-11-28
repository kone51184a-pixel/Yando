import 'package:dart_geohash/dart_geohash.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

import '../geo_point.dart';
import 'firebase_instances.dart';
import '../models.dart';
import '../presence_repository.dart';

class FirebasePresenceRepository implements PresenceRepository {
  FirebasePresenceRepository({FirebaseAuth? auth, FirebaseDatabase? database})
    : _auth = auth ?? FirebaseAuth.instance,
      _rtdb = database ?? realtimeDb;

  final FirebaseAuth _auth;
  final FirebaseDatabase _rtdb;
  final _hasher = GeoHasher();

  DatabaseReference get _ref {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('Utilisateur non connecté.');
    return _rtdb.ref('driverLocations/$uid');
  }

  /// Format attendu (docs/API.md) : lat, lng, g (geohash 9), heading, online,
  /// vehicleClass, ts. La gamme utilisée par la recherche est celle du dossier
  /// validé, pas celle-ci.
  Map<String, Object?> _node(
    VehicleClass c,
    GeoPoint p, {
    required bool online,
  }) => {
    'lat': p.lat,
    'lng': p.lng,
    'g': _hasher.encode(p.lng, p.lat, precision: 9),
    'heading': 0,
    'online': online,
    'vehicleClass': c.apiValue,
    'ts': DateTime.now().millisecondsSinceEpoch,
  };

  @override
  Future<void> setOnline(VehicleClass vehicleClass, GeoPoint position) async {
    final ref = _ref;
    // Si le réseau coupe, le serveur passe le chauffeur hors ligne tout seul.
    await ref.onDisconnect().update({'online': false});
    await ref.set(_node(vehicleClass, position, online: true));
  }

  @override
  Future<void> sendPosition(VehicleClass vehicleClass, GeoPoint position) =>
      _ref.set(_node(vehicleClass, position, online: true));

  @override
  Future<void> setOffline() async {
    final ref = _ref;
    await ref.update({
      'online': false,
      'ts': DateTime.now().millisecondsSinceEpoch,
    });
    await ref.onDisconnect().cancel();
  }
}
