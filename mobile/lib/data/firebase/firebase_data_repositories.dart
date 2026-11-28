import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models.dart';
import '../repositories.dart';
import 'firebase_instances.dart';

String _uid(FirebaseAuth auth) {
  final uid = auth.currentUser?.uid;
  if (uid == null) throw StateError('Utilisateur non connecté.');
  return uid;
}

RideCategory _categoryOf(String? vehicleClass) => switch (vehicleClass) {
  'moto' => RideCategory.motoExpress,
  'confort' => RideCategory.comfort,
  _ => RideCategory.standard,
};

/// Statuts affichés dans l'historique ; les courses actives n'y figurent pas.
RideStatus? _statusOf(String? status) => switch (status) {
  'completed' => RideStatus.completed,
  'cancelled' || 'no_driver' => RideStatus.cancelled,
  _ => null,
};

int _int(Object? v) => v is num ? v.round() : 0;

class FirebaseProfileRepository implements ProfileRepository {
  FirebaseProfileRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  @override
  Future<UserProfile> getProfile() async {
    final snap = await _db.doc('users/${_uid(_auth)}').get();
    final d = snap.data();
    if (d == null) throw StateError('Profil introuvable.');
    return UserProfile(
      name: (d['name'] as String?) ?? 'Passager',
      phone: ((d['phone'] as String?) ?? '').replaceFirst('+223', ''),
    );
  }

  @override
  Stream<UserProfile> watchProfile() => _db
      .doc('users/${_uid(_auth)}')
      .snapshots()
      // Le document est créé juste après la connexion : on attend qu'il existe.
      .where((s) => s.exists)
      .map((s) {
        final d = s.data()!;
        return UserProfile(
          name: (d['name'] as String?) ?? defaultPassengerName,
          phone: ((d['phone'] as String?) ?? '').replaceFirst('+223', ''),
        );
      });

  @override
  Future<void> updateName(String name) =>
      _db.doc('users/${_uid(_auth)}').update({'name': name});
}

class FirebaseRidesRepository implements RidesRepository {
  FirebaseRidesRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  Ride? _toRide(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    final status = _statusOf(d['status'] as String?);
    if (status == null) return null;
    return Ride(
      id: doc.id,
      pickup: (d['pickup']?['label'] as String?) ?? '',
      dropoff: (d['dropoff']?['label'] as String?) ?? '',
      category: _categoryOf(d['vehicleClass'] as String?),
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      // Prix fixé par le serveur ; jamais recalculé ici.
      amount: _int(d['price']),
      status: status,
    );
  }

  @override
  Future<List<Ride>> listRides() async {
    final q = await _db
        .collection('rides')
        .where('passengerId', isEqualTo: _uid(_auth))
        .orderBy('createdAt', descending: true)
        .limit(50)
        .get();
    return [for (final doc in q.docs) ?_toRide(doc)];
  }

  @override
  Future<MonthSummary> monthSummary() async {
    final now = DateTime.now().toUtc(); // Bamako = UTC
    final start = DateTime.utc(now.year, now.month);
    final q = await _db
        .collection('rides')
        .where('passengerId', isEqualTo: _uid(_auth))
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .orderBy('createdAt', descending: true)
        .limit(500)
        .get();
    var count = 0;
    var total = 0;
    for (final doc in q.docs) {
      if (doc.data()['status'] == 'completed') {
        count++;
        total += _int(doc.data()['price']);
      }
    }
    return MonthSummary(count: count, total: total);
  }
}

class FirebaseLandmarksRepository implements LandmarksRepository {
  FirebaseLandmarksRepository({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  @override
  Future<List<Landmark>> listLandmarks() async {
    final q = await _db.collection('landmarks').orderBy('name').get();
    return [
      for (final doc in q.docs)
        Landmark(
          id: doc.id,
          name: (doc.data()['name'] as String?) ?? '',
          lat: (doc.data()['lat'] as num).toDouble(),
          lng: (doc.data()['lng'] as num).toDouble(),
        ),
    ];
  }
}

class FirebasePricingRepository implements PricingRepository {
  @override
  Future<PriceEstimate> estimatePrice({
    required double pickupLat,
    required double pickupLng,
    required double dropoffLat,
    required double dropoffLng,
  }) async {
    final res =
        await callable(
          'estimatePrice',
          timeout: const Duration(seconds: 15),
        ).call({
          'pickup': {'lat': pickupLat, 'lng': pickupLng},
          'dropoff': {'lat': dropoffLat, 'lng': dropoffLng},
        });
    final data = Map<String, dynamic>.from(res.data as Map);
    final prices = <RideCategory, int>{};
    for (final e in (data['estimates'] as List? ?? const [])) {
      final m = Map<String, dynamic>.from(e as Map);
      prices[_categoryOf(m['vehicleClass'] as String?)] = _int(m['price']);
    }
    return PriceEstimate(
      distanceKm: (data['distanceKm'] as num?)?.toDouble() ?? 0,
      durationMin: _int(data['durationMin']),
      prices: prices,
      pendingFees: _int(data['pendingFees']),
      mobileMoneyEnabled: data['mobileMoneyEnabled'] == true,
    );
  }
}
