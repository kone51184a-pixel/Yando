import 'models.dart';
import 'order_models.dart';

/// Statuts d'une course (`rides/{id}.status`, voir docs/API.md).
enum RideState {
  searching,
  driverAssigned,
  driverArrived,
  inProgress,
  completed,
  cancelled,
  noDriver;

  static RideState? parse(String? s) => switch (s) {
    'searching' => searching,
    'driver_assigned' => driverAssigned,
    'driver_arrived' => driverArrived,
    'in_progress' => inProgress,
    'completed' => completed,
    'cancelled' => cancelled,
    'no_driver' => noDriver,
    _ => null,
  };

  bool get isActive =>
      this == searching ||
      this == driverAssigned ||
      this == driverArrived ||
      this == inProgress;
}

class DriverInfo {
  const DriverInfo({
    required this.name,
    this.rating,
    this.vehicleModel,
    this.vehicleColor,
    this.plate,
  });

  final String name;

  /// Note moyenne (null tant que le chauffeur n'a pas de note).
  final double? rating;
  final String? vehicleModel;
  final String? vehicleColor;
  final String? plate;
}

/// Course suivie en temps réel par le passager.
class LiveRide {
  const LiveRide({
    required this.id,
    required this.state,
    required this.pickup,
    required this.dropoff,
    required this.category,
    required this.price,
    required this.feesDue,
    this.createdAt,
    this.assignedAt,
    this.driverId,
    this.driver,
    this.rated = false,
  });

  final String id;
  final RideState state;
  final Place pickup;
  final Place dropoff;
  final RideCategory category;

  /// Prix de la course et frais d'annulation ajoutés : montants du serveur.
  final int price;
  final int feesDue;
  final DateTime? createdAt;
  final DateTime? assignedAt;
  final String? driverId;
  final DriverInfo? driver;

  /// La course a déjà été notée.
  final bool rated;
}

/// Réglages utiles au passager (document `config/app`).
class OrderConfig {
  const OrderConfig({
    required this.searchSeconds,
    required this.freeCancelSeconds,
    required this.cancelFee,
  });

  /// Durée maximale de la recherche : `maxOffers × offerTimeoutSeconds`.
  final int searchSeconds;

  /// Annulation gratuite pendant ce délai après l'attribution du chauffeur.
  final int freeCancelSeconds;

  /// Frais ensuite (FCFA).
  final int cancelFee;
}
