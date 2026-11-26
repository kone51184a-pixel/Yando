import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data_mode.dart';
import 'fake_repositories.dart';
import 'firebase/firebase_auth_repository.dart';
import 'firebase/firebase_data_repositories.dart';
import 'models.dart';
import 'repositories.dart';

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

final profileProvider = FutureProvider.autoDispose<UserProfile>(
  (ref) => ref.watch(profileRepositoryProvider).getProfile(),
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
