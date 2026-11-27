import 'models.dart';
import 'order_models.dart';

/// Commande d'une course (passager). Espèces seulement en version 1.
abstract interface class OrderRepository {
  /// Appelle la fonction serveur `createRide` avec `paymentMethod: "cash"`.
  /// Lève [OrderException] pour les erreurs connues.
  Future<CreatedRide> createRide({
    required Place pickup,
    required Place dropoff,
    required RideCategory category,
  });
}
