import 'dart:async';

import 'ride_models.dart';

/// Courses du chauffeur : offres, acceptation, déroulement de la course.
abstract interface class RideRepository {
  /// La proposition en cours pour ce chauffeur (`rides` où `offer.driverId`
  /// est lui et `status == "searching"`), `null` s'il n'y en a pas.
  Stream<RideOffer?> watchOffer();

  /// Appelle `acceptRide` (avant la fin des 15 s). Lève [OfferException].
  Future<void> acceptRide(String rideId);

  /// Appelle `declineRide` : la course part au chauffeur suivant.
  Future<void> declineRide(String rideId);

  /// La course acceptée en temps réel (`null` si elle n'existe pas).
  Stream<DriverRide?> watchRide(String rideId);

  /// Appelle `driverArrived` : arrivé au point de départ.
  Future<void> arrived(String rideId);

  /// Appelle `startRide` avec le PIN du passager. Lève [PinException].
  Future<void> startRide(String rideId, String pin);

  /// Appelle `completeRide` ; le montant à encaisser est `totalToCollect`.
  Future<CompleteResult> completeRide(String rideId);

  /// Appelle `cancelRide` (avant le démarrage de la course).
  Future<void> cancelRide(String rideId);
}

/// Dépôt fictif piloté à la main (tests et démonstration).
class FakeRideRepository implements RideRepository {
  final _offers = StreamController<RideOffer?>.broadcast();
  final _rides = StreamController<DriverRide?>.broadcast();
  RideOffer? _offer;
  DriverRide? _ride;

  /// Si vrai, `acceptRide` échoue comme un délai dépassé.
  bool acceptExpires = false;
  bool failOther = false;

  /// PIN attendu par `startRide` ; sinon [PinException].
  String expectedPin = '4821';
  PinFailure? pinFailure;
  CompleteResult result = const CompleteResult(
    price: 1375,
    feesDue: 0,
    totalToCollect: 1375,
    driverEarnings: 1169,
  );

  final accepted = <String>[];
  final declined = <String>[];
  final calls = <String>[];

  void emitOffer(RideOffer? o) {
    _offer = o;
    _offers.add(o);
  }

  void emitRide(DriverRide? r) {
    _ride = r;
    _rides.add(r);
  }

  @override
  Stream<RideOffer?> watchOffer() => Stream<RideOffer?>.multi((sink) {
    sink.add(_offer);
    final sub = _offers.stream.listen(sink.add);
    sink.onCancel = sub.cancel;
  });

  @override
  Future<void> acceptRide(String rideId) async {
    if (acceptExpires) throw const OfferException(OfferFailure.expired);
    if (failOther) throw Exception('réseau');
    accepted.add(rideId);
    emitOffer(null);
  }

  @override
  Future<void> declineRide(String rideId) async {
    if (failOther) throw Exception('réseau');
    declined.add(rideId);
    emitOffer(null);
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
    if (failOther) throw Exception('réseau');
    calls.add('arrived');
  }

  @override
  Future<void> startRide(String rideId, String pin) async {
    if (pinFailure != null) throw PinException(pinFailure!);
    if (pin != expectedPin) throw const PinException(PinFailure.wrong);
    calls.add('start:$pin');
  }

  @override
  Future<CompleteResult> completeRide(String rideId) async {
    if (failOther) throw Exception('réseau');
    calls.add('complete');
    return result;
  }

  @override
  Future<void> cancelRide(String rideId) async {
    if (failOther) throw Exception('réseau');
    calls.add('cancel');
  }
}
