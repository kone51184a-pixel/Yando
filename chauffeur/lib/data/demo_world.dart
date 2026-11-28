import 'dart:async';

import 'earnings_repository.dart';
import 'fake_driver_repository.dart';
import 'geo_point.dart';
import 'models.dart';
import 'presence_repository.dart';
import 'ride_models.dart';
import 'ride_repository.dart';

/// Démonstration (aucun Firebase) : un petit « monde » fictif qui relie le
/// dossier chauffeur, la mise en ligne, les offres, la course et les gains,
/// pour qu'on puisse dérouler tout le parcours sans serveur.
///
/// Parcours : mise en ligne → une offre arrive après 6 s (15 s pour répondre)
/// → « Accepter » → « Je suis arrivé » → PIN du passager **4821** →
/// « Terminer » → montant à encaisser → les gains et la commission avancent.
class DemoWorld {
  DemoWorld() {
    driver = FakeDriverRepository(
      approveAfter: const Duration(seconds: 6),
      commissionDueOnApproval: _startCommission,
    );
    rides = DemoRideRepository(this);
    presence = DemoPresenceRepository(this);
    earnings = DemoEarningsRepository();
  }

  static const _startCommission = 450;

  late final FakeDriverRepository driver;
  late final DemoRideRepository rides;
  late final DemoPresenceRepository presence;
  late final DemoEarningsRepository earnings;

  int commissionDue = _startCommission;
  bool online = false;

  /// Remet le dossier à jour (course en cours, commission) pour l'écran d'accueil.
  void updateAccount({
    String? rideId,
    bool clearRide = false,
    int? addCommission,
  }) {
    final a = driver.account;
    if (a == null) return;
    if (addCommission != null) commissionDue += addCommission;
    driver.emit(
      DriverAccount(
        status: a.status,
        name: a.name,
        vehicleClass: a.vehicleClass,
        reason: a.reason,
        commissionDue: commissionDue,
        currentRideId: clearRide ? null : (rideId ?? a.currentRideId),
      ),
    );
  }
}

/// Offres et déroulement de la course, avec des horloges (démonstration).
class DemoRideRepository implements RideRepository {
  DemoRideRepository(this._world);

  final DemoWorld _world;
  final _offers = StreamController<RideOffer?>.broadcast();
  final _rides = StreamController<DriverRide?>.broadcast();
  RideOffer? _offer;
  DriverRide? _ride;
  Timer? _timer;
  int _n = 0;

  static const _pickup = RidePlace(
    lat: 12.6497,
    lng: -8.0003,
    label: 'Grand Marché',
  );
  static const _dropoff = RidePlace(
    lat: 12.623,
    lng: -8.023,
    label: 'ACI 2000',
  );
  static const _price = 1750;

  /// À appeler quand le chauffeur passe en ligne : une offre arrive bientôt.
  void startOffers({Duration after = const Duration(seconds: 6)}) {
    _timer?.cancel();
    _timer = Timer(after, () {
      if (!_world.online || _ride != null) return;
      final id = 'demo-${++_n}';
      _setOffer(
        RideOffer(
          rideId: id,
          pickup: _pickup,
          dropoff: _dropoff,
          price: _price,
          distanceKm: 0.8,
          expiresAt: DateTime.now().add(const Duration(seconds: 15)),
        ),
      );
      // Délai dépassé : l'offre disparaît, la suivante arrive un peu plus tard.
      _timer = Timer(const Duration(seconds: 15), () {
        _setOffer(null);
        startOffers(after: const Duration(seconds: 8));
      });
    });
  }

  /// À appeler quand le chauffeur passe hors ligne.
  void stopOffers() {
    _timer?.cancel();
    _setOffer(null);
  }

  void _setOffer(RideOffer? o) {
    _offer = o;
    _offers.add(o);
  }

  void _setRide(DriverRide? r) {
    _ride = r;
    _rides.add(r);
  }

