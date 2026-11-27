/// Connexion du chauffeur (téléphone + SMS). Contrairement à l'app passager,
/// aucun profil n'est créé ici : le dossier chauffeur est créé à l'inscription.
abstract interface class AuthRepository {
  bool get isSignedIn;
  Stream<bool> get signedInChanges;

  /// Identifiant de l'utilisateur connecté.
  String? get uid;

  /// Numéro de l'utilisateur connecté, avec l'indicatif (`+223…`).
  String? get phoneNumber;

  Future<void> sendCode(String phone);
  Future<void> verifyCode(String code);
  Future<void> signOut();
}

/// Code SMS refusé par Firebase (code faux ou expiré).
class InvalidCodeException implements Exception {
  const InvalidCodeException();
}
