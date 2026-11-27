import 'geo_point.dart';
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

  /// La course active du passager (`null` s'il n'en a pas), pour la reprendre
  /// après la fermeture de l'app.
  Stream<LiveRide?> watchCurrentRide();

  /// Code PIN à donner au chauffeur : `rides/{rideId}/private/pin`.
  Stream<String?> watchPin(String rideId);

  /// Position du chauffeur : `driverLocations/{driverId}` (Realtime Database).
  /// `null` si elle est inconnue ou si le chauffeur est hors ligne.
  Stream<GeoPoint?> watchDriverLocation(String driverId);

  /// Réglages du serveur (durée de recherche, annulation gratuite, frais).
  Future<OrderConfig> getConfig();

  /// Appelle `rateRide` : note de 1 à 5 (sans pourboire en version 1).
  Future<void> rateRide(String rideId, int stars);

  /// Appelle `cancelRide` ; renvoie les frais d'annulation facturés (FCFA).
  Future<int> cancelRide(String rideId, {String? reason});
}
