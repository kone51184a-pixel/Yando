import 'models.dart';

/// Interfaces d'accès aux données. Les écrans ne dépendent que de celles-ci :
/// on branchera Firebase en remplaçant les implémentations (voir providers.dart).

abstract interface class AuthRepository {
  bool get isSignedIn;
  Stream<bool> get signedInChanges;

  /// Envoie le SMS de vérification.
  Future<void> sendCode(String phone);

  /// Vérifie le code à 4 chiffres et connecte l'utilisateur.
  Future<void> verifyCode(String code);

  Future<void> signOut();
}

abstract interface class ProfileRepository {
  Future<UserProfile> getProfile();
}

abstract interface class RidesRepository {
  Future<List<Ride>> listRides();
  Future<MonthSummary> monthSummary();
}

abstract interface class LandmarksRepository {
  Future<List<Landmark>> listLandmarks();
}
