import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data_mode.dart';
import 'demo_world.dart';
import 'driver_repository.dart';
import 'fake_auth_repository.dart';
import 'fake_driver_repository.dart';
import 'firebase/firebase_auth_repository.dart';
import 'earnings_repository.dart';
import 'firebase/firebase_driver_repository.dart';
import 'firebase/firebase_earnings_repository.dart';
import 'firebase/firebase_presence_repository.dart';
import 'firebase/firebase_push_service.dart';
import 'push_service.dart';
import 'firebase/firebase_ride_repository.dart';
import 'location_service.dart';
import 'presence_repository.dart';
import 'models.dart';
import 'repositories.dart';
import 'ride_models.dart';
import 'ride_repository.dart';

// Fausses données ou Firebase : voir data_mode.dart (--dart-define=USE_FAKE_DATA).
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => useFakeData ? FakeAuthRepository() : FirebaseAuthRepository(),
);

/// Démonstration (aucun Firebase) : un seul « monde » fictif relie dossier, mise en
/// ligne, offres, course et gains (voir demo_world.dart).
final demoWorldProvider = Provider<DemoWorld>((ref) => DemoWorld());

final driverRepositoryProvider = Provider<DriverRepository>(
  // En démonstration, le dossier est validé tout seul après quelques secondes.
  (ref) => useFakeData
      ? ref.watch(demoWorldProvider).driver
      : FirebaseDriverRepository(),
);

/// Notifications push : un plus, jamais indispensable (les offres sont lues
/// dans Firestore).
final pushServiceProvider = Provider<PushService>(
  (ref) => useFakeData ? FakePushService() : FirebasePushService(),
);

final photoPickerProvider = Provider<PhotoPicker>(
  (ref) => useFakeData
      ? FakePhotoPicker()
      : (kDebugMode && fakePhotos
            ? GeneratedPhotoPicker()
            : ImagePickerPhotoPicker()),
);

/// Le dossier du chauffeur (`drivers/{uid}`), `null` avant l'inscription.
final driverAccountProvider = StreamProvider.autoDispose<DriverAccount?>(
  (ref) => ref.watch(driverRepositoryProvider).watchAccount(),
);

final locationServiceProvider = Provider<LocationService>(
  (ref) => useFakeData ? FakeLocationService() : GeolocatorLocationService(),
);

final presenceRepositoryProvider = Provider<PresenceRepository>(
  (ref) => useFakeData
      ? ref.watch(demoWorldProvider).presence
      : FirebasePresenceRepository(),
);

final rideRepositoryProvider = Provider<RideRepository>(
  (ref) => useFakeData
      ? ref.watch(demoWorldProvider).rides
      : FirebaseRideRepository(),
);

/// La proposition de course en cours pour ce chauffeur.
final offerProvider = StreamProvider.autoDispose<RideOffer?>(
  (ref) => ref.watch(rideRepositoryProvider).watchOffer(),
);

/// La course acceptée, en temps réel (`rides/{id}`).
final driverRideProvider = StreamProvider.autoDispose
    .family<DriverRide?, String>(
      (ref, id) => ref.watch(rideRepositoryProvider).watchRide(id),
    );

final earningsRepositoryProvider = Provider<EarningsRepository>(
  (ref) => useFakeData
      ? ref.watch(demoWorldProvider).earnings
      : FirebaseEarningsRepository(),
);

final todayStatsProvider = StreamProvider.autoDispose<DayStats>(
  (ref) => ref.watch(earningsRepositoryProvider).watchToday(),
);

final paymentsProvider = StreamProvider.autoDispose<List<CommissionPayment>>(
  (ref) => ref.watch(earningsRepositoryProvider).watchPayments(),
);
