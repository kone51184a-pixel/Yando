import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'fake_repositories.dart';
import 'models.dart';
import 'repositories.dart';

// Pour brancher Firebase : remplacer les Fake* par les vraies implémentations ici.
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => FakeAuthRepository(),
);
final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => FakeProfileRepository(),
);
final ridesRepositoryProvider = Provider<RidesRepository>(
  (ref) => FakeRidesRepository(),
);
final landmarksRepositoryProvider = Provider<LandmarksRepository>(
  (ref) => FakeLandmarksRepository(),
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
