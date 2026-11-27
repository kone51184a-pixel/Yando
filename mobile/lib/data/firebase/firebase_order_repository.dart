import 'package:cloud_firestore/cloud_firestore.dart' hide GeoPoint;
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

import '../geo_point.dart';
import '../models.dart';
import '../order_models.dart';
import '../order_repository.dart';
import '../ride_models.dart';
import 'firebase_instances.dart';

String vehicleClassOf(RideCategory category) => switch (category) {
  RideCategory.motoExpress => 'moto',
  RideCategory.comfort => 'confort',
  RideCategory.standard => 'standard',
};

RideCategory categoryOf(String? vehicleClass) => switch (vehicleClass) {
  'moto' => RideCategory.motoExpress,
  'confort' => RideCategory.comfort,
  _ => RideCategory.standard,
};

int _int(Object? v, [int fallback = 0]) => v is num ? v.round() : fallback;

Place _place(Object? raw) {
  final m = raw is Map ? raw : const {};
  return Place(
    lat: (m['lat'] as num?)?.toDouble() ?? 0,
    lng: (m['lng'] as num?)?.toDouble() ?? 0,
    label: (m['label'] as String?) ?? '',
    landmarkId: m['landmarkId'] as String?,
  );
}

DateTime? _date(Object? v) => v is Timestamp ? v.toDate() : null;

LiveRide? liveRideFrom(DocumentSnapshot<Map<String, dynamic>> snap) {
  final d = snap.data();
  if (d == null) return null;
  final state = RideState.parse(d['status'] as String?);
  if (state == null) return null;
  final drv = d['driver'];
  DriverInfo? driver;
  if (drv is Map) {
    final v = drv['vehicle'];
    driver = DriverInfo(
      name: (drv['name'] as String?) ?? '',
      rating: (drv['rating'] as num?)?.toDouble(),
      vehicleModel: v is Map ? v['model'] as String? : null,
      vehicleColor: v is Map ? v['color'] as String? : null,
      plate: v is Map ? v['plate'] as String? : null,
    );
  }
  return LiveRide(
    id: snap.id,
    state: state,
    pickup: _place(d['pickup']),
    dropoff: _place(d['dropoff']),
    category: categoryOf(d['vehicleClass'] as String?),
    price: _int(d['price']),
    feesDue: _int(d['feesDue']),
    createdAt: _date(d['createdAt']),
    assignedAt: _date(d['assignedAt']),
    driverId: d['driverId'] as String?,
    driver: driver,
    rated: d['rating'] != null,
  );
}

class FirebaseOrderRepository implements OrderRepository {
  FirebaseOrderRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _db = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;
  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  @override
  Future<CreatedRide> createRide({
    required Place pickup,
    required Place dropoff,
    required RideCategory category,
  }) async {
    try {
      final res = await functions.httpsCallable('createRide').call({
        'pickup': pickup.toMap(),
        'dropoff': dropoff.toMap(),
        'vehicleClass': vehicleClassOf(category),
        'paymentMethod': 'cash',
      });
      final d = Map<String, dynamic>.from(res.data as Map);
      return CreatedRide(
        rideId: d['rideId'] as String,
        price: _int(d['price']),
        feesDue: _int(d['feesDue']),
        totalToPay: _int(d['totalToPay']),
      );
    } on FirebaseFunctionsException catch (e) {
      switch (e.code) {
        case 'failed-precondition':
          // « Vous avez déjà une course en cours » : details.rideId.
          final details = e.details;
          final id = details is Map ? details['rideId'] as String? : null;
          if (id != null) {
            throw OrderException(OrderFailure.activeRide, rideId: id);
          }
          throw const OrderException(OrderFailure.other);
        case 'out-of-range':
          throw const OrderException(OrderFailure.outOfRange);
        case 'resource-exhausted':
          throw const OrderException(OrderFailure.tooManyOrders);
        default:
          rethrow;
      }
    }
  }

  @override
  Stream<LiveRide?> watchRide(String rideId) =>
      _db.doc('rides/$rideId').snapshots().map(liveRideFrom);

  @override
  Stream<LiveRide?> watchCurrentRide() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return Stream.value(null);
    return _db
        .collection('rides')
        .where('passengerId', isEqualTo: uid)
        .where(
          'status',
          whereIn: [
            'searching',
            'driver_assigned',
            'driver_arrived',
            'in_progress',
          ],
        )
        .limit(1)
        .snapshots()
        .map((q) => q.docs.isEmpty ? null : liveRideFrom(q.docs.first));
  }

  @override
  Stream<String?> watchPin(String rideId) => _db
      .doc('rides/$rideId/private/pin')
      .snapshots()
      .map((s) => s.data()?['pin'] as String?);

  @override
  Stream<GeoPoint?> watchDriverLocation(String driverId) => FirebaseDatabase
      .instance
      .ref('driverLocations/$driverId')
      .onValue
      .map((event) {
        final v = event.snapshot.value;
        if (v is! Map || v['online'] == false) return null;
        final lat = v['lat'];
        final lng = v['lng'];
        if (lat is! num || lng is! num) return null;
        return GeoPoint(lat.toDouble(), lng.toDouble());
      });

  @override
  Future<OrderConfig> getConfig() async {
    final d = (await _db.doc('config/app').get()).data() ?? const {};
    final offers = _int(d['maxOffers'], 5);
    final timeout = _int(d['offerTimeoutSeconds'], 15);
    return OrderConfig(
      searchSeconds: offers * timeout,
      freeCancelSeconds: _int(d['freeCancelSeconds'], 120),
      cancelFee: _int(d['cancelFee'], 500),
    );
  }

  @override
  Future<void> rateRide(String rideId, int stars) async {
    try {
      await functions.httpsCallable('rateRide').call({
        'rideId': rideId,
        'stars': stars,
      });
    } on FirebaseFunctionsException catch (e) {
      // « Course déjà notée » : le résultat voulu est atteint.
      if (e.code != 'already-exists') rethrow;
    }
  }

  @override
  Future<int> cancelRide(String rideId, {String? reason}) async {
    final res = await functions.httpsCallable('cancelRide').call({
      'rideId': rideId,
      'reason': ?reason,
    });
    final d = Map<String, dynamic>.from(res.data as Map);
    return _int(d['cancellationFee']);
  }
}
