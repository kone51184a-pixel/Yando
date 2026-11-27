import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data_mode.dart';
import 'fake_order_repository.dart';
import 'geo_point.dart';
import 'location_service.dart';
import 'fake_repositories.dart';
import 'firebase/firebase_auth_repository.dart';
import 'firebase/firebase_data_repositories.dart';
import 'firebase/firebase_order_repository.dart';
import 'models.dart';
import 'order_repository.dart';
import 'repositories.dart';
import 'ride_models.dart';

// Fausses données ou Firebase : voir data_mode.dart (--dart-define=USE_FAKE_DATA).
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => useFakeData ? FakeAuthRepository() : FirebaseAuthRepository(),
);
final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => useFakeData ? FakeProfileRepository() : FirebaseProfileRepository(),
);
final ridesRepositoryProvider = Provider<RidesRepository>(
  (ref) => useFakeData ? FakeRidesRepository() : FirebaseRidesRepository(),
);
final landmarksRepositoryProvider = Provider<LandmarksRepository>(
  (ref) =>
      useFakeData ? FakeLandmarksRepository() : FirebaseLandmarksRepository(),
);
final pricingRepositoryProvider = Provider<PricingRepository>(
  (ref) => useFakeData ? FakePricingRepository() : FirebasePricingRepository(),
);

final profileProvider = StreamProvider.autoDispose<UserProfile>(
  (ref) => ref.watch(profileRepositoryProvider).watchProfile(),
);
final ridesProvider = FutureProvider.autoDispose<List<Ride>>(
  (ref) => ref.watch(ridesRepositoryProvider).listRides(),
);
final monthSummaryProvider = FutureProvider.autoDispose<MonthSummary>(
  (ref) => ref.watch(ridesRepositoryProvider).monthSummary(),
);
final landmarksProvider = FutureProvider.autoDispose<List<Landmark>>(
  (ref) => ref.watch(landmarksRepositoryProvider).listLandmarks(),
);

final orderRepositoryProvider = Provider<OrderRepository>(
  (ref) => useFakeData ? FakeOrderRepository() : FirebaseOrderRepository(),
);

/// La course suivie en temps réel (`rides/{id}`).
final rideProvider = StreamProvider.autoDispose.family<LiveRide?, String>(
  (ref, id) => ref.watch(orderRepositoryProvider).watchRide(id),
);

/// La course active du passager, pour la reprendre à l'ouverture de l'app.
final activeRideProvider = StreamProvider.autoDispose<LiveRide?>(
  (ref) => ref.watch(orderRepositoryProvider).watchCurrentRide(),
);

/// Code PIN de la course (`rides/{id}/private/pin`).
final pinProvider = StreamProvider.autoDispose.family<String?, String>(
  (ref, rideId) => ref.watch(orderRepositoryProvider).watchPin(rideId),
);

/// Position du chauffeur (`driverLocations/{id}`).
final driverLocationProvider = StreamProvider.autoDispose
    .family<GeoPoint?, String>(
      (ref, driverId) =>
          ref.watch(orderRepositoryProvider).watchDriverLocation(driverId),
    );

/// Réglages du serveur : durée de recherche, annulation gratuite, frais.
final orderConfigProvider = FutureProvider<OrderConfig>(
  (ref) => ref.watch(orderRepositoryProvider).getConfig(),
);

final locationServiceProvider = Provider<LocationService>(
  (ref) => useFakeData ? FakeLocationService() : GeolocatorLocationService(),
);

/// Position du passager : c'est le point de départ de la course.
/// Demande l'autorisation si besoin ; en cas de refus, le problème est connu
/// (les écrans affichent un message clair).
final positionProvider = FutureProvider<PositionResult>((ref) async {
  final service = ref.watch(locationServiceProvider);
  switch (await service.ensureAccess()) {
    case LocationAccess.denied:
      return const PositionResult.problem(PositionProblem.denied);
    case LocationAccess.deniedForever:
      return const PositionResult.problem(PositionProblem.deniedForever);
    case LocationAccess.disabled:
      return const PositionResult.problem(PositionProblem.gpsDisabled);
    case LocationAccess.granted:
      break;
  }
  try {
    return PositionResult.ok(await service.current());
  } catch (_) {
    return const PositionResult.problem(PositionProblem.unavailable);
  }
});

/// Estimation de prix (fonction serveur `estimatePrice`) pour une destination.
final estimateProvider = FutureProvider.autoDispose
    .family<PriceEstimate, ({double lat, double lng})>((ref, dropoff) async {
      final pickup = (await ref.watch(positionProvider.future)).point;
      if (pickup == null) throw StateError('Position inconnue.');
      return ref
          .watch(pricingRepositoryProvider)
          .estimatePrice(
            pickupLat: pickup.lat,
            pickupLng: pickup.lng,
            dropoffLat: dropoff.lat,
            dropoffLng: dropoff.lng,
          );
    });

class _Flag extends Notifier<bool> {
  @override
  bool build() => false;
  void set() => state = true;
}

/// Vrai une fois la reprise d'une course en cours vérifiée à l'ouverture.
final rideResumeDoneProvider = NotifierProvider<_Flag, bool>(_Flag.new);

class _Counter extends Notifier<int> {
  @override
  int build() => 0;
  void bump() => state++;
}

/// Demande de recentrage de la carte sur la position du passager.
final recenterRequestProvider = NotifierProvider<_Counter, int>(_Counter.new);
