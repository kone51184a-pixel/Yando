import 'package:cloud_functions/cloud_functions.dart';

import '../models.dart';
import '../order_models.dart';
import '../order_repository.dart';
import 'firebase_instances.dart';

String vehicleClassOf(RideCategory category) => switch (category) {
  RideCategory.motoExpress => 'moto',
  RideCategory.comfort => 'confort',
  RideCategory.standard => 'standard',
};

int _int(Object? v) => v is num ? v.round() : 0;

class FirebaseOrderRepository implements OrderRepository {
  @override
  Future<CreatedRide> createRide({
    required Place pickup,
    required Place dropoff,
    required RideCategory category,
  }) async {
    try {
      final res = await functions.httpsCallable('createRide').call({
        'pickup': pickup.toMap(),
        'dropoff': dropoff.toMap(),
        'vehicleClass': vehicleClassOf(category),
        'paymentMethod': 'cash',
      });
      final d = Map<String, dynamic>.from(res.data as Map);
      return CreatedRide(
        rideId: d['rideId'] as String,
        price: _int(d['price']),
        feesDue: _int(d['feesDue']),
        totalToPay: _int(d['totalToPay']),
      );
    } on FirebaseFunctionsException catch (e) {
      switch (e.code) {
        case 'failed-precondition':
          // « Vous avez déjà une course en cours » : details.rideId.
          final details = e.details;
          final id = details is Map ? details['rideId'] as String? : null;
          if (id != null) {
            throw OrderException(OrderFailure.activeRide, rideId: id);
          }
          throw const OrderException(OrderFailure.other);
        case 'out-of-range':
          throw const OrderException(OrderFailure.outOfRange);
        case 'resource-exhausted':
          throw const OrderException(OrderFailure.tooManyOrders);
        default:
          rethrow;
      }
    }
  }
}
