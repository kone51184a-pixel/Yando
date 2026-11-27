import 'dart:async';

import 'package:yando_passager/data/geo_point.dart';
import 'package:yando_passager/data/models.dart';
import 'package:yando_passager/data/order_models.dart';
import 'package:yando_passager/data/order_repository.dart';
import 'package:yando_passager/data/ride_models.dart';

/// Dépôt de commande piloté par le test : `emit` change l'état de la course.
class ScriptedOrder implements OrderRepository {
  ScriptedOrder({this.failCancel = false});

  final bool failCancel;
  final _controller = StreamController<LiveRide?>.broadcast();
  LiveRide? last;
  int cancelCalls = 0;
  String? lastRideId;

  /// Code PIN renvoyé par `watchPin`.
  String? pin = '4821';

  /// Frais renvoyés par `cancelRide`.
  int cancelFee = 0;
  GeoPoint? lastLocation;
  final _location = StreamController<GeoPoint?>.broadcast();

  void emitLocation(GeoPoint? p) {
    lastLocation = p;
    _location.add(p);
  }

  void emit(LiveRide? r) {
    last = r;
    _controller.add(r);
  }

  /// Course de test (départ : position actuelle, arrivée : Monument).
  static LiveRide ride(
    RideState state, {
    DateTime? createdAt,
    DateTime? assignedAt,
    DriverInfo? driver,
    int price = 2050,
    int feesDue = 0,
    bool rated = false,
  }) => LiveRide(
    id: 'r1',
    state: state,
    pickup: const Place(
      lat: 12.6392,
      lng: -8.0029,
      label: 'Ma position actuelle',
    ),
    dropoff: const Place(
      lat: 12.6386,
      lng: -7.9925,
      label: "Monument de l'Indépendance",
      landmarkId: 'monument-independance',
    ),
    category: RideCategory.standard,
    price: price,
    feesDue: feesDue,
    createdAt: createdAt ?? DateTime.now(),
    assignedAt: assignedAt,
    driverId: driver == null ? null : 'drv1',
    driver: driver,
    rated: rated,
  );

  @override
  Future<CreatedRide> createRide({
    required Place pickup,
    required Place dropoff,
    required RideCategory category,
  }) async {
    emit(ride(RideState.searching));
    return const CreatedRide(
      rideId: 'r1',
      price: 2050,
      feesDue: 0,
      totalToPay: 2050,
    );
  }

  @override
  Stream<LiveRide?> watchRide(String rideId) {
    lastRideId = rideId;
    return Stream<LiveRide?>.multi((sink) {
      sink.add(last);
      final sub = _controller.stream.listen(sink.add);
      sink.onCancel = sub.cancel;
    });
  }

  @override
  Stream<LiveRide?> watchCurrentRide() => Stream<LiveRide?>.multi((sink) {
    final r = last;
    sink.add(r != null && r.state.isActive ? r : null);
    final sub = _controller.stream.listen(
      (v) => sink.add(v != null && v.state.isActive ? v : null),
    );
    sink.onCancel = sub.cancel;
  });

  @override
  Stream<String?> watchPin(String rideId) => Stream<String?>.value(pin);

  @override
  Stream<GeoPoint?> watchDriverLocation(String driverId) =>
      Stream<GeoPoint?>.multi((sink) {
        sink.add(lastLocation);
        final sub = _location.stream.listen(sink.add);
        sink.onCancel = sub.cancel;
      });

  @override
  Future<OrderConfig> getConfig() async => const OrderConfig(
    searchSeconds: 75,
    freeCancelSeconds: 120,
    cancelFee: 500,
  );

  int? ratedStars;
  bool failRate = false;

  @override
  Future<void> rateRide(String rideId, int stars) async {
    if (failRate) throw Exception('réseau');
    ratedStars = stars;
  }

  @override
  Future<int> cancelRide(String rideId, {String? reason}) async {
    cancelCalls++;
    if (failCancel) throw Exception('réseau');
    final r = last;
    if (r != null) {
      emit(
        LiveRide(
          id: r.id,
          state: RideState.cancelled,
          pickup: r.pickup,
          dropoff: r.dropoff,
          category: r.category,
          price: r.price,
          feesDue: r.feesDue,
        ),
      );
    }
    return cancelFee;
  }
}
