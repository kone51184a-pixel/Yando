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
