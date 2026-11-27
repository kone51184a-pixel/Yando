import 'models.dart';
import 'order_models.dart';
import 'order_repository.dart';

/// Commande fictive : renvoie toujours une course acceptée.
class FakeOrderRepository implements OrderRepository {
  @override
  Future<CreatedRide> createRide({
    required Place pickup,
    required Place dropoff,
    required RideCategory category,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    return const CreatedRide(
      rideId: 'fake-ride',
      price: 2050,
      feesDue: 0,
      totalToPay: 2050,
    );
  }
}
