import 'models.dart';
import 'order_models.dart';
import 'ride_models.dart';

/// Commande et suivi d'une course (passager). Espèces seulement en version 1.
abstract interface class OrderRepository {
  /// Appelle la fonction serveur `createRide` avec `paymentMethod: "cash"`.
  /// Lève [OrderException] pour les erreurs connues.
  Future<CreatedRide> createRide({
    required Place pickup,
    required Place dropoff,
    required RideCategory category,
  });

  /// Écoute `rides/{rideId}` en temps réel (`null` si la course n'existe pas).
  Stream<LiveRide?> watchRide(String rideId);

  /// Réglages du serveur (durée de recherche, annulation gratuite, frais).
  Future<OrderConfig> getConfig();

  /// Appelle `cancelRide` ; renvoie les frais d'annulation facturés (FCFA).
  Future<int> cancelRide(String rideId, {String? reason});
}
