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

  @override
  Stream<DriverRide?> watchRide(String rideId) =>
      _db.doc('rides/$rideId').snapshots().map((s) {
        final d = s.data();
        final state = DriverRideState.parse(d?['status'] as String?);
        if (d == null || state == null) return null;
        return DriverRide(
          id: s.id,
          state: state,
          pickup: _place(d['pickup']),
          dropoff: _place(d['dropoff']),
          price: _int(d['price']),
          feesDue: _int(d['feesDue']),
          passengerName: d['passengerName'] as String?,
        );
      });

  @override
  Future<void> arrived(String rideId) async {
    await functions.httpsCallable('driverArrived').call({'rideId': rideId});
  }

  @override
  Future<void> startRide(String rideId, String pin) async {
    try {
      await functions.httpsCallable('startRide').call({
        'rideId': rideId,
        'pin': pin,
      });
    } on FirebaseFunctionsException catch (e) {
      // permission-denied = code incorrect ; resource-exhausted = 5 essais max.
      if (e.code == 'permission-denied') {
        throw const PinException(PinFailure.wrong);
      }
      if (e.code == 'resource-exhausted') {
        throw const PinException(PinFailure.tooMany);
      }
      rethrow;
    }
  }

  @override
  Future<CompleteResult> completeRide(String rideId) async {
    final res = await functions.httpsCallable('completeRide').call({
      'rideId': rideId,
    });
    final d = Map<String, dynamic>.from(res.data as Map);
    return CompleteResult(
      price: _int(d['price']),
      feesDue: _int(d['feesDue']),
      // Montant à encaisser : prix + frais d'annulation en attente (du serveur).
      totalToCollect: _int(d['totalToCollect']),
      driverEarnings: _int(d['driverEarnings']),
    );
  }

  @override
  Future<void> cancelRide(String rideId) async {
    await functions.httpsCallable('cancelRide').call({'rideId': rideId});
  }
}
