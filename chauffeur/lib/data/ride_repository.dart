import 'dart:async';

import 'ride_models.dart';

/// Courses du chauffeur : offres, acceptation, refus.
abstract interface class RideRepository {
  /// La proposition en cours pour ce chauffeur (`rides` où `offer.driverId`
  /// est lui et `status == "searching"`), `null` s'il n'y en a pas.
  Stream<RideOffer?> watchOffer();

  /// Appelle `acceptRide` (avant la fin des 15 s). Lève [OfferException].
  Future<void> acceptRide(String rideId);

  /// Appelle `declineRide` : la course part au chauffeur suivant.
  Future<void> declineRide(String rideId);
}

/// Dépôt fictif piloté à la main (tests et démonstration).
class FakeRideRepository implements RideRepository {
  final _controller = StreamController<RideOffer?>.broadcast();
  RideOffer? _offer;

  /// Si vrai, `acceptRide` échoue comme un délai dépassé.
  bool acceptExpires = false;
  bool failOther = false;
  final accepted = <String>[];
  final declined = <String>[];

  void emitOffer(RideOffer? o) {
    _offer = o;
    _controller.add(o);
  }

  @override
  Stream<RideOffer?> watchOffer() => Stream<RideOffer?>.multi((sink) {
    sink.add(_offer);
    final sub = _controller.stream.listen(sink.add);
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
}
