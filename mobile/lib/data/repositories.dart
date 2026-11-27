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

  /// Appelle la fonction serveur `deleteAccount` ({ confirm: true }).
  /// Lève [AccountDeletionBlocked] si une course est en cours.
  Future<void> deleteAccount();
}

abstract interface class ProfileRepository {
  Future<UserProfile> getProfile();

  /// Profil en temps réel : émet dès que `users/{uid}` existe (il est créé juste
  /// après la connexion) puis à chaque changement.
  Stream<UserProfile> watchProfile();

  /// Met à jour `users/{uid}.name` (1 à 80 caractères).
  Future<void> updateName(String name);
}

abstract interface class RidesRepository {
  Future<List<Ride>> listRides();
  Future<MonthSummary> monthSummary();
}

abstract interface class LandmarksRepository {
  Future<List<Landmark>> listLandmarks();
}

/// Suppression impossible pour l'instant (erreur serveur `failed-precondition`,
/// par exemple une course en cours).
class AccountDeletionBlocked implements Exception {
  const AccountDeletionBlocked();
}

abstract interface class PricingRepository {
  /// Appelle la fonction serveur `estimatePrice`.
  Future<PriceEstimate> estimatePrice({
    required double pickupLat,
    required double pickupLng,
    required double dropoffLat,
    required double dropoffLng,
  });
}

/// Code SMS refusé par Firebase (code faux ou expiré).
class InvalidCodeException implements Exception {
  const InvalidCodeException();
}
