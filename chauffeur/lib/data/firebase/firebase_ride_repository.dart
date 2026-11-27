import 'package:cloud_firestore/cloud_firestore.dart' hide GeoPoint;
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../ride_models.dart';
import '../ride_repository.dart';
import 'firebase_instances.dart';

int _int(Object? v) => v is num ? v.round() : 0;

RidePlace _place(Object? raw) {
  final m = raw is Map ? raw : const {};
  return RidePlace(
    lat: (m['lat'] as num?)?.toDouble() ?? 0,
    lng: (m['lng'] as num?)?.toDouble() ?? 0,
    label: (m['label'] as String?) ?? '',
  );
}

class FirebaseRideRepository implements RideRepository {
  FirebaseRideRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  String get _uid {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('Utilisateur non connecté.');
    return uid;
  }

  @override
  Stream<RideOffer?> watchOffer() => _db
      .collection('rides')
      .where('offer.driverId', isEqualTo: _uid)
      .where('status', isEqualTo: 'searching')
      .limit(1)
      .snapshots()
      .map((q) {
        if (q.docs.isEmpty) return null;
        final doc = q.docs.first;
        final d = doc.data();
        final offer = d['offer'];
        if (offer is! Map || offer['declined'] == true) return null;
        final expires = offer['expiresAt'];
        if (expires is! Timestamp) return null;
        return RideOffer(
          rideId: doc.id,
          pickup: _place(d['pickup']),
          dropoff: _place(d['dropoff']),
          price: _int(d['price']),
          expiresAt: expires.toDate(),
          distanceKm: (offer['distanceKm'] as num?)?.toDouble(),
        );
      });

  @override
  Future<void> acceptRide(String rideId) async {
    try {
      await functions.httpsCallable('acceptRide').call({'rideId': rideId});
    } on FirebaseFunctionsException catch (e) {
      // Plus de 15 s écoulées, ou la course est partie à un autre chauffeur.
      if (e.code == 'deadline-exceeded' || e.code == 'failed-precondition') {
        throw const OfferException(OfferFailure.expired);
      }
      rethrow;
    }
  }

  @override
  Future<void> declineRide(String rideId) async {
    await functions.httpsCallable('declineRide').call({'rideId': rideId});
  }
}
