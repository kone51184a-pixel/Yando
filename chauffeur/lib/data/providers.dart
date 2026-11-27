import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data_mode.dart';
import 'fake_auth_repository.dart';
import 'firebase/firebase_auth_repository.dart';
import 'repositories.dart';

// Fausses données ou Firebase : voir data_mode.dart (--dart-define=USE_FAKE_DATA).
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => useFakeData ? FakeAuthRepository() : FirebaseAuthRepository(),
);
