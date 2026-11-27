/// Lieu envoyé au serveur (`Place` dans docs/API.md).
class Place {
  const Place({
    required this.lat,
    required this.lng,
    required this.label,
    this.landmarkId,
  });

  final double lat;
  final double lng;
  final String label;
  final String? landmarkId;

  Map<String, dynamic> toMap() => {
    'lat': lat,
    'lng': lng,
    'label': label,
    'landmarkId': ?landmarkId,
  };
}

/// Réponse de `createRide`. Les montants viennent du serveur.
class CreatedRide {
  const CreatedRide({
    required this.rideId,
    required this.price,
    required this.feesDue,
    required this.totalToPay,
  });

  final String rideId;
  final int price;

  /// Frais d'annulation d'une course précédente, ajoutés à celle-ci.
  final int feesDue;
  final int totalToPay;
}

enum OrderFailure {
  /// Une course est déjà en cours : [OrderException.rideId] est son identifiant.
  activeRide,

  /// Point en dehors de Bamako (`out-of-range`).
  outOfRange,

  /// Plus de 6 commandes en 10 minutes (`resource-exhausted`).
  tooManyOrders,
  other,
}

class OrderException implements Exception {
  const OrderException(this.failure, {this.rideId});
  final OrderFailure failure;
  final String? rideId;
}
