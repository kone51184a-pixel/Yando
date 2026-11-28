import 'dart:async';

import 'geo_point.dart';
import 'models.dart';
import 'order_models.dart';
import 'order_repository.dart';
import 'ride_models.dart';

/// Commande fictive. Avec [autoAdvance], la course avance toute seule
/// (recherche → chauffeur attribué → arrivé → en cours → terminée),
/// pour montrer le parcours complet sans serveur.
class FakeOrderRepository implements OrderRepository {
  FakeOrderRepository({
    this.autoAdvance = true,
    this.step = const Duration(seconds: 7),
  });

  final bool autoAdvance;
  final Duration step;

  final _controllers = <String, StreamController<LiveRide?>>{};
  final _currentController = StreamController<LiveRide?>.broadcast();
  final _rides = <String, LiveRide>{};
  final _timers = <Timer>[];

  static const _driver = DriverInfo(
    name: 'Moussa Traoré',
    rating: 4.8,
    vehicleModel: 'Toyota Corolla',
    vehicleColor: 'Grise',
    plate: 'AB-1234-MD',
  );

  @override
  Future<CreatedRide> createRide({
    required Place pickup,
    required Place dropoff,
    required RideCategory category,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    const id = 'fake-ride';
    _emit(
      LiveRide(
        id: id,
        state: RideState.searching,
        pickup: pickup,
        dropoff: dropoff,
        category: category,
        price: 2050,
        feesDue: 0,
        createdAt: DateTime.now(),
      ),
    );
    if (autoAdvance) _schedule(id);
    return const CreatedRide(
      rideId: id,
      price: 2050,
      feesDue: 0,
      totalToPay: 2050,
    );
  }

  void _schedule(String id) {
    void at(int n, RideState s) {
      _timers.add(
        Timer(step * n, () {
          final r = _rides[id];
          if (r == null || !r.state.isActive) return;
          _emit(_copy(r, s));
        }),
      );
    }

    at(1, RideState.driverAssigned);
    at(2, RideState.driverArrived);
    at(3, RideState.inProgress);
    at(4, RideState.completed);
  }

  LiveRide _copy(LiveRide r, RideState s) => LiveRide(
    id: r.id,
    state: s,
    pickup: r.pickup,
    dropoff: r.dropoff,
    category: r.category,
    price: r.price,
    feesDue: r.feesDue,
    createdAt: r.createdAt,
    assignedAt: s == RideState.driverAssigned ? DateTime.now() : r.assignedAt,
    driverId: 'fake-driver',
    driver: _driver,
    rated: r.rated,
  );

  void _emit(LiveRide r) {
    _rides[r.id] = r;
    _controllers[r.id]?.add(r);
    _currentController.add(r.state.isActive ? r : null);
  }

  @override
  Stream<LiveRide?> watchRide(String rideId) {
    final c = _controllers.putIfAbsent(
      rideId,
      () => StreamController<LiveRide?>.broadcast(),
    );
    return Stream<LiveRide?>.multi((sink) {
      sink.add(_rides[rideId]);
      final sub = c.stream.listen(sink.add);
      sink.onCancel = sub.cancel;
    });
  }

  @override
  Stream<LiveRide?> watchCurrentRide() {
    return Stream<LiveRide?>.multi((sink) {
      LiveRide? active;
      for (final r in _rides.values) {
        if (r.state.isActive) active = r;
      }
      sink.add(active);
      final sub = _currentController.stream.listen(sink.add);
      sink.onCancel = sub.cancel;
    });
  }

  @override
  Stream<String?> watchPin(String rideId) => Stream<String?>.value('4821');

  @override
  Stream<GeoPoint?> watchDriverLocation(String driverId) {
    // Le chauffeur avance doucement dans Bamako (démonstration).
    GeoPoint at(int i) =>
        GeoPoint(12.6392 + 0.0004 * (i % 25), -8.0029 + 0.0003 * (i % 25));
    return Stream<GeoPoint?>.multi((sink) {
      var i = 0;
      sink.add(at(i));
      final t = Timer.periodic(const Duration(seconds: 1), (_) {
        sink.add(at(++i));
      });
      sink.onCancel = t.cancel;
    });
  }

  @override
  Future<OrderConfig> getConfig() async => const OrderConfig(
    searchSeconds: 75,
    freeCancelSeconds: 120,
    cancelFee: 500,
  );

  @override
  Future<void> rateRide(String rideId, int stars) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final r = _rides[rideId];
    if (r != null) {
      _emit(
        LiveRide(
          id: r.id,
          state: r.state,
          pickup: r.pickup,
          dropoff: r.dropoff,
          category: r.category,
          price: r.price,
          feesDue: r.feesDue,
          createdAt: r.createdAt,
          assignedAt: r.assignedAt,
          driverId: r.driverId,
          driver: r.driver,
          rated: true,
        ),
      );
    }
  }

  @override
  Future<int> cancelRide(String rideId, {String? reason}) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    for (final t in _timers) {
      t.cancel();
    }
    final r = _rides[rideId];
    if (r != null) {
      _emit(
        LiveRide(
          id: r.id,
          state: RideState.cancelled,
          pickup: r.pickup,
          dropoff: r.dropoff,
          category: r.category,
          price: r.price,
          feesDue: r.feesDue,
          createdAt: r.createdAt,
          assignedAt: r.assignedAt,
        ),
      );
    }
    return 0;
  }
}