  DriverRide _copy(DriverRideState s) => DriverRide(
    id: _ride!.id,
    state: s,
    pickup: _ride!.pickup,
    dropoff: _ride!.dropoff,
    price: _ride!.price,
    feesDue: _ride!.feesDue,
    passengerName: _ride!.passengerName,
  );

  @override
  Stream<RideOffer?> watchOffer() => Stream<RideOffer?>.multi((sink) {
    sink.add(_offer);
    final sub = _offers.stream.listen(sink.add);
    sink.onCancel = sub.cancel;
  });

  @override
  Future<void> acceptRide(String rideId) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final o = _offer;
    if (o == null ||
        o.rideId != rideId ||
        DateTime.now().isAfter(o.expiresAt)) {
      throw const OfferException(OfferFailure.expired);
    }
    _timer?.cancel();
    _setOffer(null);
    _setRide(
      DriverRide(
        id: rideId,
        state: DriverRideState.driverAssigned,
        pickup: o.pickup,
        dropoff: o.dropoff,
        price: o.price,
        feesDue: 0,
        passengerName: 'Awa Diallo',
      ),
    );
    _world.updateAccount(rideId: rideId);
  }

  @override
  Future<void> declineRide(String rideId) async {
    _timer?.cancel();
    _setOffer(null);
    startOffers(after: const Duration(seconds: 8));
  }

  @override
  Stream<DriverRide?> watchRide(String rideId) =>
      Stream<DriverRide?>.multi((sink) {
        sink.add(_ride);
        final sub = _rides.stream.listen(sink.add);
        sink.onCancel = sub.cancel;
      });

  @override
  Future<void> arrived(String rideId) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (_ride != null) _setRide(_copy(DriverRideState.driverArrived));
  }

  @override
  Future<void> startRide(String rideId, String pin) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (pin != '4821') throw const PinException(PinFailure.wrong);
    if (_ride != null) _setRide(_copy(DriverRideState.inProgress));
  }

  @override
  Future<CompleteResult> completeRide(String rideId) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    const commission = 263;
    // On libère le dossier un instant plus tard : l'écran « montant à encaisser »
    // doit d'abord s'afficher, sans repasser par l'accueil.
    Timer(const Duration(milliseconds: 800), () {
      _setRide(null);
      _world.earnings.addRide(_price - commission);
      _world.updateAccount(clearRide: true, addCommission: commission);
      if (_world.online) startOffers(after: const Duration(seconds: 12));
    });
    return const CompleteResult(
      price: _price,
      feesDue: 0,
      totalToCollect: _price,
      driverEarnings: _price - commission,
    );
  }

  @override
  Future<void> cancelRide(String rideId) async {
    _setRide(null);
    _world.updateAccount(clearRide: true);
    if (_world.online) startOffers(after: const Duration(seconds: 10));
  }
}

/// Mise en ligne fictive : démarre / arrête les offres de démonstration.
class DemoPresenceRepository extends FakePresenceRepository {
  DemoPresenceRepository(this._world);

  final DemoWorld _world;

  @override
  Future<void> setOnline(VehicleClass vehicleClass, GeoPoint position) async {
    await super.setOnline(vehicleClass, position);
    _world.online = true;
    _world.rides.startOffers();
  }

  @override
  Future<void> setOffline() async {
    await super.setOffline();
    _world.online = false;
    _world.rides.stopOffers();
  }
}

/// Gains du jour fictifs : avancent à chaque course terminée.
class DemoEarningsRepository implements EarningsRepository {
  final _controller = StreamController<DayStats>.broadcast();
  DayStats _today = const DayStats(rides: 3, earnings: 4200);

  void addRide(int earnings) {
    _today = DayStats(
      rides: _today.rides + 1,
      earnings: _today.earnings + earnings,
    );
    _controller.add(_today);
  }

  @override
  Stream<DayStats> watchToday() => Stream<DayStats>.multi((sink) {
    sink.add(_today);
    final sub = _controller.stream.listen(sink.add);
    sink.onCancel = sub.cancel;
  });

  @override
  Stream<List<CommissionPayment>> watchPayments() =>
      Stream.value(const <CommissionPayment>[]);
}
