/// Lieu d'une course (départ ou arrivée), tel que stocké dans `rides/{id}`.
class RidePlace {
  const RidePlace({required this.lat, required this.lng, required this.label});
  final double lat;
  final double lng;
  final String label;
}

/// Proposition de course faite à ce chauffeur (`rides/{id}.offer`).
class RideOffer {
  const RideOffer({
    required this.rideId,
    required this.pickup,
    required this.dropoff,
    required this.price,
    required this.expiresAt,
    this.distanceKm,
  });

  final String rideId;
  final RidePlace pickup;
  final RidePlace dropoff;

  /// Prix de la course (FCFA), fixé par le serveur.
  final int price;

  /// Fin du délai de réponse (15 s).
  final DateTime expiresAt;

  /// Distance entre le chauffeur et le départ.
  final double? distanceKm;
}

/// Pourquoi une réponse à une offre a échoué.
enum OfferFailure {
  /// Délai dépassé ou course plus disponible (`deadline-exceeded`, `failed-precondition`).
  expired,
  other,
}

class OfferException implements Exception {
  const OfferException(this.failure);
  final OfferFailure failure;
}

/// Statut d'une course vu par le chauffeur (`rides/{id}.status`).
enum DriverRideState {
  driverAssigned,
  driverArrived,
  inProgress,
  completed,
  cancelled;

  static DriverRideState? parse(String? s) => switch (s) {
    'driver_assigned' => driverAssigned,
    'driver_arrived' => driverArrived,
    'in_progress' => inProgress,
    'completed' => completed,
    'cancelled' => cancelled,
    _ => null,
  };
}

/// La course acceptée, suivie en temps réel.
class DriverRide {
  const DriverRide({
    required this.id,
    required this.state,
    required this.pickup,
    required this.dropoff,
    required this.price,
    required this.feesDue,
    this.passengerName,
  });

  final String id;
  final DriverRideState state;
  final RidePlace pickup;
  final RidePlace dropoff;
  final int price;
  final int feesDue;
  final String? passengerName;
}

/// Réponse de `completeRide`. **Montant à encaisser = [totalToCollect]**.
class CompleteResult {
  const CompleteResult({
    required this.price,
    required this.feesDue,
    required this.totalToCollect,
    required this.driverEarnings,
  });

  final int price;
  final int feesDue;
  final int totalToCollect;
  final int driverEarnings;
}

/// Échec de la saisie du PIN.
enum PinFailure {
  /// Code incorrect (`permission-denied`).
  wrong,

  /// 5 essais dépassés (`resource-exhausted`).
  tooMany,
}

class PinException implements Exception {
  const PinException(this.failure);
  final PinFailure failure;
}

/// Gains du jour (`drivers/{uid}/dailyStats/{AAAA-MM-JJ}`).
class DayStats {
  const DayStats({this.rides = 0, this.earnings = 0, this.tips = 0});

  final int rides;

  /// Gains de la journée (FCFA), hors pourboires.
  final int earnings;

  /// Pourboires, comptés à part.
  final int tips;
}

/// Un versement de commission enregistré par l'admin (`commissionPayments`).
class CommissionPayment {
  const CommissionPayment({
    required this.amount,
    required this.createdAt,
    this.balanceAfter,
  });

  final int amount;
  final DateTime createdAt;

  /// Ce qu'il restait à reverser après ce versement.
  final int? balanceAfter;
}
